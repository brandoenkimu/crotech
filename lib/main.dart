import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'presentation/viewmodels/auth_viewmodel.dart';
import 'presentation/viewmodels/detection_viewmodel.dart';
import 'presentation/viewmodels/camera_viewmodel.dart';
import 'presentation/viewmodels/history_viewmodel.dart';
import 'presentation/viewmodels/home_viewmodel.dart';

import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/auth/signup_screen.dart';
import 'presentation/screens/auth/verify_email_screen.dart';
import 'presentation/screens/home_feed_screen.dart';
import 'presentation/screens/camera_screen.dart';
import 'presentation/screens/result_screen.dart';
import 'presentation/screens/history_screen.dart';
import 'presentation/screens/profile_screen.dart';
import 'presentation/screens/detection_detail_screen.dart';
import 'presentation/screens/comments_screen.dart';
import 'presentation/screens/crop_detail_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/screens/following_screen.dart';

import 'core/themes/app_theme.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables from .env file
  try {
    await dotenv.load(fileName: ".env");
    debugPrint('✅ Environment variables loaded successfully');
  } catch (e) {
    debugPrint('⚠️ Warning: Could not load .env file: $e');
    debugPrint('📝 Gemini AI will use fallback mock detection');
  }

  // Initialize Firebase
  await _initializeFirebase();

  runApp(const MyApp());
}

/// Handles Firebase initialization with error reporting
Future<void> _initializeFirebase() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('✅ Firebase initialized successfully');
    } else {
      debugPrint('✅ Firebase already initialized');
    }
  } catch (e) {
    debugPrint('❌ Firebase initialization error: $e');
    debugPrint('⚠️ The app may not function correctly without Firebase');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => DetectionViewModel()),
        ChangeNotifierProvider(create: (_) => CameraViewModel()),
        ChangeNotifierProvider(create: (_) => HistoryViewModel()),
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
      ],
      child: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          return MaterialApp.router(
            title: 'CROPTECH',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.system,
            routerConfig: _createRouter(authVM),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }

  GoRouter _createRouter(AuthViewModel authVM) {
    // Listen to auth state changes to refresh routes
    return GoRouter(
      refreshListenable: authVM, // Notifies the router when auth state changes
      initialLocation: '/',
      redirect: (context, state) {
        final isAuthenticated = authVM.isAuthenticated;
        final isEmailVerified = authVM.isEmailVerified;
        final isLoggingIn = state.matchedLocation == '/login' ||
            state.matchedLocation == '/signup';
        final isVerifyEmail = state.matchedLocation == '/verify-email';

        // Not authenticated → go to login (unless already on login/signup)
        if (!isAuthenticated && !isLoggingIn) return '/login';

        // Authenticated but email not verified → go to verify email (unless already there)
        if (isAuthenticated && !isEmailVerified && !isVerifyEmail) return '/verify-email';

        // Authenticated and email verified, but on login/signup/verify-email → go home
        if (isAuthenticated && isEmailVerified && (isLoggingIn || isVerifyEmail)) return '/';

        // No redirect needed
        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          name: 'home',
          builder: (_, __) => const HomeFeedScreen(),
        ),
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/signup',
          name: 'signup',
          builder: (_, __) => const SignUpScreen(),
        ),
        GoRoute(
          path: '/verify-email',
          name: 'verify-email',
          builder: (_, __) => const VerifyEmailScreen(),
        ),
        GoRoute(
          path: '/camera',
          name: 'camera',
          builder: (_, state) {
            final extra = state.extra;
            if (extra is Map) {
              return CameraScreen(
                initialCrop: extra['crop'] as String?,
                initialSource: extra['source'] as String?,
              );
            } else if (extra is String) {
              return CameraScreen(initialCrop: extra);
            } else {
              return const CameraScreen();
            }
          },
        ),
        GoRoute(
          path: '/result',
          name: 'result',
          builder: (_, state) {
            final detection = state.extra;
            return ResultScreen(initialDetection: detection);
          },
        ),
        GoRoute(
          path: '/history',
          name: 'history',
          builder: (_, __) => const HistoryScreen(),
        ),
        GoRoute(
          path: '/profile',
          name: 'profile',
          builder: (_, __) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/detection-detail',
          name: 'detection-detail',
          builder: (_, __) => const DetectionDetailScreen(),
        ),
        GoRoute(
          path: '/comments/:detectionId',
          name: 'comments',
          builder: (_, state) => CommentsScreen(
            detectionId: state.pathParameters['detectionId']!,
          ),
        ),
        GoRoute(
          path: '/crop-detail/:crop',
          name: 'crop-detail',
          builder: (_, state) {
            final crop = state.pathParameters['crop']!;
            return CropDetailScreen(crop: crop);
          },
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (_, __) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/following',
          name: 'following',
          builder: (_, __) => const FollowingScreen(),
        ),
      ],
    );
  }
}