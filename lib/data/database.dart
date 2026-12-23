import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';
import 'event_store.dart';
import 'phone_calendar.dart';

part 'database.g.dart';

/// 열 이름은 docs/HANDOFF.md 5번을 따른다.
/// 아직 쓰지 않는 열(timezone, series_id 등)은 그 기능을 만들 때 더한다.
@DataClassName('EventRow')
class Events extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get title => text()();
  BoolColumn get allDay => boolean()();
  TextColumn get place => text().withDefault(const Constant(''))();
  TextColumn get memo => text().withDefault(const Constant(''))();

  /// 시각이 있는 일정. 시간대와 무관한 유닉스 시각으로 저장된다.
  DateTimeColumn get startAt => dateTime().nullable()();
  DateTimeColumn get endAt => dateTime().nullable()();

  /// 종일 일정. 시간대가 바뀌어도 날짜가 밀리지 않게 yyyy-MM-dd 글자로 둔다.
  TextColumn get startDate => text().nullable()();
  TextColumn get endDate => text().nullable()();

  /// 휴대폰 달력에서 가져온 일정에만 있다. 이 세 값으로 중복을 막는다.
  TextColumn get calendarId => text().nullable()();
  TextColumn get deviceEventId => text().nullable()();

  /// 반복 일정의 회차 시작. 반복이 아니면 비운다.
  DateTimeColumn get occurrenceStart => dateTime().nullable()();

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

/// 연결한 휴대폰 달력.
class Calendars extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get name => text()();
  TextColumn get deviceCalendarId => text().unique()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// 서버에서 받은 가족. 인터넷이 없어도 이름과 색을 보여주려고 저장한다.
@DataClassName('FamilyRow')
class Families extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get myMemberId => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MemberRow')
class Members extends Table {
  TextColumn get id => text()();

  /// 화면에 보일 순서.
  IntColumn get position => integer()();
  TextColumn get alias => text()();
  TextColumn get name => text()();
  IntColumn get colorIndex => integer()();
  BoolColumn get isOwner => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Events, EventShares, Calendars, Families, Members])
