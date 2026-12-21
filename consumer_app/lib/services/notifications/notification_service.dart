import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../core/constants/app_constants.dart';
import '../../core/l10n/locale_service.dart';
import '../supabase_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

/// Manages Firebase Cloud Messaging (FCM) push notifications and local
/// Android system-tray notifications on the `mandirm_alerts` channel.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const AndroidNotificationChannel _mandirmChannel =
      AndroidNotificationChannel(
    'mandirm_alerts',
    'Mandirm Seva & Puja Alerts',
    description:
        'Sacred puja reminders, Purnima/Ekadashi alerts, and prasad updates.',
    importance: Importance.max,
  );

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      await _localNotifications.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
      );

      if (Platform.isAndroid) {
        final androidPlugin =
            _localNotifications.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(_mandirmChannel);
      }
    } catch (e) {
      debugPrint('[NotificationService] Local init notice: $e');
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // Subscribe to broadcast topics for all devotees + selected language
      await messaging.subscribeToTopic('mandirm_all');
      final isHi = LocaleService().isHindi;
      await messaging.subscribeToTopic(isHi ? 'mandirm_hi' : 'mandirm_en');

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerTokenWithBackend(token);
      }

      messaging.onTokenRefresh.listen(_registerTokenWithBackend);

      // Show foreground notifications in the Android tray
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _showForegroundNotification(message);
      });
    } catch (e) {
      // Safe no-op until google-services.json is placed in android/app/
      debugPrint('[NotificationService] Firebase setup pending: $e');
    }
  }

  Future<void> syncLanguageTopic(bool isHindi) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final messaging = FirebaseMessaging.instance;
      if (isHindi) {
        await messaging.unsubscribeFromTopic('mandirm_en');
        await messaging.subscribeToTopic('mandirm_hi');
      } else {
        await messaging.unsubscribeFromTopic('mandirm_hi');
        await messaging.subscribeToTopic('mandirm_en');
      }
    } catch (_) {}
  }

  Future<void> _registerTokenWithBackend(String token) async {
    try {
      final userId = SupabaseService().currentUser?.id;
      final dio = Dio(BaseOptions(baseUrl: AppConstants.backendUrl));
      await dio.post('/notifications/register-token', data: {
        'fcm_token': token,
        'user_id': userId,
        'platform': Platform.isAndroid ? 'android' : 'ios',
        'language': LocaleService().isHindi ? 'hi' : 'en',
      });
    } catch (e) {
      debugPrint('[NotificationService] Token register notice: $e');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final isHi = LocaleService().isHindi;
    final data = message.data;
    final title = (isHi && (data['title_hi']?.toString().isNotEmpty ?? false))
        ? data['title_hi'].toString()
        : (message.notification?.title ?? 'Mandirm');
    final body = (isHi && (data['message_hi']?.toString().isNotEmpty ?? false))
        ? data['message_hi'].toString()
        : (message.notification?.body ?? '');

    if (title.isEmpty && body.isEmpty) return;

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _mandirmChannel.id,
          _mandirmChannel.name,
          channelDescription: _mandirmChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }
}
