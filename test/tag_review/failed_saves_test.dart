import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/features/tag_review/domain/usecases/add_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/confirm_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/remove_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/rename_tag_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/injection_container.dart';

import 'fake_tag_review_repository.dart';

const _offline = AppException(
  'No pudimos conectarnos.',
  kind: AppErrorKind.network,
);

/// Like the account: every save waits for [gate], the first one is lost on
/// the network, and renaming or removing a tag the photo does not have
/// fails, as cambiar_etiqueta_foto does.
class _Account extends FakeTagReviewRepository {
  final gate = Completer<void>();
  var _calls = 0;

  /// What reached the account, in order.
  final List<String> received = [];

  Future<void> _arrive(String what, String photoId, String? needs) async {
    await gate.future;
    if (_calls++ == 0) throw _offline;
    final photo = photos.firstWhere((p) => p.id == photoId);
    if (needs != null && !photo.hasTag(needs)) {
      throw const AppException('No está', kind: AppErrorKind.notFound);
    }
    received.add(what);
  }

  @override
  Future<String> renameTag(String photoId, String from, String to) async {
    await _arrive('$from→$to', photoId, from);
    return super.renameTag(photoId, from, to);
  }

  @override
  Future<String> addTag(String photoId, String tag) async {
    await _arrive('+$tag', photoId, null);
    return super.addTag(photoId, tag);
  }

  @override
  Future<void> removeTag(String photoId, String tag) async {
    await _arrive('-$tag', photoId, tag);
    return super.removeTag(photoId, tag);
  }
}

void main() {
  late _Account account;

  const dog = ReviewPhoto(
    id: 'perro',
    category: 'Mascotas',
    tags: ['perro', 'parque'],
  );
  const cat = ReviewPhoto(id: 'gato', category: 'Mascotas', tags: ['gato']);

  setUp(() async {
    await sl.reset();
    account = _Account()..photos.addAll([dog, cat]);
    sl.registerSingleton<TagReviewRepository>(account);
    sl.registerLazySingleton(() => CountPendingReviewUseCase());
    sl.registerLazySingleton(() => GetPendingReviewUseCase());
    sl.registerLazySingleton(() => RenameTagUseCase());
    sl.registerLazySingleton(() => AddTagUseCase());
    sl.registerLazySingleton(() => RemoveTagUseCase());
    sl.registerLazySingleton(() => ConfirmReviewUseCase());
  });

  Future<TagReviewBloc> ready() async {
    final bloc = TagReviewBloc()..add(TagReviewStarted());
    addTearDown(bloc.close);
    await bloc.stream.firstWhere((s) => s.status == TagReviewStatus.ready);
    return bloc;
  }

  List<String> chips(TagReviewBloc bloc, String id) {
    return bloc.state.list.photos.firstWhere((p) => p.id == id).tags;
  }

  List<String> inAccount(String id) {
    return account.photos.firstWhere((p) => p.id == id).tags;
  }

  /// Sends [events] one after the other, as quick taps, and then lets the
  /// account answer.
  Future<void> quickly(TagReviewBloc bloc, List<TagReviewEvent> events) async {
    for (final event in events) {
      bloc.add(event);
      await pumpEventQueue();
    }
    account.gate.complete();
    await pumpEventQueue();
  }

  group('when a save fails, the chips go back to what the account has', () {
    test('two edits of the same chip, and the first one is lost', () async {
      final bloc = await ready();

      await quickly(bloc, [
        TagRenamed('perro', 'perro', 'can'),
        TagRenamed('perro', 'can', 'cachorro'),
      ]);

      expect(chips(bloc, 'perro'), ['perro', 'parque']);
      expect(inAccount('perro'), ['perro', 'parque']);
      // The second edit, made on top of the first, never went out.
      expect(account.received, isEmpty);
      expect(bloc.state.tagFailure?.message, TagReviewBloc.saveErrorMessage);
    });

    test('«Reintentar» then does the first change, from what the account '
        'has', () async {
      final bloc = await ready();
      await quickly(bloc, [
        TagRenamed('perro', 'perro', 'can'),
        TagRenamed('perro', 'can', 'cachorro'),
      ]);

      bloc.add(bloc.state.tagFailure!.retry!);
      await pumpEventQueue();

      expect(chips(bloc, 'perro'), ['can', 'parque']);
      expect(inAccount('perro'), ['can', 'parque']);
      expect(account.received, ['perro→can']);
    });

    test('a removal that is lost drops its «Deshacer» too', () async {
      final bloc = await ready();

      await quickly(bloc, [
        TagRemoved('perro', 'parque'),
        TagRemovalUndone('perro', 'parque', 1),
      ]);

      expect(chips(bloc, 'perro'), ['perro', 'parque']);
      expect(inAccount('perro'), ['perro', 'parque']);
      expect(account.received, isEmpty);
    });

    test(
      'an added tag that is lost does not leave a later edit of it',
      () async {
        final bloc = await ready();

        await quickly(bloc, [
          TagAdded('perro', 'labrador'),
          TagRenamed('perro', 'labrador', 'golden'),
        ]);

        expect(chips(bloc, 'perro'), ['perro', 'parque']);
        expect(account.received, isEmpty);
      },
    );

    test('the saves of another photo still go', () async {
      final bloc = await ready();

      await quickly(bloc, [
        TagRenamed('perro', 'perro', 'can'),
        TagRenamed('gato', 'gato', 'michi'),
      ]);

      expect(chips(bloc, 'perro'), ['perro', 'parque']);
      expect(chips(bloc, 'gato'), ['michi']);
      expect(inAccount('gato'), ['michi']);
      expect(account.received, ['gato→michi']);
    });

    test('what was saved before the failure stays', () async {
      final bloc = await ready();
      // The first save is lost: spend it on the cat.
      await quickly(bloc, [TagRenamed('gato', 'gato', 'michi')]);
      expect(account.received, isEmpty);

      bloc.add(TagRenamed('perro', 'perro', 'can'));
      await pumpEventQueue();
      expect(inAccount('perro'), ['can', 'parque']);

      // Now one that fails, on top of the saved one.
      account.removeError = _offline;
      bloc.add(TagRemoved('perro', 'parque'));
      await pumpEventQueue();

      expect(chips(bloc, 'perro'), ['can', 'parque']);
      expect(inAccount('perro'), ['can', 'parque']);
    });
  });
}
