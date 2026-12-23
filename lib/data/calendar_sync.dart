import 'event_store.dart';
import 'phone_calendar.dart';

class PhoneCalendarChoice {
  const PhoneCalendarChoice({
    required this.info,
    required this.eventCount,
    required this.connected,
  });

  final PhoneCalendarInfo info;
  final int eventCount;

  /// 이미 가져오고 있는 달력인지.
  final bool connected;
}

/// 휴대폰 달력을 읽어 저장소에 넣는다. 휴대폰 달력은 고치지 않는다.
class CalendarSync {
  CalendarSync({required this.phone, required this.store, required this.myId});

  final PhoneCalendar phone;
  final EventStore store;
  final String myId;

  /// 과거 3개월부터 앞으로 12개월까지(HANDOFF 6번).
  static (DateTime, DateTime) range(DateTime now) => (
    DateTime(now.year, now.month - 3, now.day),
    DateTime(now.year, now.month + 12, now.day),
  );

  /// 고를 수 있는 달력들. 권한이 있을 때만 부른다.
  Future<List<PhoneCalendarChoice>> choices() async {
    final (from, to) = range(DateTime.now());
    final calendars = await phone.calendars();
    final connected = await store.connectedCalendarIds();
    final counts = <String, int>{};
    for (final e in await phone.events(from, to)) {
      counts.update(e.calendarId, (n) => n + 1, ifAbsent: () => 1);
    }
    return [
      for (final c in calendars)
        PhoneCalendarChoice(
          info: c,
          eventCount: counts[c.id] ?? 0,
          connected: connected.contains(c.id),
        ),
    ];
  }

  /// [selected]만 연결하고 일정을 가져온다. 빠진 달력의 일정은 famo에서 지운다.
  Future<void> connect(List<PhoneCalendarInfo> selected) async {
    final (from, to) = range(DateTime.now());
    // 읽기에 실패하면 아무것도 바꾸지 않도록 먼저 읽는다.
    final events = await phone.events(from, to);
    await store.setConnectedCalendars(myId, {
      for (final c in selected) c.id: c.name,
    });
    await _import({for (final c in selected) c.id}, events, from, to);
  }

  /// 연결해 둔 달력을 다시 읽는다. 권한을 묻지는 않는다.
  Future<void> refresh() async {
    final connected = await store.connectedCalendarIds();
    if (connected.isEmpty) return;
    if (await phone.permission() != PhonePermission.granted) return;
    // 휴대폰에서 잠시 안 보이는 달력의 일정은 지우지 않고 그대로 둔다.
    final present = {for (final c in await phone.calendars()) c.id};
    final (from, to) = range(DateTime.now());
    await _import(
      connected.intersection(present),
      await phone.events(from, to),
      from,
      to,
    );
  }

  Future<void> _import(
    Set<String> calendarIds,
    List<PhoneEvent> events,
    DateTime from,
    DateTime to,
  ) => store.importEvents(
    ownerId: myId,
    calendarIds: calendarIds,
    events: events.where((e) => calendarIds.contains(e.calendarId)).toList(),
    from: from,
    to: to,
  );
}
