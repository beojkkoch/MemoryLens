import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:memorylens/components/error_retry_view.dart';
import 'package:memorylens/components/memory_lens_app_bar.dart';
import 'package:memorylens/components/primary_button.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/features/tag_review/ui/widgets/review_photo_card.dart';
import 'package:memorylens/theme/app_theme.dart';

/// «Revisar etiquetas»: the photos the AI just analyzed, each with its tags,
/// for the person to check them (HU-16), correct them (HU-17), add and
/// remove them (HU-18). Opened
/// from the notice of Recuerdos. Needs a TagReviewBloc above it.
class TagReviewScreen extends StatefulWidget {
  static const homeRoute = '/recuerdos';

  /// How close to the end, in pixels, the next page is asked for.
  static const loadMoreDistance = 800.0;

  /// How long «Deshacer» stays after a tag is removed (HU-18, CA6).
  static const undoDuration = Duration(seconds: 4);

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

/// The field open, as (photo id, tag): a chip being corrected (HU-17), or
/// the new tag of that photo when the tag is null (HU-18). Only one at a
/// time in the whole screen (HU-17, CA5). It lives here, like everything the
/// person is typing.
typedef _OpenField = (String photoId, String? tag);

class _TagReviewScreenState extends State<TagReviewScreen> {
  /// Kept, so a field that closes while the screen goes away can still hand
  /// over what was typed.
  late final TagReviewBloc _bloc;

  _OpenField? _open;

  /// The photos in edit mode, whose tags show their «x» (HU-18, CA5).
  final Set<String> _removing = {};

  @override
  void initState() {
    super.initState();
    _bloc = context.read<TagReviewBloc>();
  }

  void _openField(_OpenField field) {
    setState(() => _open = field);
  }

  /// Closes [field] if it is still the one open. A field can hand over its
  /// text while the screen is being built, for example when it scrolls out,
  /// so then it waits for the frame to end.
  void _closeField(_OpenField field) {
    if (!mounted || _open != field) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      setState(() => _open = null);
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open == field) setState(() => _open = null);
    });
  }

  void _send(TagReviewEvent event) {
    if (!_bloc.isClosed) _bloc.add(event);
  }

  void _submitTag(String photoId, String tag, String text) {
    _closeField((photoId, tag));
    _send(TagRenamed(photoId, tag, text));
  }

  /// «+» opens the field of a new tag, unless the photo is at the limit,
  /// which is told instead (HU-18, CA4).
  void _addTag(ReviewPhoto photo) {
    if (!photo.canAddTag) {
      _showMessage(
        const SnackBar(content: Text(ReviewPhoto.tooManyTagsMessage)),
      );
      return;
    }
    _openField((photo.id, null));
  }

  void _submitNewTag(String photoId, String text) {
    _closeField((photoId, null));
    _send(TagAdded(photoId, text));
  }

  void _toggleRemoving(String photoId) {
    setState(() {
      if (!_removing.remove(photoId)) _removing.add(photoId);
    });
  }

  void _removeTag(String photoId, String tag) {
    _send(TagRemoved(photoId, tag));
  }

  void _showMessage(SnackBar snackBar) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  /// Tells why a tag could not be changed. The chips already show how
  /// things were; «Reintentar» sends the same change again (HU-35, CA3).
  void _showFailure(TagChangeFailure failure) {
    final retry = failure.retry;
    _showMessage(
      SnackBar(
        content: Text(failure.message),
        action: retry == null
            ? null
            : SnackBarAction(
                label: 'Reintentar',
                onPressed: () => _send(retry),
              ),
      ),
    );
  }

  /// «Deshacer» brings the tag back for a few seconds (HU-18, CA6).
  void _showRemoved(RemovedTag removed) {
    _showMessage(
      SnackBar(
        content: const Text('Etiqueta eliminada'),
        duration: TagReviewScreen.undoDuration,
        // A snack bar with an action stays until closed unless told
        // otherwise; «Deshacer» only lasts a few seconds (CA6).
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => _send(
            TagRemovalUndone(removed.photoId, removed.tag, removed.index),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TagReviewBloc, TagReviewState>(
      listenWhen: (previous, current) =>
          (current.tagFailure != null &&
              previous.tagFailure != current.tagFailure) ||
          (current.removedTag != null &&
              previous.removedTag != current.removedTag) ||
          previous.confirmStatus != current.confirmStatus ||
          current.confirmError != null,
      listener: (context, state) {
        final failure = state.tagFailure;
        final removed = state.removedTag;
        final confirmError = state.confirmError;
        if (state.confirmStatus == ReviewConfirmStatus.confirmed) {
          // The photos are reviewed: Recuerdos no longer shows the notice
          // (HU-14, CA4).
          TagReviewScreen.openHome(context);
        } else if (confirmError != null) {
          // Nothing was marked: the person stays to try again.
          _showMessage(SnackBar(content: Text(confirmError)));
        } else if (failure != null) {
          _showFailure(failure);
        } else if (removed != null) {
          _showRemoved(removed);
        }
      },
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
          bottomNavigationBar: hasPhotos
              ? _ConfirmBar(
                  confirming: state.confirmStatus != ReviewConfirmStatus.idle,
                  onConfirm: () => _send(ReviewConfirmed()),
                )
              : null,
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
        return _ReviewList(state: state, cardFor: _card);
    }
  }

  Widget _card(ReviewPhoto photo) {
    final open = _open;
    final mine = open != null && open.$1 == photo.id;
    return ReviewPhotoCard(
      photo: photo,
      editingTag: mine ? open.$2 : null,
      addingTag: mine && open.$2 == null,
      removing: _removing.contains(photo.id),
      onEditTag: (tag) => _openField((photo.id, tag)),
      onSubmitTag: (tag, text) => _submitTag(photo.id, tag, text),
      onAddTag: () => _addTag(photo),
      onSubmitNewTag: (text) => _submitNewTag(photo.id, text),
      onToggleRemoving: () => _toggleRemoving(photo.id),
      onRemoveTag: (tag) => _removeTag(photo.id, tag),
    );
  }
}

class _ReviewList extends StatelessWidget {
  final TagReviewState state;
  final Widget Function(ReviewPhoto photo) cardFor;

  const _ReviewList({required this.state, required this.cardFor});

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
          return cardFor(photos[index - 1]);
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

/// «Confirmar todo y salir», fixed at the bottom (CA5). It marks the photos
/// as reviewed (HU-19) and then goes back to Recuerdos.
class _ConfirmBar extends StatelessWidget {
  final bool confirming;
  final VoidCallback onConfirm;

  const _ConfirmBar({required this.confirming, required this.onConfirm});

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
          isLoading: confirming,
          onPressed: onConfirm,
        ),
      ),
    );
  }
}
