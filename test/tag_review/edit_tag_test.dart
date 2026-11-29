import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/invoice_details.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/money.dart';
import 'package:memorylens/features/tag_review/data/source/supabase_tag_review_data_source.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/usecases/rename_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/save_tag_changes_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/features/tag_review/ui/screens/tag_review_screen.dart';
import 'package:memorylens/features/tag_review/ui/widgets/review_photo_card.dart';
import 'package:memorylens/features/tag_review/ui/widgets/editable_tag_chip.dart';
import 'package:memorylens/injection_container.dart';

import 'fake_tag_change_queue_repository.dart';
import 'fake_tag_review_repository.dart';
import 'tag_review_test_setup.dart';

void main() {
  late FakeTagReviewRepository photos;
  late FakeTagChangeQueueRepository queue;

  const dog = ReviewPhoto(
    id: 'perro',
    title: 'Perro en el parque',
    category: 'Mascotas',
    tags: ['perro', 'parque', 'pelota'],
  );
  const offline = AppException(
    'No pudimos conectarnos.',
    kind: AppErrorKind.network,
  );

  setUp(() async {
    await sl.reset();
    photos = FakeTagReviewRepository();
    queue = registerTagReview(photos);
  });

  test('the confirmation of the review waits for a tag still saving '
      '(HU-19)', () async {
    photos.photos.add(dog);
    photos.renameGate = Completer<void>();
    final bloc = TagReviewBloc()..add(TagReviewStarted());
    addTearDown(bloc.close);
    await bloc.stream.firstWhere((s) => s.status == TagReviewStatus.ready);

    bloc
      ..add(TagRenamed('perro', 'perro', 'labrador'))
      ..add(ReviewConfirmed());
    await pumpEventQueue();
    expect(photos.confirmed, 0);

    photos.renameGate!.complete();
    await bloc.stream.firstWhere(
      (s) => s.confirmStatus == ReviewConfirmStatus.confirmed,
    );
    expect(photos.renamed.single.$3, 'labrador');
    expect(photos.confirmed, 1);
  });

  group('the rules of a tag (HU-17)', () {
    test('it is saved lowercase, with single spaces', () {
      expect(
        RenameTagUseCase.newTagFor(dog, 'perro', '  Perro   Labrador '),
        'perro labrador',
      );
    });

    test('an empty text keeps the tag it had (CA3)', () {
      expect(RenameTagUseCase.newTagFor(dog, 'perro', ''), isNull);
      expect(RenameTagUseCase.newTagFor(dog, 'perro', '   '), isNull);
    });

    test('the same tag, in any case, is nothing to save', () {
      expect(RenameTagUseCase.newTagFor(dog, 'perro', ' PERRO '), isNull);
    });

    test('a tag the photo already has is not taken', () {
      expect(
        () => RenameTagUseCase.newTagFor(dog, 'perro', 'Parque'),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            'Esa etiqueta ya está en la foto',
          ),
        ),
      );
    });

    test('a tag longer than 50 letters is not taken', () {
      expect(
        () => RenameTagUseCase.newTagFor(dog, 'perro', 'a' * 51),
        throwsA(isA<AppException>()),
      );
    });

    test('only a real change is saved (CA4)', () {
      expect(RenameTagUseCase.newTagFor(dog, 'perro', ''), isNull);
      expect(RenameTagUseCase.newTagFor(dog, 'perro', 'Perro'), isNull);
      expect(RenameTagUseCase.newTagFor(dog, 'perro', 'Labrador'), 'labrador');
    });

    test('cambiar_etiqueta_foto gets the photo, the old and the new tag', () {
      expect(SupabaseTagReviewDataSource.paramsFor('p1', 'perro', 'gato'), {
        'p_foto_id': 'p1',
        'p_anterior': 'perro',
        'p_nueva': 'gato',
      });
    });

    test('the renamed tag keeps its place', () {
      expect(dog.withTagRenamed('parque', 'playa').tags, [
        'perro',
        'playa',
        'pelota',
      ]);
    });
  });

  group('TagReviewBloc renaming a tag', () {
    Future<TagReviewBloc> readyBloc() async {
      photos.photos.add(dog);
      final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());
      await bloc.stream.firstWhere((s) => s.status == TagReviewStatus.ready);
      return bloc;
    }

    List<String> tagsOf(TagReviewState state) => state.list.photos.first.tags;

    test('the chip changes right away, then it is saved', () async {
      photos.renameGate = Completer<void>();
      final bloc = await readyBloc();

      bloc.add(TagRenamed('perro', 'parque', 'Playa'));
      final changed = await bloc.stream.first;
      expect(tagsOf(changed), ['perro', 'playa', 'pelota']);
      expect(photos.renamed, isEmpty);

      photos.renameGate!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
      expect(tagsOf(bloc.state), ['perro', 'playa', 'pelota']);
      await bloc.close();
    });

    test('with no connection the change stays, waiting on the device, and '
        'goes up later (HU-19, CA4)', () async {
      photos.renameError = offline;
      final bloc = await readyBloc();

      bloc.add(TagRenamed('perro', 'parque', 'playa'));
      final waiting = await bloc.stream.firstWhere((s) => s.unsaved.isNotEmpty);

      expect(tagsOf(waiting), ['perro', 'playa', 'pelota']);
      expect(waiting.unsaved, {'perro'});
      expect(waiting.tagFailure, isNull);
      expect(queue.changes.single.newTag, 'playa');

      // The connection comes back.
      photos.renameError = null;
      await sl<SaveTagChangesUseCase>()();
      await pumpEventQueue();

      expect(bloc.state.unsaved, isEmpty);
      expect(tagsOf(bloc.state), ['perro', 'playa', 'pelota']);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
      expect(queue.changes, isEmpty);
      await bloc.close();
    });

    test('a repeated tag changes nothing and nothing is queued', () async {
      final bloc = await readyBloc();

      bloc.add(TagRenamed('perro', 'parque', 'PERRO'));
      final failed = await bloc.stream.first;

      expect(tagsOf(failed), ['perro', 'parque', 'pelota']);
      expect(failed.tagFailure!.message, 'Esa etiqueta ya está en la foto');
      expect(photos.renamed, isEmpty);
      expect(queue.changes, isEmpty);
      await bloc.close();
    });

    test('an empty text keeps the tag without saving (CA3)', () async {
      final bloc = await readyBloc();

      bloc.add(TagRenamed('perro', 'parque', '  '));
      await Future<void>.delayed(Duration.zero);

      expect(tagsOf(bloc.state), ['perro', 'parque', 'pelota']);
      expect(photos.renamed, isEmpty);
      await bloc.close();
    });

    test(
      'with no connection two changes stay, and go up in their order',
      () async {
        photos.renameError = offline;
        final bloc = await readyBloc();

        bloc
          ..add(TagRenamed('perro', 'parque', 'playa'))
          ..add(TagRenamed('perro', 'pelota', 'balón'));
        await bloc.stream.firstWhere(
          (s) => tagsOf(s).contains('balón') && s.unsaved.isNotEmpty,
        );
        await pumpEventQueue();

        expect(tagsOf(bloc.state), ['perro', 'playa', 'balón']);
        expect(queue.changes.map((c) => c.newTag), ['playa', 'balón']);

        photos.renameError = null;
        await sl<SaveTagChangesUseCase>()();
        expect(photos.renamed, [
          ('perro', 'parque', 'playa'),
          ('perro', 'pelota', 'balón'),
        ]);
        await bloc.close();
      },
    );
  });

  group('editing a chip', () {
    final invoice = ReviewPhoto(
      id: 'factura',
      title: 'Café',
      category: 'Factura',
      invoice: const InvoiceDetails(
        purchaseType: 'Cafetería',
        total: Money(amount: 23.1, currency: 'USD'),
      ),
      tags: const ['cafetería', 'recibo'],
    );

    Future<void> pumpReview(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => sl<TagReviewBloc>()..add(TagReviewStarted()),
            child: const TagReviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder field() => find.byType(TextField);

    String fieldText(WidgetTester tester) {
      return tester.widget<TextField>(field()).controller!.text;
    }

    testWidgets('a tap turns the chip into a field with its value (CA1)', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);
      expect(field(), findsNothing);

      await tester.tap(find.bySemanticsLabel('Editar etiqueta parque'));
      await tester.pump();

      expect(field(), findsOneWidget);
      expect(fieldText(tester), 'parque');
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isTrue);
    });

    testWidgets('Enter confirms the new tag and saves it (CA2, CA4)', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), 'Playa');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(field(), findsNothing);
      expect(find.text('playa'), findsOneWidget);
      expect(find.text('parque'), findsNothing);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
    });

    testWidgets('leaving the field also confirms it (CA2)', (tester) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), 'playa');
      // A tap anywhere else takes the focus away.
      await tester.tapAt(const Offset(5, 300));
      await tester.pumpAndSettle();

      expect(field(), findsNothing);
      expect(find.text('playa'), findsOneWidget);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
    });

    testWidgets('an empty field keeps the tag it had (CA3)', (tester) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), '   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(field(), findsNothing);
      expect(find.text('parque'), findsOneWidget);
      expect(photos.renamed, isEmpty);
    });

    testWidgets('only one chip is edited at a time (CA5)', (tester) async {
      photos.photos.addAll([dog, ...reviewPhotos(1)]);
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), 'playa');
      // A chip of another photo: the first one is confirmed, not lost.
      await tester.tap(find.text('etiqueta 0'));
      await tester.pumpAndSettle();

      expect(field(), findsOneWidget);
      expect(fieldText(tester), 'etiqueta 0');
      expect(find.text('playa'), findsOneWidget);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
    });

    testWidgets('the chip of the category and the invoice is not edited', (
      tester,
    ) async {
      photos.photos.add(invoice);
      await pumpReview(tester);

      await tester.tap(find.text(r'Factura · Cafetería · $23.10'));
      await tester.pump();

      expect(field(), findsNothing);
      // Only the tags after it can be edited.
      expect(find.byType(EditableTagChip), findsOneWidget);
      expect(find.widgetWithText(EditableTagChip, 'recibo'), findsOneWidget);
    });

    testWidgets('with no connection the chip keeps the change and the card '
        'says it is not saved (HU-19, CA4)', (tester) async {
      photos.photos.add(dog);
      photos.renameError = offline;
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), 'playa');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('playa'), findsOneWidget);
      expect(find.text(ReviewPhotoCard.unsavedText), findsOneWidget);
      expect(find.text('No pudimos guardar la etiqueta'), findsNothing);

      photos.renameError = null;
      await tester.runAsync(() => sl<SaveTagChangesUseCase>()());
      await tester.pumpAndSettle();

      expect(find.text(ReviewPhotoCard.unsavedText), findsNothing);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
    });

    testWidgets('a repeated tag is told, with no «Reintentar»', (tester) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), 'Perro');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Esa etiqueta ya está en la foto'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
      expect(find.text('parque'), findsOneWidget);
      expect(photos.renamed, isEmpty);
    });
  });
}
