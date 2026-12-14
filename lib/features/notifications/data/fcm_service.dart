import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/providers.dart';
import '../providers/notification_providers.dart';
import 'notification_repository.dart';

/// Top-level background FCM handler required by firebase_messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background FCM message received: ${message.messageId}');
}

/// Coordinates FCM permission prompts, token registration, and foreground/tap listeners.
class FcmService {
  static const String _permissionAskedKey = 'fcm_permission_requested';

  final FirebaseMessaging _messaging;
  final NotificationRepository _notificationRepository;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  String? _initializedUserId;

  FcmService({
    required FirebaseMessaging messaging,
    required NotificationRepository notificationRepository,
    // ignore: prefer_initializing_formals
  })  : _messaging = messaging,
        // ignore: prefer_initializing_formals
        _notificationRepository = notificationRepository;

  /// Requests permission once, persists device token, and registers listeners.
  Future<void> initializeForUser(
    String userId, {
    void Function(String title, String body, Map<String, dynamic> data)?
        onForegroundMessage,
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {
    if (userId.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyAsked = prefs.getBool(_permissionAskedKey) ?? false;
      if (!alreadyAsked) {
        await _notificationRepository.requestNotificationPermission();
        await prefs.setBool(_permissionAskedKey, true);
      }

      final token = await _notificationRepository.getFcmToken();
      if (token != null && token.isNotEmpty) {
        await _notificationRepository.saveFcmToken(userId, token);
      }
    } catch (e) {
      debugPrint('FCM setup warning (non-fatal): $e');
    }

    if (_initializedUserId == userId) {
      return;
    }
    _initializedUserId = userId;
    await dispose();

    try {
      _tokenRefreshSub = _messaging.onTokenRefresh.listen((newToken) async {
        try {
          await _notificationRepository.saveFcmToken(userId, newToken);
        } catch (e) {
          debugPrint('Failed to persist refreshed FCM token: $e');
        }
      });

      _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ?? 'Notification';
        final body = message.notification?.body ?? '';
        onForegroundMessage?.call(title, body, message.data);
      });

      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        onNotificationTap?.call(message.data);
      });

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        onNotificationTap?.call(initialMessage.data);
      }
    } catch (e) {
      debugPrint('FCM listener registration skipped: $e');
    }
  }

  /// Cancels active FCM stream subscriptions.
  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
    _tokenRefreshSub = null;
    _foregroundSub = null;
    _openedAppSub = null;
  }
}

/// Provider exposing [FcmService].
final fcmServiceProvider = Provider<FcmService>((ref) {
  final service = FcmService(
    messaging: ref.watch(firebaseMessagingProvider),
    notificationRepository: ref.watch(notificationRepositoryProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});
