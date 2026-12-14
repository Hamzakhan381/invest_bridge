import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/demo_mode.dart';
import 'app/providers.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'features/auth/providers/auth_providers.dart';
import 'features/notifications/data/fcm_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var useDemoMode = false;
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.apiKey.startsWith('YOUR_') ||
        options.appId.startsWith('YOUR_')) {
      useDemoMode = true;
    } else {
      await Firebase.initializeApp(options: options);
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
  } catch (e) {
    debugPrint('Firebase unavailable, launching offline demo mode: $e');
    useDemoMode = true;
  }

  runApp(
    ProviderScope(
      overrides: useDemoMode ? createDemoOverrides() : const [],
      child: const MyApp(),
    ),
  );
}

/// Root application widget configured with GoRouter and Riverpod state.
class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  String? _fcmInitializedForUid;

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    ref.listen(currentUserProvider, (_, next) {
      final user = next.valueOrNull;
      if (user != null &&
          user.accountStatus == 'active' &&
          _fcmInitializedForUid != user.uid) {
        _fcmInitializedForUid = user.uid;
        ref.read(fcmServiceProvider).initializeForUser(
          user.uid,
          onNotificationTap: (data) {
            final route = data['route'] as String?;
            if (route != null && route.isNotEmpty) {
              router.push(route);
            }
          },
        );
      }
    });

    return MaterialApp.router(
      title: 'InvestBridge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: const Duration(milliseconds: 300),
      themeAnimationCurve: Curves.easeInOutCubic,
      routerConfig: router,
    );
  }
}
