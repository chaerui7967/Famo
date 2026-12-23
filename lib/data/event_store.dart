import '../models.dart';
import 'event_sync.dart';
import 'phone_calendar.dart';

/// 일정을 읽고 쓰는 곳. 화면은 어디에 저장되는지 모른다.
abstract interface class EventStore {
  /// 지금 일정 전체를 바로 주고, 바뀔 때마다 다시 준다.
  Stream<List<CalendarEvent>> watchEvents();

  /// 앱에서 만든 일정을 저장한다. 같은 id가 있으면 덮어쓴다.
  Future<void> saveEvent(CalendarEvent event);

  /// 공유 대상을 바꾼다. 가져온 반복 일정이면 모든 회차에 적용한다.
  Future<void> setShares(String eventId, Set<String> memberIds);

  Future<void> deleteEvent(String id);

  /// 이 휴대폰에서 울릴 알림을 바꾼다. 서버에는 보내지 않는다.
  Future<void> setReminder(String eventId, int? minutes);

  /// 공유받은 [memberIds] 중 아직 답하지 않은 가족에게 확인을 요청한다.
  /// 이미 요청했으면 다시 알린다. 반복 일정이어도 이 회차만이다.
  Future<void> requestConfirmation(String eventId, Set<String> memberIds);

  /// 공유받은 일정에 내([myId])가 확인했다고, [declined]면 못 간다고 답한다.
  Future<void> answerEvent(
    String eventId,
    String myId, {
    bool declined = false,
  });

  /// 마지막으로 저장한 가족. 없으면 null.
  Future<Family?> loadFamily();

  /// 가족을 저장하고, 혼자 쓸 때 만든 일정을 내 구성원 것으로 바꾼다.
  Future<void> saveFamily(Family family);

  /// 혼자 쓰는 상태로 돌아간다. 내 일정은 남기고 가족에게 받은 일정은 지운다.
  Future<void> leaveFamily();

  /// 연결한 휴대폰 달력의 id(휴대폰이 준 값).
  Future<Set<String>> connectedCalendarIds();

  /// 연결한 달력을 [names](id → 이름)로 바꾼다. 빠진 달력의 일정은 지운다.
  Future<void> setConnectedCalendars(String ownerId, Map<String, String> names);

  /// [calendarIds] 달력의 [from]~[to] 일정을 [events]와 같게 맞춘다.
  /// 이미 있던 일정의 공유 대상은 유지한다.
  Future<void> importEvents({
    required Set<String> calendarIds,
    required List<PhoneEvent> events,
    required DateTime from,
    required DateTime to,
  });

  /// 서버에 보내야 할 일정. 한 번도 공유하지 않은 일정은 들어가지 않는다.
  Future<List<EventChange>> pendingChanges(String myId);

  /// 보낸 결과를 적고, 휴대폰의 가족 일정을 서버 목록과 같게 맞춘다.
  /// 그사이 또 바뀐 일정은 덮어쓰지 않는다.
  Future<void> applySync(
    String myId,
    List<EventChange> sent,
    SyncResult result,
  );
}
