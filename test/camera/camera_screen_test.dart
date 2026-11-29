import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_bloc.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_event.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_state.dart';
import 'package:memorylens/features/camera/ui/screens/camera_screen.dart';
import 'package:memorylens/features/camera/ui/widgets/camera_controls_overlay.dart';
import 'package:memorylens/features/camera_access/domain/entities/camera_permission_status.dart';
import 'package:memorylens/injection_container.dart';

import 'camera_test_setup.dart';
import 'fake_camera_permission_repository.dart';

void main() {
  late FakeCameraPermissionRepository permission;

  const message = 'Memory Lens necesita la cámara para tomar fotos';
  const settingsButton = 'Abrir ajustes';
  const homeButton = 'Volver al inicio';
  const previewKey = Key('preview');

  /// Lens the stand-in preview was last built for.
  CameraLens? shownLens;

  setUp(() async {
    permission = await registerCameraFakes();
    shownLens = null;
  });

  /// Opens the camera on top of a stand-in home, like from Recuerdos.
  Future<void> pumpCamera(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/recuerdos',
        routes: {
          '/recuerdos': (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.pushNamed(context, '/camara'),
                child: const Text('Inicio'),
              ),
            ),
          ),
          '/camara': (_) => BlocProvider(
            create: (_) => sl<CameraBloc>()..add(CameraStarted()),
            child: CameraScreen(
              previewBuilder: (lens, overlay, _) {
                shownLens = lens;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    const SizedBox(key: previewKey),
                    overlay,
                  ],
                );
              },
            ),
          ),
        },
      ),
    );
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
  }

  testWidgets('with the permission the preview shows', (tester) async {
    await pumpCamera(tester);

    expect(find.byKey(previewKey), findsOneWidget);
    expect(find.text(message), findsNothing);
  });

  testWidgets('CA1: a denial explains why, without «Abrir ajustes»', (
    tester,
  ) async {
    permission.requestResult = CameraPermissionStatus.denied;
    await pumpCamera(tester);

    expect(find.text(message), findsOneWidget);
    expect(find.text(settingsButton), findsNothing);
    expect(find.byKey(previewKey), findsNothing);
  });

  testWidgets('CA2: a blocked permission offers «Abrir ajustes»', (
    tester,
  ) async {
    permission.requestResult = CameraPermissionStatus.blocked;
    await pumpCamera(tester);

    expect(find.text(message), findsOneWidget);
    await tester.tap(find.text(settingsButton));
    await tester.pumpAndSettle();

    expect(permission.openSettingsCalls, 1);
  });

  testWidgets('CA3: «Volver al inicio» leaves the camera', (tester) async {
    permission.requestResult = CameraPermissionStatus.blocked;
    await pumpCamera(tester);

    await tester.tap(find.text(homeButton));
    await tester.pumpAndSettle();

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text(message), findsNothing);
  });

  testWidgets('CA4: back from the settings with it on, the preview shows', (
    tester,
  ) async {
    permission.requestResult = CameraPermissionStatus.blocked;
    await pumpCamera(tester);

    permission.checkResult = CameraPermissionStatus.granted;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byKey(previewKey), findsOneWidget);
    expect(find.text(message), findsNothing);
  });

  group('open and close (HU-31)', () {
    testWidgets('CA3: the back camera shows by default', (tester) async {
      await pumpCamera(tester);

      expect(find.byKey(previewKey), findsOneWidget);
      expect(shownLens, CameraLens.back);
    });

    testWidgets('CA4 and CA5: frame, top bar and bottom bar', (tester) async {
      await pumpCamera(tester);

      expect(find.byType(FocusFrame), findsOneWidget);
      expect(find.byTooltip('Cerrar cámara'), findsOneWidget);
      expect(find.text('AUTO'), findsOneWidget);
      expect(find.byTooltip('Cambiar cámara'), findsOneWidget);
      expect(find.byTooltip('Ir a la galería'), findsOneWidget);
      expect(find.byType(ShutterButton), findsOneWidget);
    });

    testWidgets('the switch button swaps back and front', (tester) async {
      await pumpCamera(tester);

      await tester.tap(find.byTooltip('Cambiar cámara'));
      await tester.pumpAndSettle();
      expect(shownLens, CameraLens.front);

      await tester.tap(find.byTooltip('Cambiar cámara'));
      await tester.pumpAndSettle();
      expect(shownLens, CameraLens.back);
    });

    testWidgets('CA6: «X» closes the camera and opens the home', (
      tester,
    ) async {
      await pumpCamera(tester);

      await tester.tap(find.byTooltip('Cerrar cámara'));
      await tester.pumpAndSettle();

      expect(find.text('Inicio'), findsOneWidget);
      expect(find.byKey(previewKey), findsNothing);
    });

    testWidgets('CA6: the device back button does the same', (tester) async {
      await pumpCamera(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Inicio'), findsOneWidget);
      expect(find.byKey(previewKey), findsNothing);
    });

    testWidgets('as the only route, back opens Recuerdos', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/camara',
          routes: {
            '/recuerdos': (_) => const Scaffold(body: Text('Recuerdos')),
            '/camara': (_) => BlocProvider(
              create: (_) => sl<CameraBloc>()..add(CameraStarted()),
              child: CameraScreen(previewBuilder: (_, overlay, _) => overlay),
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Recuerdos'), findsOneWidget);
    });
  });
}
