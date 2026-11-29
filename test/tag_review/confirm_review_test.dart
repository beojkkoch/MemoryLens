import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/entities/tag_change.dart';
import 'package:memorylens/features/tag_review/domain/usecases/save_tag_changes_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/features/tag_review/ui/screens/tag_review_screen.dart';
import 'package:memorylens/features/tag_review/ui/widgets/review_photo_card.dart';
import 'package:memorylens/injection_container.dart';

import 'fake_tag_change_queue_repository.dart';
import 'fake_tag_review_repository.dart';
import 'tag_review_test_setup.dart';

void main() {
  late FakeTagReviewRepository account;
  late FakeTagChangeQueueRepository queue;

  const offline = AppException(
    'No pudimos conectarnos.',
    kind: AppErrorKind.network,
  );
  const serverDown = AppException('Error', kind: AppErrorKind.server);

  final older = DateTime.utc(2026, 11, 30, 10);
  final newer = DateTime.utc(2026, 11, 30, 11);
  ReviewPhoto dog() => ReviewPhoto(
    id: 'perro',
    category: 'Mascotas',
    tags: const ['perro', 'parque'],
    analyzedAt: newer,
  );
  ReviewPhoto cat() => ReviewPhoto(
    id: 'gato',
    category: 'Mascotas',
    tags: const ['gato'],
    analyzedAt: older,
  );

  setUp(() async {
    await sl.reset();
    account = FakeTagReviewRepository()..photos.addAll([dog(), cat()]);
    queue = registerTagReview(account);
  });

  SaveTagChangesUseCase saver() => sl<SaveTagChangesUseCase>();

  Future<TagReviewBloc> ready() async {
    final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());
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

  group('the queue of changes (CA4, CA5)', () {
    test('sends the changes in the order they were made', () async {
      await saver().queue(TagChange.add('perro', 'labrador'));
      await saver().queue(TagChange.rename('perro', 'labrador', 'golden'));
      await saver().queue(TagChange.remove('gato', 'gato'));

      final result = await saver()();

      expect(result.allSaved, isTrue);
      expect(account.saves, ['+labrador', '-gato']);
      expect(account.renamed, [('perro', 'labrador', 'golden')]);
      expect(inAccount('perro'), ['perro', 'parque', 'golden']);
      expect(queue.changes, isEmpty);
    });

    test('with no connection everything waits, in its order', () async {
      account.addError = offline;
      await saver().queue(TagChange.add('perro', 'labrador'));
      await saver().queue(TagChange.remove('gato', 'gato'));

      final result = await saver()();

      expect(result.allSaved, isFalse);
      expect(result.left, hasLength(2));
      expect(account.saves, isEmpty);
      expect(queue.changes, hasLength(2));
    });

    test('a change the account will not take is dropped with the ones made '
        'on top of it; the other photos go on', () async {
      account.addError = const AppException(ReviewPhoto.duplicateTagMessage);
      await saver().queue(TagChange.add('perro', 'labrador'));
      await saver().queue(TagChange.rename('perro', 'labrador', 'golden'));
      await saver().queue(TagChange.remove('gato', 'gato'));

      final result = await saver()();

      expect(result.rejected.map((r) => r.change.kind), [
        TagChangeKind.add,
        TagChangeKind.rename,
      ]);
      expect(account.renamed, isEmpty);
      expect(account.saves, ['-gato']);
      expect(queue.changes, isEmpty);
    });

    test('a failing account is tried again, and dropped after '
        '${SaveTagChangesUseCase.maxAttempts} tries', () async {
      account.renameError = serverDown;
      await saver().queue(TagChange.rename('perro', 'parque', 'playa'));

      for (var i = 1; i < SaveTagChangesUseCase.maxAttempts; i++) {
        final result = await saver()();
        expect(result.left.single.attempts, i);
      }
      final last = await saver()();

      expect(last.rejected, hasLength(1));
      expect(queue.changes, isEmpty);
    });

    test('a queue that cannot be read is not taken as all saved', () async {
      queue.error = StateError('disk');

      final result = await saver()();

      expect(result.allSaved, isFalse);
    });
  });

  group('the review (HU-19)', () {
    test('the changes left on the device show when it opens again, and go '
        'up (CA7)', () async {
      // Made before the app was closed, with no connection.
      await saver().queue(TagChange.rename('perro', 'parque', 'playa'));
      account.renameError = offline;

      final bloc = await ready();

      expect(chips(bloc, 'perro'), ['perro', 'playa']);
      expect(bloc.state.unsaved, {'perro'});

      account.renameError = null;
      await saver()();
      await pumpEventQueue();
      expect(bloc.state.unsaved, isEmpty);
      expect(inAccount('perro'), ['perro', 'playa']);
    });

    test('a change the account will not take goes back to what it has, and '
        'is told', () async {
      final bloc = await ready();
      // Another device put «labrador» on the photo meanwhile.
      account.addError = const AppException(ReviewPhoto.duplicateTagMessage);

      bloc.add(TagAdded('perro', 'labrador'));
      final told = await bloc.stream.firstWhere((s) => s.tagFailure != null);

      expect(told.tagFailure!.message, ReviewPhoto.duplicateTagMessage);
      expect(chips(bloc, 'perro'), ['perro', 'parque']);
      expect(bloc.state.unsaved, isEmpty);
    });

    test('«Confirmar todo» saves the changes first and then marks the '
        'photos (CA2)', () async {
      account.renameError = offline;
      final bloc = await ready();
      bloc.add(TagRenamed('perro', 'parque', 'playa'));
      await bloc.stream.firstWhere((s) => s.unsaved.isNotEmpty);

      account.renameError = null;
      bloc.add(ReviewConfirmed());
      await bloc.stream.firstWhere(
        (s) => s.confirmStatus == ReviewConfirmStatus.confirmed,
      );

      expect(account.renamed, [('perro', 'parque', 'playa')]);
      expect(account.confirmed, 1);
    });

    test('with changes that cannot go up, nothing is marked and the changes '
        'stay (CA4)', () async {
      account.renameError = offline;
      final bloc = await ready();
      bloc.add(TagRenamed('perro', 'parque', 'playa'));
      await bloc.stream.firstWhere((s) => s.unsaved.isNotEmpty);

      bloc.add(ReviewConfirmed());
      final told = await bloc.stream.firstWhere((s) => s.confirmError != null);

      expect(told.confirmError, TagReviewBloc.unsavedConfirmMessage);
      expect(told.confirmStatus, ReviewConfirmStatus.idle);
      expect(account.confirmed, 0);
      expect(chips(bloc, 'perro'), ['perro', 'playa']);
      expect(queue.changes, hasLength(1));
    });

    test('only the photos the review showed are marked; one analyzed '
        'meanwhile keeps waiting (CA6)', () async {
      final bloc = await ready();
      // A photo of the camera finished its analysis while the person
      // reviewed.
      account.photos.add(
        ReviewPhoto(
          id: 'nueva',
          tags: const ['mar'],
          analyzedAt: newer.add(const Duration(minutes: 5)),
        ),
      );

      bloc.add(ReviewConfirmed());
      await bloc.stream.firstWhere(
        (s) => s.confirmStatus == ReviewConfirmStatus.confirmed,
      );

      expect(account.confirmedUpTo, newer);
      expect(account.photos.map((p) => p.id), ['nueva']);
    });
  });

  group('the screen (HU-19)', () {
    Future<void> pumpReview(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            '/': (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/revisar-etiquetas'),
                child: const Text('Inicio'),
              ),
            ),
            '/recuerdos': (_) => const Scaffold(body: Text('Recuerdos')),
            '/revisar-etiquetas': (_) => BlocProvider(
              create: (_) => sl<TagReviewBloc>()..add(TagReviewStarted()),
              child: const TagReviewScreen(),
            ),
          },
        ),
      );
      await tester.tap(find.text('Inicio'));
      await tester.pumpAndSettle();
    }

    testWidgets('«Confirmar todo y salir» stays at the bottom (CA1)', (
      tester,
    ) async {
      await pumpReview(tester);

      final button = tester.getRect(find.text('Confirmar todo y salir'));
      expect(button.bottom, greaterThan(1500));
    });

    testWidgets('with no connection it says so and stays, with the changes '
        'marked as not saved (CA4)', (tester) async {
      account.removeError = offline;
      await pumpReview(tester);
      await tester.tap(find.byTooltip('Editar etiquetas').first);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Eliminar etiqueta parque'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirmar todo y salir'));
      await tester.pumpAndSettle();

      expect(find.text(TagReviewBloc.unsavedConfirmMessage), findsOneWidget);
      expect(find.byType(TagReviewScreen), findsOneWidget);
      expect(find.text(ReviewPhotoCard.unsavedText), findsOneWidget);
      expect(find.text('parque'), findsNothing);
      expect(account.confirmed, 0);
    });

    testWidgets('the back button keeps the changes saved (CA5)', (
      tester,
    ) async {
      await pumpReview(tester);
      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'playa');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();

      expect(inAccount('perro'), ['perro', 'playa']);
      // Not confirmed: the photos still wait for review (CA6).
      expect(account.confirmed, 0);
      expect(await account.countPending(), 2);
    });
  });
}
