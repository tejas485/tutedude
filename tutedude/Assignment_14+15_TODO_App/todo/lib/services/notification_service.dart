import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../utils/app_error_messages.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../firebase_options.dart';

/// Handles device-scheduled task reminders and Firebase Cloud Messaging.
/// Local reminders do not require an internet connection once scheduled.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Notification payloads are displayed by the operating system automatically.
  if (kDebugMode) {
    debugPrint('Background FCM message received: ${message.messageId}');
  }
}

final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _initialized = false;
  StreamSubscription<String>? _tokenRefreshSubscription;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'task_reminders',
    'Task reminders',
    description: 'Scheduled reminders for your TODO tasks.',
    importance: Importance.max,
    playSound: true,
  );

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    tz_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTimezone));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _local.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen(_showForegroundRemoteMessage);
    _initialized = true;
  }

  void _onNotificationTapped(NotificationResponse response) {
    // The task ID is available in response.payload for navigation integration.
    if (kDebugMode) debugPrint('Notification tapped: ${response.payload}');
  }

  Future<void> requestPermissionsAndRegisterToken() async {
    if (kIsWeb) return;

    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        appScaffoldMessengerKey.currentState?.showSnackBar(
          const SnackBar(
            content: Text(
              'Notifications are disabled. Enable them in your phone settings to receive reminders.',
            ),
          ),
        );
        return;
      }

      final android = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();

      await _saveDeviceToken(await _fcm.getToken());
      _tokenRefreshSubscription ??= _fcm.onTokenRefresh.listen((token) async {
        try {
          await _saveDeviceToken(token);
        } catch (error) {
          debugPrint('Could not refresh FCM token: $error');
          appScaffoldMessengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text(
                AppErrorMessages.from(
                  error,
                  fallback:
                      'Notification registration could not be refreshed. Your tasks are still available.',
                ),
              ),
            ),
          );
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Notification permission/token setup failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      appScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.from(
              error,
              fallback:
                  'Notifications could not be set up. Check app notification permissions in Settings.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> removeDeviceTokenForUser(String uid) async {
    if (kIsWeb) return;
    try {
      final token = await _fcm.getToken();
      if (token == null) return;
      await _db.collection('users').doc(uid).set({
        'deviceTokens': FieldValue.arrayRemove([token]),
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint('Could not remove device token: $error');
      appScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.from(
              error,
              fallback:
                  'This device could not be removed from notification delivery.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _saveDeviceToken(String? token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || token == null || token.isEmpty) return;

    await _db.collection('users').doc(uid).set({
      'deviceTokens': FieldValue.arrayUnion([token]),
    }, SetOptions(merge: true));
  }

  Future<void> _showForegroundRemoteMessage(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    await _local.show(
      _stableId(message.messageId ?? jsonEncode(message.data)),
      title ?? 'Workspace update',
      body ?? 'You have a new notification.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders',
          'Task reminders',
          channelDescription: 'Scheduled reminders for your TODO tasks.',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['taskId']?.toString(),
    );
  }

  /// Schedules one local notification for a task. A past reminder is rejected.
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String taskTitle,
    required DateTime reminderTime,
  }) async {
    await initialize();
    if (kIsWeb) return;
    if (!reminderTime.isAfter(DateTime.now())) {
      throw ArgumentError('Reminder time must be in the future.');
    }

    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    var canUseExact = await android?.canScheduleExactNotifications() ?? false;
    if (!canUseExact) {
      // Request exact-alarm access only when the user actually schedules a
      // reminder, not during every sign-in. Fall back if the user declines.
      await android?.requestExactAlarmsPermission();
      canUseExact = await android?.canScheduleExactNotifications() ?? false;
    }

    await _local.zonedSchedule(
      _stableId(taskId),
      'Task reminder',
      taskTitle,
      tz.TZDateTime.from(reminderTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders',
          'Task reminders',
          channelDescription: 'Scheduled reminders for your TODO tasks.',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: canUseExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: taskId,
    );
  }

  Future<void> cancelTaskReminder(String taskId) async {
    if (kIsWeb) return;
    await initialize();
    await _local.cancel(_stableId(taskId));
  }

  int _stableId(String value) {
    // Stable 31-bit FNV-1a hash; unlike String.hashCode this is repeatable
    // across app launches, so an edit replaces the existing reminder.
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
