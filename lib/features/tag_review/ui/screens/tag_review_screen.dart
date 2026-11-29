import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:memorylens/components/error_retry_view.dart';
import 'package:memorylens/components/memory_lens_app_bar.dart';
import 'package:memorylens/components/primary_button.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/features/tag_review/ui/widgets/review_photo_card.dart';
import 'package:memorylens/theme/app_theme.dart';

/// «Revisar etiquetas»: the photos the AI just analyzed, each with its tags,
/// for the person to check them (HU-16) and correct them (HU-17). Opened
/// from the notice of Recuerdos. Needs a TagReviewBloc above it.
class TagReviewScreen extends StatefulWidget {
  static const homeRoute = '/recuerdos';

  /// How close to the end, in pixels, the next page is asked for.
  static const loadMoreDistance = 800.0;

  const TagReviewScreen({super.key});

  /// Back to Recuerdos (CA6). If it is not in the stack at all, it replaces
  /// whatever is first.
  static void openHome(BuildContext context) {
    final navigator = Navigator.of(context);
    var home = false;
    navigator.popUntil((route) {
      home = route.settings.name == homeRoute;
      return home || route.isFirst;
    });
    if (!home) navigator.pushReplacementNamed(homeRoute);
  }

  @override
  State<TagReviewScreen> createState() {
    return _TagReviewScreenState();
  }
}

/// The chip being edited, as (photo id, tag). Only one at a time (HU-17,
/// CA5). It lives here, like everything the person is typing.
typedef _EditingTag = (String photoId, String tag);

class _TagReviewScreenState extends State<TagReviewScreen> {
  _EditingTag? _editing;

  void _edit(String photoId, String tag) {
    setState(() => _editing = (photoId, tag));
  }

  /// Hands the text of a chip to the bloc. When another chip was tapped,
  /// that one stays open.
  void _submit(String photoId, String tag, String text) {
    if (_editing == (photoId, tag)) setState(() => _editing = null);
    context.read<TagReviewBloc>().add(TagRenamed(photoId, tag, text));
  }

  /// Tells why a tag could not be changed. The chip already shows the tag it
  /// had; «Reintentar» sends the same text again (HU-35, CA3).
  void _showFailure(TagRenameFailure failure) {
    final bloc = context.read<TagReviewBloc>();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(failure.message),
          action: failure.canRetry
              ? SnackBarAction(
                  label: 'Reintentar',
                  onPressed: () => bloc.add(
                    TagRenamed(failure.photoId, failure.from, failure.to),
                  ),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TagReviewBloc, TagReviewState>(
      listenWhen: (previous, current) =>
          current.renameFailure != null &&
          previous.renameFailure != current.renameFailure,
      listener: (context, state) => _showFailure(state.renameFailure!),
      builder: (context, state) {
        final hasPhotos =
            state.status == TagReviewStatus.ready &&
            state.list.photos.isNotEmpty;
        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: MemoryLensAppBar(
            title: 'Revisar etiquetas',
            onBack: () => TagReviewScreen.openHome(context),
          ),
          body: _body(context, state),
          // Fixed under the list, which scrolls behind it (CA5).
          bottomNavigationBar: hasPhotos ? const _ConfirmBar() : null,
        );
      },
    );
  }

  Widget _body(BuildContext context, TagReviewState state) {
    switch (state.status) {
      case TagReviewStatus.loading:
        return const Center(
          child: CircularProgressIndicator(semanticsLabel: 'Cargando fotos'),
        );
      case TagReviewStatus.failure:
        return ErrorRetryView(
          message: state.errorMessage ?? 'No pudimos cargar tus fotos',
          onRetry: () => context.read<TagReviewBloc>().add(TagReviewStarted()),
        );
      case TagReviewStatus.ready:
        if (state.list.photos.isEmpty) return const _NothingToReview();
        return _ReviewList(
          state: state,
          editing: _editing,
          onEdit: _edit,
          onSubmit: _submit,
        );
    }
  }
}

class _ReviewList extends StatelessWidget {
  final TagReviewState state;
  final _EditingTag? editing;
  final void Function(String photoId, String tag) onEdit;
  final void Function(String photoId, String tag, String text) onSubmit;

  const _ReviewList({
    required this.state,
    required this.editing,
    required this.onEdit,
    required this.onSubmit,
  });

  bool _onScroll(BuildContext context, ScrollNotification notification) {
    if (notification.metrics.extentAfter < TagReviewScreen.loadMoreDistance) {
      context.read<TagReviewBloc>().add(MoreReviewPhotosRequested());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final photos = state.list.photos;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) => _onScroll(context, notification),
      child: ListView.separated(
        key: const PageStorageKey('tag-review-list'),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        // The header, the photos and the indicator of the next page.
        itemCount: photos.length + (state.loadingMore ? 2 : 1),
        separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 20 : 16),
        itemBuilder: (context, index) {
          if (index == 0) return _ReviewHeader(count: state.pendingCount);
          if (index > photos.length) {
            return const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Cargando más fotos',
              ),
            );
          }
          final photo = photos[index - 1];
          final editing = this.editing;
          return ReviewPhotoCard(
            photo: photo,
            editingTag: editing != null && editing.$1 == photo.id
                ? editing.$2
                : null,
            onEditTag: (tag) => onEdit(photo.id, tag),
            onSubmitTag: (tag, text) => onSubmit(photo.id, tag, text),
          );
        },
      ),
    );
  }
}

/// «Análisis completado», «N fotos listas» and what the person can do
/// (CA1, CA2).
class _ReviewHeader extends StatelessWidget {
  final int count;

  const _ReviewHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.check_circle, size: 16, color: AppColors.primary),
            SizedBox(width: 6),
            Text(
              'Análisis completado',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            count == 1 ? '1 foto lista' : '$count fotos listas',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Ajusta lo necesario. Si sales, se guardarán automáticamente',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// With no photo waiting for review there is no empty list.
class _NothingToReview extends StatelessWidget {
  const _NothingToReview();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No hay fotos por revisar',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Cuando la IA analice fotos nuevas, aparecerán aquí.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Volver a Recuerdos',
              onPressed: () => TagReviewScreen.openHome(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Confirmar todo y salir», fixed at the bottom (CA5). Marking the photos
/// as reviewed comes with HU-19; for now it goes back to Recuerdos.
class _ConfirmBar extends StatelessWidget {
  const _ConfirmBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: PrimaryButton(
          label: 'Confirmar todo y salir',
          onPressed: () => TagReviewScreen.openHome(context),
        ),
      ),
    );
  }
}