class AppDatabase extends _$AppDatabase implements EventStore {
  AppDatabase({QueryExecutor? executor})
    : super(executor ?? driftDatabase(name: 'famo'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(calendars);
        await m.addColumn(events, events.place);
        await m.addColumn(events, events.memo);
        await m.addColumn(events, events.calendarId);
        await m.addColumn(events, events.deviceEventId);
        await m.addColumn(events, events.occurrenceStart);
      }
      if (from < 3) {
        await m.createTable(families);
        await m.createTable(members);
        // 개발 중에 넣어 둔 예시 일정을 지운다.
        await eventShares.deleteWhere((s) => s.eventId.like('sample-%'));
        await events.deleteWhere((e) => e.id.like('sample-%'));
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

  @override
  Future<Family?> loadFamily() async {
    final family = await select(families).getSingleOrNull();
    if (family == null) return null;
    final rows = await (select(
      members,
    )..orderBy([(m) => OrderingTerm(expression: m.position)])).get();
    return Family(
      id: family.id,
      name: family.name,
      myId: family.myMemberId,
      members: [
        for (final m in rows)
          Member(
            id: m.id,
            alias: m.alias,
            name: m.name,
            colorIndex: m.colorIndex,
            isOwner: m.isOwner,
          ),
      ],
    );
  }

  @override
  Future<void> saveFamily(Family family) => transaction(() async {
    await families.deleteAll();
    await members.deleteAll();
    await into(families).insert(
      FamiliesCompanion.insert(
        id: family.id,
        name: family.name,
        myMemberId: family.myId,
      ),
    );
    for (final (position, m) in family.members.indexed) {
      await into(members).insert(
        MembersCompanion.insert(
          id: m.id,
          position: position,
          alias: m.alias,
          name: m.name,
          colorIndex: m.colorIndex,
          isOwner: m.isOwner,
        ),
      );
    }
    await (update(events)..where((e) => e.ownerId.equals(Family.soloId))).write(
      EventsCompanion(ownerId: Value(family.myId)),
    );
    await (update(calendars)..where((c) => c.ownerId.equals(Family.soloId)))
        .write(CalendarsCompanion(ownerId: Value(family.myId)));
  });

  @override
  Future<void> setShares(String eventId, Set<String> memberIds) =>
      transaction(() async {
        final event = await (select(
          events,
        )..where((e) => e.id.equals(eventId))).getSingleOrNull();
        if (event == null) return;
        final ids = event.deviceEventId == null
            ? [eventId]
            : await (select(events)..where(
                    (e) =>
                        e.calendarId.equalsNullable(event.calendarId) &
                        e.deviceEventId.equalsNullable(event.deviceEventId),
                  ))
                  .map((e) => e.id)
                  .get();
        for (final id in ids) {
          await _replaceShares(id, memberIds);
          await (update(events)..where((e) => e.id.equals(id))).write(
            EventsCompanion(updatedAt: Value(DateTime.now())),
          );
        }
      });

  @override
  Future<Set<String>> connectedCalendarIds() async => {
    for (final c in await select(calendars).get()) c.deviceCalendarId,
  };

  @override
  Future<void> setConnectedCalendars(
    String ownerId,
    Map<String, String> names,
  ) => transaction(() async {
    final existing = await select(calendars).get();
    for (final c in existing) {
      final name = names[c.deviceCalendarId];
      if (name == null) {
        final rows = await (select(
          events,
        )..where((e) => e.calendarId.equals(c.id))).get();
        await _purge(rows.map((e) => e.id));
        await calendars.deleteWhere((t) => t.id.equals(c.id));
      } else if (name != c.name) {
        await (update(calendars)..where((t) => t.id.equals(c.id))).write(
          CalendarsCompanion(name: Value(name)),
        );
      }
    }
    final known = {for (final c in existing) c.deviceCalendarId};
    for (final MapEntry(key: id, value: name) in names.entries) {
      if (known.contains(id)) continue;
      await into(calendars).insert(
        CalendarsCompanion.insert(
          id: const Uuid().v4(),
          ownerId: ownerId,
          name: name,
          deviceCalendarId: id,
        ),
      );
    }
  });

  @override
  Future<void> importEvents({
    required String ownerId,
    required Set<String> calendarIds,
    required List<PhoneEvent> events,
    required DateTime from,
    required DateTime to,
  }) => transaction(() async {
    final connected = await (select(
      calendars,
    )..where((c) => c.deviceCalendarId.isIn(calendarIds))).get();
    for (final calendar in connected) {
      final rows = await (select(
        this.events,
      )..where((e) => e.calendarId.equals(calendar.id))).get();
      final old = {
        for (final r in rows) (r.deviceEventId!, r.occurrenceStart): r,
      };
      // 새 회차는 같은 반복 일정의 공유 대상을 이어받는다.
      final sharesBySeries = <String, Set<String>>{};
      for (final r in rows.where((r) => r.occurrenceStart != null)) {
        sharesBySeries[r.deviceEventId!] ??= await _sharesOf(r.id);
      }

      final seen = <String>{};
      for (final e in events) {
        if (e.calendarId != calendar.deviceCalendarId) continue;
        // 저장소는 초 단위라 밀리초를 버려야 다음에 같은 일정으로 알아본다.
        final occurrence = e.recurring ? _seconds(e.start) : null;
        final row = old[(e.eventId, occurrence)];
        final event = CalendarEvent(
          id: row?.id ?? const Uuid().v4(),
          ownerId: ownerId,
          title: e.title,
          start: e.allDay ? e.start : _seconds(e.start),
          end: e.allDay ? e.end : _seconds(e.end),
          allDay: e.allDay,
          place: e.place,
          memo: e.memo,
        );
        if (!seen.add(event.id)) continue;
        if (row != null && _sameContent(_toEvent(row, const {}), event)) {
          continue;
        }
        await into(this.events).insertOnConflictUpdate(
          _companion(event).copyWith(
            calendarId: Value(calendar.id),
            deviceEventId: Value(e.eventId),
            occurrenceStart: Value(occurrence),
          ),
        );
        if (row == null && occurrence != null) {
          final shares = sharesBySeries[e.eventId];
          if (shares != null) await _replaceShares(event.id, shares);
        }
      }

      // 읽은 기간 안에 있었는데 이번에 없는 것은 휴대폰에서 지워진 일정이다.
      // TODO: 서버를 붙이면 공유했던 일정은 삭제 표시를 남겨 상대에게 알린다.
      await _purge([
        for (final r in rows)
          if (!seen.contains(r.id) && _toEvent(r, const {}).overlaps(from, to))
            r.id,
      ]);
    }
  });

  Future<Set<String>> _sharesOf(String eventId) async => {
    for (final s in await (select(
      eventShares,
    )..where((s) => s.eventId.equals(eventId))).get())
      s.memberId,
  };

  Future<void> _purge(Iterable<String> ids) async {
    for (final id in ids) {
      await eventShares.deleteWhere((s) => s.eventId.equals(id));
      await events.deleteWhere((e) => e.id.equals(id));
    }
  }

  Future<void> _write(CalendarEvent e) async {
    await into(events).insertOnConflictUpdate(_companion(e));
    await _replaceShares(e.id, e.sharedWith);
  }

  EventsCompanion _companion(CalendarEvent e) => EventsCompanion.insert(
    id: e.id,
    ownerId: e.ownerId,
    title: e.title,
    allDay: e.allDay,
    place: Value(e.place),
    memo: Value(e.memo),
    // 종일로 바꾸면 시각을, 시각으로 바꾸면 날짜를 비운다.
    startAt: Value(e.allDay ? null : e.start),
    endAt: Value(e.allDay ? null : e.end),
    startDate: Value(e.allDay ? _dateText(e.start) : null),
    endDate: Value(e.allDay ? _dateText(e.end) : null),
    updatedAt: DateTime.now(),
  );

  Future<void> _replaceShares(String eventId, Set<String> memberIds) async {
    await eventShares.deleteWhere((s) => s.eventId.equals(eventId));
    for (final memberId in memberIds) {
      await into(eventShares).insert(
        EventSharesCompanion.insert(eventId: eventId, memberId: memberId),
      );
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
  place: row.place,
  memo: row.memo,
  sharedWith: sharedWith,
  imported: row.deviceEventId != null,
  recurring: row.occurrenceStart != null,
);

bool _sameContent(CalendarEvent a, CalendarEvent b) =>
    a.title == b.title &&
    a.start == b.start &&
    a.end == b.end &&
    a.allDay == b.allDay &&
    a.place == b.place &&
    a.memo == b.memo;

DateTime _seconds(DateTime d) => DateTime.fromMillisecondsSinceEpoch(
  d.millisecondsSinceEpoch ~/ 1000 * 1000,
);

String _dateText(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
