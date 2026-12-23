import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models.dart';
import 'event_store.dart';

part 'database.g.dart';

/// 열 이름은 docs/HANDOFF.md 5번을 따른다.
/// 아직 쓰지 않는 열(calendar_id, timezone, series_id 등)은 그 기능을 만들 때 더한다.
@DataClassName('EventRow')
class Events extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get title => text()();
  BoolColumn get allDay => boolean()();

  /// 시각이 있는 일정. 시간대와 무관한 유닉스 시각으로 저장된다.
  DateTimeColumn get startAt => dateTime().nullable()();
  DateTimeColumn get endAt => dateTime().nullable()();

  /// 종일 일정. 시간대가 바뀌어도 날짜가 밀리지 않게 yyyy-MM-dd 글자로 둔다.
  TextColumn get startDate => text().nullable()();
  TextColumn get endDate => text().nullable()();

  DateTimeColumn get updatedAt => dateTime()();

  /// 바로 지우면 다른 휴대폰이 삭제를 알 수 없어 표시만 한다.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class EventShares extends Table {
  TextColumn get eventId => text()();
  TextColumn get memberId => text()();

  @override
  Set<Column<Object>> get primaryKey => {eventId, memberId};
}

@DriftDatabase(tables: [Events, EventShares])
class AppDatabase extends _$AppDatabase implements EventStore {
  /// [initialEvents]는 저장 파일을 처음 만들 때 한 번만 넣는다.
  AppDatabase({QueryExecutor? executor, this.initialEvents = const []})
    : super(executor ?? driftDatabase(name: 'famo'));

  final List<CalendarEvent> initialEvents;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (final e in initialEvents) {
        await _write(e);
      }
    },
  );

  @override
  Stream<List<CalendarEvent>> watchEvents() {
    final query = select(events).join([
      leftOuterJoin(eventShares, eventShares.eventId.equalsExp(events.id)),
    ])..where(events.deletedAt.isNull());

    return query.watch().map((rows) {
      final found = <String, EventRow>{};
      final shares = <String, Set<String>>{};
      for (final row in rows) {
        final event = row.readTable(events);
        found[event.id] = event;
        final share = row.readTableOrNull(eventShares);
        final members = shares.putIfAbsent(event.id, () => {});
        if (share != null) members.add(share.memberId);
      }
      return [for (final e in found.values) _toEvent(e, shares[e.id]!)];
    });
  }

  @override
  Future<void> saveEvent(CalendarEvent event) =>
      transaction(() => _write(event));

  @override
  Future<void> deleteEvent(String id) {
    final now = DateTime.now();
    return (update(events)..where((e) => e.id.equals(id))).write(
      EventsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  Future<void> _write(CalendarEvent e) async {
    await into(events).insertOnConflictUpdate(
      EventsCompanion.insert(
        id: e.id,
        ownerId: e.ownerId,
        title: e.title,
        allDay: e.allDay,
        // 종일로 바꾸면 시각을, 시각으로 바꾸면 날짜를 비운다.
        startAt: Value(e.allDay ? null : e.start),
        endAt: Value(e.allDay ? null : e.end),
        startDate: Value(e.allDay ? _dateText(e.start) : null),
        endDate: Value(e.allDay ? _dateText(e.end) : null),
        updatedAt: DateTime.now(),
      ),
    );
    await (delete(eventShares)..where((s) => s.eventId.equals(e.id))).go();
    for (final memberId in e.sharedWith) {
      await into(
        eventShares,
      ).insert(EventSharesCompanion.insert(eventId: e.id, memberId: memberId));
    }
  }
}

CalendarEvent _toEvent(EventRow row, Set<String> sharedWith) => CalendarEvent(
  id: row.id,
  ownerId: row.ownerId,
  title: row.title,
  start: row.allDay ? DateTime.parse(row.startDate!) : row.startAt!,
  end: row.allDay ? DateTime.parse(row.endDate!) : row.endAt!,
  allDay: row.allDay,
  sharedWith: sharedWith,
);

String _dateText(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
