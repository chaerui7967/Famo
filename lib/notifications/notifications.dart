import 'reminders.dart';

/// 휴대폰 알림. 일정 시각 알림은 휴대폰이 스스로 울리고, 가족 소식은 서버가 보낸다.
abstract interface class Notifications {
  /// 사용자가 누른 알림의 일정 id. 알림을 눌러 앱을 켰다면 처음 들을 때 온다.
  Stream<String> get opened;

  /// 앱을 보는 동안 가족 소식이 왔을 때.
  Stream<void> get received;

  /// 알림을 띄워도 되는지 묻는다. 이미 답했으면 묻지 않고 그 답을 준다.
  Future<bool> requestPermission();

  /// 예약해 둔 시각 알림을 모두 [reminders]로 바꾼다.
  Future<void> schedule(List<Reminder> reminders);

  /// 서버가 이 휴대폰에 소식을 보낼 때 쓰는 주소. 보낼 수 없는 휴대폰이면 null.
  Future<String?> pushToken();
}
