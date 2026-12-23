import 'dart:async';

import 'package:famo/data/event_store.dart';
import 'package:famo/models.dart';
import 'package:famo/sample_data.dart';

/// 화면 테스트용 저장소.
class MemoryEventStore implements EventStore {
  MemoryEventStore(List<CalendarEvent> events)
    : _events = {for (final e in events) e.id: e};
  MemoryEventStore.sample() : this(sampleEvents);

  final Map<String, CalendarEvent> _events;
  final _changes = StreamController<void>.broadcast();

  /// 켜면 쓰기가 모두 실패한다.
  bool failWrites = false;

  @override
  Stream<List<CalendarEvent>> watchEvents() async* {
    yield [..._events.values];
    yield* _changes.stream.map((_) => [..._events.values]);
  }

  @override
  Future<void> saveEvent(CalendarEvent event) async {
    if (failWrites) throw StateError('쓰기 실패');
    _events[event.id] = event;
    _changes.add(null);
  }

  @override
  Future<void> deleteEvent(String id) async {
    if (failWrites) throw StateError('쓰기 실패');
    _events.remove(id);
    _changes.add(null);
  }
}
