import 'dart:async';

import 'package:famo/data/event_store.dart';
import 'package:famo/data/event_sync.dart';
import 'package:famo/data/phone_calendar.dart';
import 'package:famo/models.dart';
import 'package:famo/sample_data.dart';

/// 화면 테스트용 저장소. 가져오기의 자세한 규칙은 database_test에서 본다.
class MemoryEventStore implements EventStore {
  MemoryEventStore(List<CalendarEvent> events)
    : _events = {for (final e in events) e.id: e};
  MemoryEventStore.sample() : this(sampleEvents);

  final Map<String, CalendarEvent> _events;
  final _changes = StreamController<void>.broadcast();
  Set<String> connected = {};

  /// 켜면 쓰기가 모두 실패한다.
  bool failWrites = false;

  void _change(void Function() action) {
    if (failWrites) throw StateError('쓰기 실패');
    action();
    _changes.add(null);
  }

  @override
  Stream<List<CalendarEvent>> watchEvents() async* {
    yield [..._events.values];
    yield* _changes.stream.map((_) => [..._events.values]);
  }

  @override
  Future<void> saveEvent(CalendarEvent event) async =>
      _change(() => _events[event.id] = event);

  @override
  Future<void> setShares(String eventId, Set<String> memberIds) async =>
      _change(
        () => _events[eventId] = _events[eventId]!.copyWith(
          sharedWith: memberIds,
        ),
      );

  @override
  Future<void> deleteEvent(String id) async =>
      _change(() => _events.remove(id));

  @override
  Future<void> setReminder(String eventId, int? minutes) async => _change(
    () =>
        _events[eventId] = _events[eventId]!.copyWith(reminder: () => minutes),
  );

  @override
  Future<void> requestConfirmation(
    String eventId,
    Set<String> memberIds,
  ) async => _change(() {
    final e = _events[eventId]!;
    _events[eventId] = e.copyWith(
      confirmRequested: {...e.confirmRequested, ...memberIds},
    );
  });

  @override
  Future<void> answerEvent(
    String eventId,
    String myId, {
    bool declined = false,
  }) async => _change(() {
    final e = _events[eventId]!;
    final others = e.confirmed.difference({myId});
    _events[eventId] = e.copyWith(
      confirmed: declined ? others : {...others, myId},
      declined: declined ? {myId} : {},
    );
  });

  Family? family;

  @override
  Future<Family?> loadFamily() async => family;

  @override
  Future<void> saveFamily(Family value) async => _change(() {
    family = value;
    for (final e in [..._events.values]) {
      if (e.ownerId != Family.soloId) continue;
      _events[e.id] = CalendarEvent(
        id: e.id,
        ownerId: value.myId,
        title: e.title,
        start: e.start,
        end: e.end,
      );
    }
  });

  @override
  Future<void> leaveFamily() async => _change(() {
    final myId = family?.myId;
    family = null;
    _events.removeWhere((_, e) => e.ownerId != myId);
    for (final e in [..._events.values]) {
      _events[e.id] = CalendarEvent(
        id: e.id,
        ownerId: Family.soloId,
        title: e.title,
        start: e.start,
        end: e.end,
      );
    }
  });

  /// 보낼 일정을 가려내는 규칙은 database_test에서 본다. 여기서는 받은 것만 넣는다.
  @override
  Future<List<EventChange>> pendingChanges(String myId) async => const [];

  @override
  Future<void> applySync(
    String myId,
    List<EventChange> sent,
    SyncResult result,
  ) async => _change(() {
    for (final e in result.events) {
      _events[e.event.id] = e.event;
    }
  });

  @override
  Future<Set<String>> connectedCalendarIds() async => connected;

  @override
  Future<void> setConnectedCalendars(
    String ownerId,
    Map<String, String> names,
  ) async => _change(() => connected = names.keys.toSet());

  @override
  Future<void> importEvents({
    required Set<String> calendarIds,
    required List<PhoneEvent> events,
    required DateTime from,
    required DateTime to,
  }) async => _change(() {
    _events.removeWhere((_, e) => e.imported);
    for (final e in events) {
      final id = '${e.calendarId}/${e.eventId}/${e.start}';
      _events[id] = CalendarEvent(
        id: id,
        ownerId: family?.myId ?? Family.soloId,
        title: e.title,
        start: e.start,
        end: e.end,
        allDay: e.allDay,
        place: e.place,
        memo: e.memo,
        imported: true,
        recurring: e.recurring,
      );
    }
  });
}
