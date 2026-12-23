import 'dart:async';

import 'package:famo/notifications/notifications.dart';
import 'package:famo/notifications/reminders.dart';

class FakeNotifications implements Notifications {
  FakeNotifications({this.allowed = true, this.token});

  bool allowed;
  String? token;
  int asked = 0;

  /// 지금 예약된 알림.
  List<Reminder> scheduled = [];
  final openedController = StreamController<String>();
  final receivedController = StreamController<void>();

  @override
  Stream<String> get opened => openedController.stream;
  @override
  Stream<void> get received => receivedController.stream;
  @override
  Future<bool> requestPermission() async {
    asked++;
    return allowed;
  }

  @override
  Future<void> schedule(List<Reminder> reminders) async =>
      scheduled = reminders;
  @override
  Future<String?> pushToken() async => token;
}
