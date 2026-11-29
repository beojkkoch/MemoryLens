import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:memorylens/features/connectivity/ui/bloc/connectivity_bloc.dart';
import 'package:memorylens/features/connectivity/ui/bloc/connectivity_event.dart';
import 'package:memorylens/features/connectivity/ui/widgets/connectivity_shell.dart';
import 'package:memorylens/features/error_handling/domain/usecases/report_error_usecase.dart';
import 'package:memorylens/features/error_handling/ui/global_error_handlers.dart';
import 'package:memorylens/features/error_handling/ui/observers/error_bloc_observer.dart';
import 'package:memorylens/features/error_handling/ui/observers/screen_tracker.dart';
import 'package:memorylens/features/photo_capture/domain/usecases/sync_captured_photos_usecase.dart';
import 'package:memorylens/features/tag_review/domain/usecases/save_tag_changes_usecase.dart';
import 'package:memorylens/injection_container.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:memorylens/features/analyzing/ui/screens/analyzing_screen.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_bloc.dart';
import 'package:memorylens/features/camera/ui/bloc/camera_event.dart';
import 'package:memorylens/features/camera/ui/screens/camera_screen.dart';
import 'package:memorylens/features/gallery_import/ui/bloc/gallery_import_bloc.dart';
import 'package:memorylens/features/gallery_import/ui/bloc/gallery_import_event.dart';
import 'package:memorylens/features/login/ui/bloc/login_bloc.dart';
import 'package:memorylens/features/photo_analysis/ui/bloc/photo_analysis_bloc.dart';
import 'package:memorylens/features/login/ui/screens/login_screen.dart';
import 'package:memorylens/features/memories/ui/bloc/memories_bloc.dart';
import 'package:memorylens/features/memories/ui/bloc/memories_event.dart';
import 'package:memorylens/features/chat/ui/bloc/chat_bloc.dart';
import 'package:memorylens/features/chat/ui/bloc/chat_event.dart';
import 'package:memorylens/features/chat/ui/screens/chat_screen.dart';
import 'package:memorylens/features/memories/ui/screens/memories_screen.dart';
import 'package:memorylens/features/photo_detail/ui/bloc/photo_detail_bloc.dart';
import 'package:memorylens/features/photo_detail/ui/bloc/photo_detail_event.dart';
import 'package:memorylens/features/photo_detail/ui/screens/photo_detail_screen.dart';
import 'package:memorylens/features/profile/ui/bloc/profile_bloc.dart';
import 'package:memorylens/features/profile/ui/bloc/profile_event.dart';
import 'package:memorylens/features/profile/ui/screens/profile_screen.dart';
import 'package:memorylens/features/register/ui/bloc/register_bloc.dart';
import 'package:memorylens/features/register/ui/screens/confirm_email_screen.dart';
import 'package:memorylens/features/register/ui/screens/register_screen.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_bloc.dart';
import 'package:memorylens/features/tag_review/ui/bloc/tag_review_event.dart';
import 'package:memorylens/features/tag_review/ui/screens/tag_review_screen.dart';
import 'package:memorylens/features/welcome/ui/screens/welcome_screen.dart';
import 'package:memorylens/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initDependencies();
  installGlobalErrorHandlers(
    tracker: sl<ScreenTracker>(),
    report: sl<ReportErrorUseCase>(),
  );
  Bloc.observer = sl<ErrorBlocObserver>();
  try {
    await Supabase.initialize(
      url: 'https://vhavapudcqyvwycqizun.supabase.co',
      publishableKey: 'sb_publishable_1frmhC5wlr2CPs3tWJhuXA_6Bruj-FY',
    );
  } catch (error, stack) {
    // The app still opens: each screen shows its own friendly message when it
    // needs the backend.
    unawaited(
      sl<ReportErrorUseCase>()(
        screen: ScreenTracker.unknownScreen,
        action: 'Supabase.initialize',
        error: error,
        stackTrace: stack,
      ),
    );
  }
  // The photos of the camera left in the queue go up when there is
  // connection (HU-33 CA3).
  sl<SyncCapturedPhotosUseCase>().start();
  // The changes of tags left on the device go up when there is connection
  // (HU-19, CA7).
  sl<SaveTagChangesUseCase>().start();
  runApp(const App());
}

/// Root widget that declares the theme and the named routes.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ConnectivityBloc>()..add(ConnectivityStarted()),
      child: MaterialApp(
        title: 'Memory Lens',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        navigatorObservers: [sl<ScreenTracker>()],
        builder: (context, child) => ColoredBox(
          color: AppColors.canvas,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: ConnectivityShell(child: child!),
            ),
          ),
        ),
        initialRoute: '/',
        routes: {
          '/': (_) => const WelcomeScreen(),
          '/login': (_) => BlocProvider(
            create: (_) => sl<LoginBloc>(),
            child: const LoginScreen(),
          ),
          '/register': (_) => BlocProvider(
            create: (_) => sl<RegisterBloc>(),
            child: const RegisterScreen(),
          ),
          '/confirm-email': (_) => const ConfirmEmailScreen(),
          '/recuerdos': (_) => BlocProvider(
            create: (_) => sl<MemoriesBloc>()..add(MemoriesStarted()),
            child: const MemoriesScreen(),
          ),
          '/analizando': (_) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) =>
                    sl<GalleryImportBloc>()..add(GalleryImportStarted()),
              ),
              BlocProvider(create: (_) => sl<PhotoAnalysisBloc>()),
            ],
            child: const AnalyzingScreen(),
          ),
          '/camara': (_) => BlocProvider(
            create: (_) => sl<CameraBloc>()..add(CameraStarted()),
            child: const CameraScreen(),
          ),
          // The id of the photo comes as the argument, from Recuerdos or the
          // chat (HU-28).
          '/foto': (context) {
            final photoId =
                ModalRoute.of(context)!.settings.arguments as String;
            return BlocProvider(
              create: (_) =>
                  sl<PhotoDetailBloc>()..add(PhotoDetailRequested(photoId)),
              child: PhotoDetailScreen(photoId: photoId),
            );
          },
          // The conversation to open comes as the argument; without it the
          // latest one opens (HU-20, HU-24).
          '/chat': (context) {
            final conversationId =
                ModalRoute.of(context)!.settings.arguments as String?;
            return BlocProvider(
              create: (_) => sl<ChatBloc>()..add(ChatStarted(conversationId)),
              child: ChatScreen(conversationId: conversationId),
            );
          },
          // The photos the AI just analyzed with their tags (HU-16).
          '/revisar-etiquetas': (_) => BlocProvider(
            create: (_) => sl<TagReviewBloc>()..add(TagReviewStarted()),
            child: const TagReviewScreen(),
          ),
          '/profile': (_) => BlocProvider(
            create: (_) => sl<ProfileBloc>()..add(ProfileRequested()),
            child: const ProfileScreen(),
          ),
        },
      ),
    );
  }
}
