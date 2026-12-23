import '../models.dart';

/// 일정을 읽고 쓰는 곳. 화면은 어디에 저장되는지 모른다.
abstract interface class EventStore {
  /// 지금 일정 전체를 바로 주고, 바뀔 때마다 다시 준다.
  Stream<List<CalendarEvent>> watchEvents();

  /// 같은 id가 있으면 덮어쓴다.
  Future<void> saveEvent(CalendarEvent event);

  Future<void> deleteEvent(String id);
}
