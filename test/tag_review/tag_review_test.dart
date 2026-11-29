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
import 'package:memorylens/features/tag_review/ui/widgets/review_photo_card.dart';
import 'package:memorylens/features/tag_review/ui/widgets/tag_chip.dart';
import 'package:memorylens/injection_container.dart';

import 'fake_tag_review_repository.dart';

void main() {
  late FakeTagReviewRepository photos;

  const pageSize = GetPendingReviewUseCase.pageSize;
  const confirmButton = 'Confirmar todo y salir';

  final invoice = ReviewPhoto(
    id: 'factura',
    title: 'Café en Juan Valdez',
    thumbnailUrl: 'https://example.com/thumbs/factura.jpg?token=1',
    category: 'Factura',
    invoice: const InvoiceDetails(
      purchaseType: 'Cafetería',
      total: Money(amount: 23.1, currency: 'USD'),
    ),
    tags: const ['bebida', 'cafetería', 'recibo'],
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

  group('a row of foto (HU-16)', () {
    test('reads the invoice data, the category and the tags in order', () {
      final photo = SupabaseTagReviewDataSource.photoFrom({
        'id': 'factura',
        'titulo': ' Café en Juan Valdez ',
        'url_imagen': 'u/a.jpg',
        'ruta_miniatura': 'u/thumbs/a.jpg',
        'tipo_compra': 'Cafetería',
        'monto': 23.1,
        'moneda': 'USD',
        'categoria': {'nombre': 'Factura'},
        'foto_etiqueta': [
          {
            'etiqueta': {'nombre': 'recibo'},
          },
          {
            'etiqueta': {'nombre': 'cafetería'},
          },
          {
            'etiqueta': {'nombre': 'bebida'},
          },
        ],
      }, thumbnailUrl: 'https://example.com/a.jpg');

      expect(photo.title, 'Café en Juan Valdez');
      expect(photo.thumbnailUrl, 'https://example.com/a.jpg');
      expect(photo.category, 'Factura');
      expect(photo.invoice?.purchaseType, 'Cafetería');
      expect(photo.invoice?.total, const Money(amount: 23.1, currency: 'USD'));
      expect(photo.tags, ['bebida', 'cafetería', 'recibo']);
    });

    test('a photo with no category, data or tags still reads', () {
      final photo = SupabaseTagReviewDataSource.photoFrom({
        'id': 'p1',
        'titulo': null,
        'url_imagen': 'u/a.jpg',
        'ruta_miniatura': null,
        'tipo_compra': null,
        'monto': null,
        'moneda': null,
        'categoria': null,
        'foto_etiqueta': null,
      });

      expect(photo.title, isNull);
      expect(photo.category, isNull);
      expect(photo.invoice, isNull);
      expect(photo.tags, isEmpty);
      expect(photo.summary, isNull);
    });

    test('purchase data outside «Factura» is ignored', () {
      final photo = SupabaseTagReviewDataSource.photoFrom({
        'id': 'p1',
        'url_imagen': 'u/a.jpg',
        'tipo_compra': 'Cafetería',
        'monto': 10,
        'moneda': 'USD',
        'categoria': {'nombre': 'Comida'},
        'foto_etiqueta': const [],
      });

      expect(photo.invoice, isNull);
      expect(photo.summary, 'Comida');
    });

    test('the thumbnail is signed, or the image when it has none', () {
      expect(
        SupabaseTagReviewDataSource.thumbnailPath({
          'url_imagen': 'u/a.jpg',
          'ruta_miniatura': 'u/thumbs/a.jpg',
        }),
        'u/thumbs/a.jpg',
      );
      expect(
        SupabaseTagReviewDataSource.thumbnailPath({
          'url_imagen': 'u/a.jpg',
          'ruta_miniatura': null,
        }),
        'u/a.jpg',
      );
    });
  });

  group('the chips of a photo', () {
    test('an invoice shows category, purchase type and total (CA4)', () {
      expect(invoice.summary, r'Factura · Cafetería · $23.10');
    });

    test('the purchase type is not repeated among the tags', () {
      expect(invoice.otherTags, ['bebida', 'recibo']);
    });

    test('any other photo shows its category and every tag', () {
      const photo = ReviewPhoto(
        id: 'p1',
        category: 'Mascotas',
        tags: ['perro', 'parque'],
      );

      expect(photo.summary, 'Mascotas');
      expect(photo.otherTags, ['perro', 'parque']);
    });
  });

  group('pages of the review', () {
    test('the first page asks from the start', () async {
      photos.photos.addAll(reviewPhotos(3));

      final list = await sl<GetPendingReviewUseCase>()();

      expect(photos.pages, [(0, pageSize)]);
      expect(list.photos.map((p) => p.id), ['p0', 'p1', 'p2']);
      expect(list.hasMore, isFalse);
    });

    test('a full page means there may be more, and the next follows', () async {
      photos.photos.addAll(reviewPhotos(pageSize + 2));
      final useCase = sl<GetPendingReviewUseCase>();

      final first = await useCase();
      expect(first.hasMore, isTrue);

      final second = await useCase.next(first);
      expect(photos.pages.last, (pageSize, pageSize));
      expect(second.photos, hasLength(pageSize + 2));
      expect(second.hasMore, isFalse);
    });

    test('a photo that shows up twice is kept once', () async {
      photos.photos.addAll(reviewPhotos(pageSize));
      final useCase = sl<GetPendingReviewUseCase>();
      final first = await useCase();
      // A new photo moved the list: the last one of the first page comes
      // again as the first of the next.
      photos.photos.insert(0, const ReviewPhoto(id: 'nueva'));

      final second = await useCase.next(first);

      expect(second.photos, hasLength(pageSize));
      expect(second.photos.map((p) => p.id).toSet(), hasLength(pageSize));
    });
  });

  group('TagReviewBloc', () {
    test('loads the count and the first page', () async {
      photos.photos.addAll(reviewPhotos(pageSize + 5));
      final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());

      final state = await bloc.stream.firstWhere(
        (s) => s.status != TagReviewStatus.loading,
      );

      expect(state.status, TagReviewStatus.ready);
      expect(state.pendingCount, pageSize + 5);
      expect(state.list.photos, hasLength(pageSize));
      expect(state.list.hasMore, isTrue);
      await bloc.close();
    });

    test('a failure shows its message', () async {
      photos.error = const AppException('No pudimos conectarnos.');
      final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());

      final state = await bloc.stream.firstWhere(
        (s) => s.status != TagReviewStatus.loading,
      );

      expect(state.status, TagReviewStatus.failure);
      expect(state.errorMessage, 'No pudimos conectarnos.');
      await bloc.close();
    });

    test('asks one more page at a time, and stops at the end', () async {
      photos.photos.addAll(reviewPhotos(pageSize + 1));
      final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());
      await bloc.stream.firstWhere((s) => s.status == TagReviewStatus.ready);

      bloc
        ..add(MoreReviewPhotosRequested())
        ..add(MoreReviewPhotosRequested());
      final state = await bloc.stream.firstWhere(
        (s) => !s.loadingMore && s.list.photos.length == pageSize + 1,
      );
      bloc.add(MoreReviewPhotosRequested());
      await Future<void>.delayed(Duration.zero);

      expect(state.list.hasMore, isFalse);
      expect(photos.pages, [(0, pageSize), (pageSize, pageSize)]);
      await bloc.close();
    });

    test('a failed page keeps what was loaded', () async {
      photos.photos.addAll(reviewPhotos(pageSize + 1));
      photos.pageError = const AppException(
        'Sin conexión',
        kind: AppErrorKind.network,
      );
      final bloc = sl<TagReviewBloc>()..add(TagReviewStarted());
      await bloc.stream.firstWhere((s) => s.status == TagReviewStatus.ready);

      bloc.add(MoreReviewPhotosRequested());
      await bloc.stream.firstWhere((s) => s.loadingMore);
      final state = await bloc.stream.firstWhere((s) => !s.loadingMore);

      expect(state.status, TagReviewStatus.ready);
      expect(state.list.photos, hasLength(pageSize));
      expect(state.list.hasMore, isTrue);
      await bloc.close();
    });
  });

  group('TagReviewScreen', () {
    Future<void> pumpReview(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/recuerdos',
          routes: {
            '/recuerdos': (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/revisar-etiquetas'),
                child: const Text('Inicio'),
              ),
            ),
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

    testWidgets('shows «Análisis completado» and «N fotos listas» (CA1, CA2)', (
      tester,
    ) async {
      photos.photos.addAll([invoice, ...reviewPhotos(2)]);

      await pumpReview(tester);

      expect(find.text('Revisar etiquetas'), findsOneWidget);
      expect(find.text('Análisis completado'), findsOneWidget);
      expect(find.text('3 fotos listas'), findsOneWidget);
      expect(
        find.text(
          'Ajusta lo necesario. Si sales, se guardarán automáticamente',
        ),
        findsOneWidget,
      );
    });

    testWidgets('one photo is «1 foto lista»', (tester) async {
      photos.photos.addAll(reviewPhotos(1));

      await pumpReview(tester);

      expect(find.text('1 foto lista'), findsOneWidget);
    });

    testWidgets('N counts every pending photo, not only the loaded ones', (
      tester,
    ) async {
      photos.photos.addAll(reviewPhotos(pageSize + 10));

      await pumpReview(tester);

      expect(find.text('${pageSize + 10} fotos listas'), findsOneWidget);
    });

    testWidgets('each photo shows its image and its tags as chips (CA3, CA4)', (
      tester,
    ) async {
      photos.photos.addAll([invoice, ...reviewPhotos(1)]);

      await pumpReview(tester);

      expect(find.text('Café en Juan Valdez'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ReviewPhotoCard).first,
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TagChip, r'Factura · Cafetería · $23.10'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TagChip, 'bebida'), findsOneWidget);
      expect(find.widgetWithText(TagChip, 'recibo'), findsOneWidget);
      // The purchase type is already in the first chip.
      expect(find.widgetWithText(TagChip, 'cafetería'), findsNothing);
      expect(find.widgetWithText(TagChip, 'Lugar'), findsOneWidget);
      expect(find.widgetWithText(TagChip, 'etiqueta 0'), findsOneWidget);
    });

    testWidgets('the list scrolls and «Confirmar todo y salir» stays (CA5)', (
      tester,
    ) async {
      photos.photos.addAll(reviewPhotos(6));
      await pumpReview(tester);
      final button = find.text(confirmButton);
      final before = tester.getTopLeft(button);

      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();

      expect(find.text('Análisis completado'), findsNothing);
      expect(find.text('Foto 5'), findsOneWidget);
      expect(tester.getTopLeft(button), before);
    });

    testWidgets('scrolling to the end loads the next page', (tester) async {
      photos.photos.addAll(reviewPhotos(pageSize + 3));
      await pumpReview(tester);

      await tester.dragUntilVisible(
        find.text('Foto ${pageSize + 2}'),
        find.byType(ListView),
        const Offset(0, -600),
      );

      expect(photos.pages, [(0, pageSize), (pageSize, pageSize)]);
    });

    testWidgets('the back button goes to the home (CA6)', (tester) async {
      photos.photos.addAll(reviewPhotos(1));
      await pumpReview(tester);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();

      expect(find.byType(TagReviewScreen), findsNothing);
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('«Confirmar todo y salir» goes to the home', (tester) async {
      photos.photos.addAll(reviewPhotos(1));
      await pumpReview(tester);

      await tester.tap(find.text(confirmButton));
      await tester.pumpAndSettle();

      expect(find.byType(TagReviewScreen), findsNothing);
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('«Confirmar todo y salir» marks the photos as reviewed '
        '(HU-19, HU-14 CA4)', (tester) async {
      photos.photos.addAll(reviewPhotos(3));
      await pumpReview(tester);

      await tester.tap(find.text(confirmButton));
      await tester.pumpAndSettle();

      expect(photos.confirmed, 1);
      expect(await photos.countPending(), 0);
    });

    testWidgets('the button shows it is confirming', (tester) async {
      photos.photos.addAll(reviewPhotos(1));
      photos.confirmGate = Completer<void>();
      await pumpReview(tester);

      await tester.tap(find.text(confirmButton));
      await tester.pump();

      expect(find.text(confirmButton), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      photos.confirmGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('a confirmation that fails says so and stays', (tester) async {
      photos.photos.addAll(reviewPhotos(1));
      photos.confirmError = const AppException(
        'No pudimos conectarnos.',
        kind: AppErrorKind.network,
      );
      await pumpReview(tester);

      await tester.tap(find.text(confirmButton));
      await tester.pumpAndSettle();

      expect(find.text('No pudimos conectarnos.'), findsOneWidget);
      expect(find.byType(TagReviewScreen), findsOneWidget);
      expect(photos.confirmed, 0);

      photos.confirmError = null;
      await tester.tap(find.text(confirmButton));
      await tester.pumpAndSettle();
      expect(photos.confirmed, 1);
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('with nothing to review there is no empty list', (
      tester,
    ) async {
      await pumpReview(tester);

      expect(find.text('No hay fotos por revisar'), findsOneWidget);
      expect(find.text(confirmButton), findsNothing);

      await tester.tap(find.text('Volver a Recuerdos'));
      await tester.pumpAndSettle();
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('a failure offers «Reintentar»', (tester) async {
      photos.error = const AppException('No pudimos conectarnos.');
      await pumpReview(tester);

      expect(find.text('No pudimos conectarnos.'), findsOneWidget);

      photos.error = null;
      photos.photos.addAll(reviewPhotos(2));
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('2 fotos listas'), findsOneWidget);
    });

    testWidgets('a spinner shows while the photos load', (tester) async {
      photos.pageGate = Completer<void>();
      photos.photos.addAll(reviewPhotos(1));
      tester.view.physicalSize = const Size(430, 900);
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
      await tester.pump();

      expect(find.bySemanticsLabel('Cargando fotos'), findsOneWidget);

      photos.pageGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('1 foto lista'), findsOneWidget);
    });
  });
}
