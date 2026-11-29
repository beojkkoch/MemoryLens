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
import 'package:memorylens/features/tag_review/domain/usecases/add_tag_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/confirm_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/count_pending_review_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/get_pending_review_usecase.dart';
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

  /// A photo with [count] tags, «t0», «t1»…
  ReviewPhoto withTags(int count, {String id = 'llena'}) {
    return ReviewPhoto(
      id: id,
      title: 'Foto llena',
      category: 'Lugar',
      tags: [for (var i = 0; i < count; i++) 't$i'],
    );
  }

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

  group('the rules of a new tag (HU-18)', () {
    test('it is saved lowercase, with single spaces', () {
      expect(
        AddTagUseCase.newTagFor(dog, '  Golden   Retriever '),
        'golden retriever',
      );
    });

    test('an empty field adds nothing', () {
      expect(AddTagUseCase.newTagFor(dog, '   '), isNull);
    });

    test('a tag the photo has, in any case, is not taken (CA3)', () {
      expect(
        () => AddTagUseCase.newTagFor(dog, 'PARQUE'),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            'Esa etiqueta ya está en la foto',
          ),
        ),
      );
    });

    test('at 10 tags no more are taken (CA4)', () {
      expect(withTags(9).canAddTag, isTrue);
      expect(withTags(10).canAddTag, isFalse);
      expect(
        () => AddTagUseCase.newTagFor(withTags(10), 'nueva'),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            'Esta foto ya tiene 10 etiquetas, el máximo',
          ),
        ),
      );
    });

    test('the purchase type of an invoice does not count for the limit', () {
      final invoice = ReviewPhoto(
        id: 'factura',
        category: 'Factura',
        invoice: const InvoiceDetails(
          purchaseType: 'Cafetería',
          total: Money(amount: 23.1, currency: 'USD'),
        ),
        tags: ['cafetería', for (var i = 0; i < 9; i++) 't$i'],
      );

      expect(invoice.otherTags, hasLength(9));
      expect(invoice.canAddTag, isTrue);
    });

    test('a new tag goes at the end (CA2)', () {
      expect(dog.withTagAdded('labrador').tags, [
        'perro',
        'parque',
        'pelota',
        'labrador',
      ]);
    });

    test('a removed tag can come back to the same place (CA6)', () {
      final without = dog.withTagRemoved('parque');
      expect(without.tags, ['perro', 'pelota']);
      expect(without.withTagRestored('parque', 1).tags, dog.tags);
    });

    test('a photo can be left with no tags (CA7)', () {
      final empty = dog
          .withTagRemoved('perro')
          .withTagRemoved('parque')
          .withTagRemoved('pelota');
      expect(empty.tags, isEmpty);
      expect(empty.canAddTag, isTrue);
    });

    test('only a real tag reaches the account', () async {
      final useCase = sl<AddTagUseCase>();

      expect(await useCase(dog, ''), isNull);
      expect(photos.saves, isEmpty);

      expect(await useCase(dog, 'Labrador'), 'labrador');
      expect(photos.saves, ['+labrador']);
    });
  });

  group('the order of the tags', () {
    test('the tags go in the order they were put, then by name', () {
      final photo = SupabaseTagReviewDataSource.photoFrom({
        'id': 'p1',
        'url_imagen': 'u/a.jpg',
        'categoria': {'nombre': 'Lugar'},
        'foto_etiqueta': [
          {
            'agregada_en': '2026-11-29T10:00:00+00:00',
            'etiqueta': {'nombre': 'zapato'},
          },
          {
            'agregada_en': '2026-11-20T10:00:00+00:00',
            'etiqueta': {'nombre': 'playa'},
          },
          {
            'agregada_en': '2026-11-20T10:00:00+00:00',
            'etiqueta': {'nombre': 'arena'},
          },
        ],
      });

      // The ones of the AI by name; the one the person added, last.
      expect(photo.tags, ['arena', 'playa', 'zapato']);
    });
  });

  group('TagReviewBloc adding and removing tags', () {
    Future<TagReviewBloc> readyBloc() async {
      photos.photos.add(dog);
      final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());
      await bloc.stream.firstWhere((s) => s.status == TagReviewStatus.ready);
      return bloc;
    }

    List<String> tagsOf(TagReviewState state) => state.list.photos.first.tags;

    test('a new tag shows at the end and is saved', () async {
      final bloc = await readyBloc();

      bloc.add(TagAdded('perro', 'Labrador'));
      final added = await bloc.stream.first;
      expect(tagsOf(added), ['perro', 'parque', 'pelota', 'labrador']);

      await Future<void>.delayed(Duration.zero);
      expect(photos.saves, ['+labrador']);
      await bloc.close();
    });

    test('a failed new tag goes away and can be retried', () async {
      photos.addError = offline;
      final bloc = await readyBloc();

      bloc.add(TagAdded('perro', 'labrador'));
      final failed = await bloc.stream.firstWhere((s) => s.tagFailure != null);

      expect(tagsOf(failed), ['perro', 'parque', 'pelota']);
      expect(failed.tagFailure!.message, 'No pudimos guardar la etiqueta');
      expect(failed.tagFailure!.retry, isA<TagAdded>());

      photos.addError = null;
      bloc.add(failed.tagFailure!.retry!);
      await bloc.stream.first;
      await Future<void>.delayed(Duration.zero);
      expect(tagsOf(bloc.state), ['perro', 'parque', 'pelota', 'labrador']);
      await bloc.close();
    });

    test('a repeated tag is told and nothing changes', () async {
      final bloc = await readyBloc();

      bloc.add(TagAdded('perro', 'Pelota'));
      final failed = await bloc.stream.first;

      expect(tagsOf(failed), dog.tags);
      expect(failed.tagFailure!.message, 'Esa etiqueta ya está en la foto');
      expect(failed.tagFailure!.canRetry, isFalse);
      expect(photos.saves, isEmpty);
      await bloc.close();
    });

    test('a removed tag goes away at once and can be undone', () async {
      final bloc = await readyBloc();

      bloc.add(TagRemoved('perro', 'parque'));
      final removed = await bloc.stream.first;
      expect(tagsOf(removed), ['perro', 'pelota']);
      expect(removed.removedTag!.tag, 'parque');
      expect(removed.removedTag!.index, 1);

      bloc.add(TagRemovalUndone('perro', 'parque', 1));
      final back = await bloc.stream.first;
      expect(tagsOf(back), ['perro', 'parque', 'pelota']);

      await Future<void>.delayed(Duration.zero);
      expect(photos.saves, ['-parque', '+parque']);
      await bloc.close();
    });

    test('the undo reaches the account after the removal it undoes', () async {
      photos.removeGate = Completer<void>();
      final bloc = await readyBloc();

      bloc
        ..add(TagRemoved('perro', 'parque'))
        ..add(TagRemovalUndone('perro', 'parque', 1));
      await bloc.stream.firstWhere((s) => tagsOf(s).contains('parque'));
      expect(photos.saves, isEmpty);

      photos.removeGate!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(photos.saves, ['-parque', '+parque']);
      await bloc.close();
    });

    test('a failed removal brings the tag back to its place', () async {
      photos.removeError = offline;
      final bloc = await readyBloc();

      bloc.add(TagRemoved('perro', 'parque'));
      final failed = await bloc.stream.firstWhere((s) => s.tagFailure != null);

      expect(tagsOf(failed), ['perro', 'parque', 'pelota']);
      expect(failed.tagFailure!.message, 'No pudimos eliminar la etiqueta');
      expect(failed.tagFailure!.retry, isA<TagRemoved>());
      await bloc.close();
    });

    test('the last tag can be removed (CA7)', () async {
      photos.photos.add(const ReviewPhoto(id: 'una', tags: ['sola']));
      final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());
      await bloc.stream.firstWhere((s) => s.status == TagReviewStatus.ready);

      bloc.add(TagRemoved('una', 'sola'));
      final removed = await bloc.stream.first;

      expect(removed.list.photos.first.tags, isEmpty);
      await bloc.close();
    });
  });

  group('the card', () {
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

    testWidgets('has the pencil and «+» next to the title (CA1)', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      expect(find.byTooltip('Editar etiquetas'), findsOneWidget);
      expect(find.byTooltip('Agregar etiqueta'), findsOneWidget);
    });

    testWidgets('«+» opens a field, and the new tag goes at the end (CA2)', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.byTooltip('Agregar etiqueta'));
      await tester.pump();
      expect(field(), findsOneWidget);

      await tester.enterText(field(), 'Labrador');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(field(), findsNothing);
      final labels = [
        for (final chip in tester.widgetList<EditableTagChip>(
          find.byType(EditableTagChip),
        ))
          chip.label,
      ];
      expect(labels, ['perro', 'parque', 'pelota', 'labrador']);
      expect(photos.saves, ['+labrador']);
    });

    testWidgets('an empty new tag closes the field and adds nothing', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.byTooltip('Agregar etiqueta'));
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(field(), findsNothing);
      expect(find.byType(EditableTagChip), findsNWidgets(3));
      expect(photos.saves, isEmpty);
    });

    testWidgets('a repeated new tag is told (CA3)', (tester) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.byTooltip('Agregar etiqueta'));
      await tester.pump();
      await tester.enterText(field(), 'PERRO');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Esa etiqueta ya está en la foto'), findsOneWidget);
      expect(find.byType(EditableTagChip), findsNWidgets(3));
    });

    testWidgets('at 10 tags «+» tells the limit and opens nothing (CA4)', (
      tester,
    ) async {
      photos.photos.add(withTags(10));
      await pumpReview(tester);

      await tester.tap(find.byTooltip('Agregar etiqueta'));
      await tester.pump();

      expect(field(), findsNothing);
      expect(
        find.text('Esta foto ya tiene 10 etiquetas, el máximo'),
        findsOneWidget,
      );
    });

    testWidgets('the pencil shows an «x» on every tag (CA5)', (tester) async {
      photos.photos.add(dog);
      await pumpReview(tester);
      expect(find.bySemanticsLabel('Eliminar etiqueta parque'), findsNothing);

      await tester.tap(find.byTooltip('Editar etiquetas'));
      await tester.pump();

      expect(find.bySemanticsLabel('Eliminar etiqueta perro'), findsOneWidget);
      expect(find.bySemanticsLabel('Eliminar etiqueta parque'), findsOneWidget);
      expect(find.bySemanticsLabel('Eliminar etiqueta pelota'), findsOneWidget);

      await tester.tap(find.byTooltip('Terminar edición'));
      await tester.pump();
      expect(find.bySemanticsLabel('Eliminar etiqueta parque'), findsNothing);
    });

    testWidgets('the «x» removes the tag at once and saves it (CA5)', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);
      await tester.tap(find.byTooltip('Editar etiquetas'));
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Eliminar etiqueta parque'));
      await tester.pump();

      expect(find.text('parque'), findsNothing);
      expect(find.text('Etiqueta eliminada'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(photos.saves, ['-parque']);
    });

    testWidgets('«Deshacer» brings the tag back to its place (CA6)', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);
      await tester.tap(find.byTooltip('Editar etiquetas'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Eliminar etiqueta parque'));
      // The snack bar slides in.
      await tester.pumpAndSettle();

      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();

      final labels = [
        for (final chip in tester.widgetList<EditableTagChip>(
          find.byType(EditableTagChip),
        ))
          chip.label,
      ];
      expect(labels, ['perro', 'parque', 'pelota']);
      expect(photos.saves, ['-parque', '+parque']);
    });

    testWidgets('«Deshacer» goes away after a few seconds (CA6)', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);
      await tester.tap(find.byTooltip('Editar etiquetas'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Eliminar etiqueta parque'));
      // The time starts once the snack bar is in.
      await tester.pumpAndSettle();
      expect(find.text('Deshacer'), findsOneWidget);

      await tester.pump(TagReviewScreen.undoDuration);
      await tester.pumpAndSettle();

      expect(find.text('Deshacer'), findsNothing);
      expect(find.text('parque'), findsNothing);
    });

    testWidgets('a photo can be left with no tags (CA7)', (tester) async {
      photos.photos.add(
        const ReviewPhoto(id: 'una', title: 'Una', tags: ['sola']),
      );
      await pumpReview(tester);
      await tester.tap(find.byTooltip('Editar etiquetas'));
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Eliminar etiqueta sola'));
      await tester.pumpAndSettle();

      expect(find.byType(EditableTagChip), findsNothing);
      // The card is still there to add one.
      expect(find.byTooltip('Agregar etiqueta'), findsOneWidget);
    });

    testWidgets('a failed removal brings the tag back and tells it', (
      tester,
    ) async {
      photos.photos.add(dog);
      photos.removeError = offline;
      await pumpReview(tester);
      await tester.tap(find.byTooltip('Editar etiquetas'));
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Eliminar etiqueta parque'));
      await tester.pumpAndSettle();

      expect(find.text('parque'), findsOneWidget);
      expect(find.text('No pudimos eliminar la etiqueta'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    });

    testWidgets('one field at a time: «+» closes a chip being corrected', (
      tester,
    ) async {
      photos.photos.add(dog);
      await pumpReview(tester);

      await tester.tap(find.text('parque'));
      await tester.pump();
      await tester.enterText(field(), 'playa');
      await tester.tap(find.byTooltip('Agregar etiqueta'));
      await tester.pumpAndSettle();

      // The correction was kept, and only the new field is open.
      expect(field(), findsOneWidget);
      expect(find.text('playa'), findsOneWidget);
      expect(photos.renamed, [('perro', 'parque', 'playa')]);
    });
  });
}
