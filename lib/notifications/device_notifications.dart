import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notifications.dart';
import 'reminders.dart';

/// 실제 휴대폰 알림. 시각 알림은 두 휴대폰 모두, 가족 소식은 갤럭시만 받는다.
class DeviceNotifications implements Notifications {
  DeviceNotifications._();

  static const _reminders = AndroidNotificationChannel(
    'reminder',
    '일정 알림',
    description: '일정 시각에 맞춰 울려요.',
    importance: Importance.high,
  );

  /// id는 AndroidManifest.xml, supabase/functions/send-notifications와 같아야 한다.
  static const _family = AndroidNotificationChannel(
    'family',
    '가족 소식',
    description: '가족이 일정을 공유하거나 답하면 알려요.',
    importance: Importance.high,
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  // 화면이 듣기 전에 온 것도 남도록 broadcast로 만들지 않는다.
  final _opened = StreamController<String>();
  final _received = StreamController<void>();
  FirebaseMessaging? _messaging;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static Future<DeviceNotifications> open() async {
    final self = DeviceNotifications._();
    await self._startLocal();
    // 아이폰은 무료 Apple 계정이라 서버가 보내는 알림을 쓸 수 없다.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await self._startPush();
    }
    return self;
  }

  Future<void> _startLocal() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_calendar'),
        // 권한은 알림을 처음 쓸 때 묻는다.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => _open(r.payload),
    );
    await _android?.createNotificationChannel(_reminders);
    await _android?.createNotificationChannel(_family);
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _open(launch!.notificationResponse?.payload);
    }
  }

  /// google-services.json 없이 빌드했으면 가족 소식만 빼고 쓴다.
  Future<void> _startPush() async {
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      FirebaseMessaging.onMessage.listen((_) => _received.add(null));
      FirebaseMessaging.onMessageOpenedApp.listen(_openMessage);
      _messaging = messaging;
      final launch = await messaging.getInitialMessage();
      if (launch != null) _openMessage(launch);
    } catch (error) {
      debugPrint('Firebase를 쓰지 않음: $error');
    }
  }

  void _openMessage(RemoteMessage message) =>
      _open(message.data['event_id'] as String?);

  void _open(String? eventId) {
    if (eventId != null) _opened.add(eventId);
  }

  @override
  Stream<String> get opened => _opened.stream;

  @override
  Stream<void> get received => _received.stream;

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ??
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true) ??
      false;

  @override
  Future<void> schedule(List<Reminder> reminders) async {
    await _plugin.cancelAllPendingNotifications();
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.eventId.hashCode & 0x7fffffff,
        title: r.title,
        body: r.body,
        payload: r.eventId,
        // 정한 순간 하나만 울리므로 시간대 정보는 필요 없다.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _reminders.id,
            _reminders.name,
            channelDescription: _reminders.description,
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.event,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  @override
  Future<String?> pushToken() async {
    final messaging = _messaging;
    if (messaging == null) return null;
    // 부르기 전에 듣기 시작해야 답을 놓치지 않는다.
    final registered = messaging.onRegistered.first;
    await messaging.register();
    return registered.timeout(const Duration(seconds: 30));
  }
}
