import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/invoice_details.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/money.dart';
import 'package:memorylens/features/tag_review/data/source/supabase_tag_review_data_source.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/domain/repository/tag_review_repository.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/add_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/confirm_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/remove_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/rename_tag_usecase.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_state.dart';
import 'package:memorylens/features/tag_review/ui/screens/tag_review_screen.dart';
import 'package:memorylens/features/tag_review/ui/widgets/editable_tag_chip.dart';
import 'package:memorylens/injection_container.dart';

import 'fake_tag_review_repository.dart';

void main() {
  late FakeTagReviewRepository photos;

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
    sl.registerSingleton<TagReviewRepository>(photos);
    sl.registerLazySingleton(() => CountPendingReviewUseCase());
    sl.registerLazySingleton(() => GetPendingReviewUseCase());
    sl.registerLazySingleton(() => RenameTagUseCase());
    sl.registerLazySingleton(() => AddTagUseCase());
    sl.registerLazySingleton(() => RemoveTagUseCase());
    sl.registerLazySingleton(() => ConfirmReviewUseCase());
    sl.registerFactory(() => TagReviewBloc());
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

    test('only a real change reaches the account (CA4)', () async {
      final useCase = sl<RenameTagUseCase>();

      expect(await useCase(dog, 'perro', ''), isNull);
      expect(await useCase(dog, 'perro', 'Perro'), isNull);
      expect(photos.renamed, isEmpty);

      expect(await useCase(dog, 'perro', 'Labrador'), 'labrador');
      expect(photos.renamed, [('perro', 'perro', 'labrador')]);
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

    test('a failed save puts the tag back and offers to retry', () async {
      photos.renameError = offline;
      final bloc = await readyBloc();

      bloc.add(TagRenamed('perro', 'parque', 'playa'));
      final failed = await bloc.stream.firstWhere((s) => s.tagFailure != null);

      expect(tagsOf(failed), ['perro', 'parque', 'pelota']);
      expect(failed.tagFailure!.message, 'No pudimos guardar la etiqueta');
      expect(failed.tagFailure!.canRetry, isTrue);
      final retry = failed.tagFailure!.retry as TagRenamed;
      expect(
        (retry.photoId, retry.from, retry.text),
        ('perro', 'parque', 'playa'),
      );

      // «Reintentar» sends the same text again.
      photos.renameError = null;
      bloc.add(retry);
      await bloc.stream.first;
      await Future<void>.delayed(Duration.zero);

      expect(tagsOf(bloc.state), ['perro', 'playa', 'pelota']);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
      await bloc.close();
    });

    test('a repeated tag changes nothing and cannot be retried', () async {
      final bloc = await readyBloc();

      bloc.add(TagRenamed('perro', 'parque', 'PERRO'));
      final failed = await bloc.stream.first;

      expect(tagsOf(failed), ['perro', 'parque', 'pelota']);
      expect(failed.tagFailure!.message, 'Esa etiqueta ya está en la foto');
      expect(failed.tagFailure!.canRetry, isFalse);
      expect(photos.renamed, isEmpty);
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

    test('a failure keeps a change made meanwhile to another tag', () async {
      photos.renameGate = Completer<void>();
      photos.renameError = offline;
      final bloc = await readyBloc();

      bloc
        ..add(TagRenamed('perro', 'parque', 'playa'))
        ..add(TagRenamed('perro', 'pelota', 'balón'));
      await bloc.stream.firstWhere((s) => tagsOf(s).contains('balón'));
      photos.renameGate!.complete();
      await bloc.stream.firstWhere(
        (s) => s.tagFailure != null && !tagsOf(s).contains('playa'),
      );
      await Future<void>.delayed(Duration.zero);

      // Both failed here, so both are back; each one only undid itself.
      expect(tagsOf(bloc.state), ['perro', 'parque', 'pelota']);
      await bloc.close();
    });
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

    testWidgets('a failed save tells it and «Reintentar» sends it again', (
      tester,
    ) async {
      photos.photos.add(dog);
      photos.renameError = offline;
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), 'playa');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('No pudimos guardar la etiqueta'), findsOneWidget);
      expect(find.text('parque'), findsOneWidget);

      photos.renameError = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('playa'), findsOneWidget);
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
