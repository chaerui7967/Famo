import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import '../dates.dart';
import '../models.dart';
import 'event_store.dart';
import 'event_sync.dart';
import 'phone_calendar.dart';

part 'database.g.dart';

/// 열 이름은 docs/HANDOFF.md 5번을 따른다.
/// 아직 쓰지 않는 열(timezone 등)은 그 기능을 만들 때 더한다.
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

  /// 가져온 일정인지. 이 휴대폰에서 가져온 것은 [deviceEventId]도 있다.
  BoolColumn get imported => boolean().withDefault(const Constant(false))();

  /// 서버에서 받은 반복 일정의 묶음.
  TextColumn get seriesId => text().nullable()();

  /// 서버에 올라가 있는지. 공유한 적이 없으면 false다.
  BoolColumn get onServer => boolean().withDefault(const Constant(false))();

  /// 아직 서버에 보내지 않은 변경.
  BoolColumn get contentDirty => boolean().withDefault(const Constant(false))();
  BoolColumn get sharesDirty => boolean().withDefault(const Constant(false))();

  /// 휴대폰에서 바꿀 때마다 1씩 는다. 보내는 사이에 또 바뀐 것을 알아본다.
  IntColumn get revision => integer().withDefault(const Constant(0))();

  /// 시작 몇 분 전에 알릴지. 이 휴대폰에서만 쓴다.
  IntColumn get reminder => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class EventShares extends Table {
  TextColumn get eventId => text()();
  TextColumn get memberId => text()();
  BoolColumn get confirmRequested =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get confirmed => boolean().withDefault(const Constant(false))();
  BoolColumn get declined => boolean().withDefault(const Constant(false))();

  /// 요청이나 답을 아직 서버에 보내지 않았는지.
  BoolColumn get confirmDirty => boolean().withDefault(const Constant(false))();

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
  int get schemaVersion => 7;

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
      if (from < 4) {
        await m.addColumn(events, events.imported);
        await m.addColumn(events, events.seriesId);
        await m.addColumn(events, events.onServer);
        await m.addColumn(events, events.contentDirty);
        await m.addColumn(events, events.sharesDirty);
        await m.addColumn(events, events.revision);
      }
      if (from < 5) {
        await m.addColumn(eventShares, eventShares.confirmRequested);
        await m.addColumn(eventShares, eventShares.confirmed);
        await m.addColumn(eventShares, eventShares.confirmDirty);
      }
      if (from < 6) await m.addColumn(eventShares, eventShares.declined);
      if (from < 7) await m.addColumn(events, events.reminder);
    },
  );

  @override
  Stream<List<CalendarEvent>> watchEvents() {
    final query = select(events).join([
      leftOuterJoin(eventShares, eventShares.eventId.equalsExp(events.id)),
    ])..where(events.deletedAt.isNull());

    return query.watch().map((rows) {
      final found = <String, EventRow>{};
      final shares = <String, List<EventShare>>{};
      for (final row in rows) {
        final event = row.readTable(events);
        found[event.id] = event;
        final share = row.readTableOrNull(eventShares);
        final members = shares.putIfAbsent(event.id, () => []);
        if (share != null) members.add(share);
      }
      return [for (final e in found.values) _toEvent(e, shares[e.id]!)];
    });
  }

  @override
  Future<void> saveEvent(CalendarEvent event) => transaction(() async {
    final before = await _sharesOf(event.id);
    await into(events).insertOnConflictUpdate(
      _companion(event).copyWith(reminder: Value(event.reminder)),
    );
    await _replaceShares(event.id, event.sharedWith);
    await _requestFrom(event.id, event.confirmRequested);
    await _markChanged(
      event.id,
      shares: !setEquals(before, event.sharedWith),
      content: true,
    );
  });

  @override
  Future<void> requestConfirmation(String eventId, Set<String> memberIds) =>
      transaction(() async {
        await (update(eventShares)..where(
              (s) =>
                  s.eventId.equals(eventId) &
                  s.memberId.isIn(memberIds) &
                  s.confirmed.equals(false) &
                  s.declined.equals(false),
            ))
            .write(
              const EventSharesCompanion(
                confirmRequested: Value(true),
                confirmDirty: Value(true),
              ),
            );
        await _markChanged(eventId);
      });

  @override
  Future<void> setReminder(String eventId, int? minutes) =>
      (update(events)..where((e) => e.id.equals(eventId))).write(
        EventsCompanion(reminder: Value(minutes)),
      );

  /// 새 일정과 함께 요청한다. 이미 요청한 사람은 건너뛴다.
  Future<void> _requestFrom(String eventId, Set<String> memberIds) =>
      (update(eventShares)..where(
            (s) =>
                s.eventId.equals(eventId) &
                s.memberId.isIn(memberIds) &
                s.confirmRequested.equals(false),
          ))
          .write(
            const EventSharesCompanion(
              confirmRequested: Value(true),
              confirmDirty: Value(true),
            ),
          );

  @override
  Future<void> answerEvent(
    String eventId,
    String myId, {
    bool declined = false,
  }) => transaction(() async {
    await (update(
      eventShares,
    )..where((s) => s.eventId.equals(eventId) & s.memberId.equals(myId))).write(
      EventSharesCompanion(
        confirmed: Value(!declined),
        declined: Value(declined),
        confirmDirty: const Value(true),
      ),
    );
    await _markChanged(eventId);
  });

  @override
  Future<void> deleteEvent(String id) => transaction(() async {
    final now = DateTime.now();
    await (update(events)..where((e) => e.id.equals(id))).write(
      EventsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    await _markChanged(id, content: true);
  });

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
  Future<void> leaveFamily() => transaction(() async {
    final family = await select(families).getSingleOrNull();
    if (family == null) return;
    await events.deleteWhere(
      (e) =>
          e.ownerId.isNotIn([family.myMemberId, Family.soloId]) |
          e.deletedAt.isNotNull() |
          // 내 다른 휴대폰의 달력에서 온 일정. 여기서는 고치거나 지울 수 없다.
          e.imported.equals(true) & e.deviceEventId.isNull(),
    );
    await eventShares.deleteAll();
    await update(events).write(
      const EventsCompanion(
        ownerId: Value(Family.soloId),
        onServer: Value(false),
        contentDirty: Value(false),
        sharesDirty: Value(false),
      ),
    );
    await update(calendars)
        .write(const CalendarsCompanion(ownerId: Value(Family.soloId)));
    await members.deleteAll();
    await families.deleteAll();
  });

  @override
  Future<void> setShares(String eventId, Set<String> memberIds) =>
      transaction(() async {
        final event = await (select(
          events,
        )..where((e) => e.id.equals(eventId))).getSingleOrNull();
        if (event == null) return;
        final sameSeries = select(events)
          ..where(
            (e) => event.deviceEventId != null
                ? e.calendarId.equalsNullable(event.calendarId) &
                      e.deviceEventId.equalsNullable(event.deviceEventId)
                : event.seriesId != null
                ? e.seriesId.equalsNullable(event.seriesId)
                : e.id.equals(eventId),
          );
        final ids = await sameSeries.map((e) => e.id).get();
        for (final id in ids) {
          await _replaceShares(id, memberIds);
          await (update(events)..where((e) => e.id.equals(id))).write(
            EventsCompanion(updatedAt: Value(DateTime.now())),
          );
          await _markChanged(id, shares: true);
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
        await _purge(rows);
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
    required Set<String> calendarIds,
    required List<PhoneEvent> events,
    required DateTime from,
    required DateTime to,
  }) => transaction(() async {
    final connected = await (select(
      calendars,
    )..where((c) => c.deviceCalendarId.isIn(calendarIds))).get();
    for (final calendar in connected) {
      // 휴대폰 달력을 읽는 사이에 가족에 들어가거나 나갔을 수 있어 저장된 주인을 쓴다.
      final ownerId = calendar.ownerId;
      final rows = await (select(
        this.events,
      )..where((e) => e.calendarId.equals(calendar.id))).get();
      final old = {
        for (final r in rows) (r.deviceEventId!, r.occurrenceStart): r,
      };
      // 휴대폰을 바꾸면 서버에서 받은 내 일정에는 휴대폰 달력 정보가 없다.
      // 내용이 같은 것을 찾아 이어 붙여야 두 개가 되지 않는다.
      final detached =
          await (select(this.events)..where(
                (e) =>
                    e.ownerId.equals(ownerId) &
                    e.imported.equals(true) &
                    e.deviceEventId.isNull() &
                    e.deletedAt.isNull(),
              ))
              .get();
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
        CalendarEvent withId(String id) => CalendarEvent(
          id: id,
          ownerId: ownerId,
          title: e.title,
          start: e.allDay ? e.start : _seconds(e.start),
          end: e.allDay ? e.end : _seconds(e.end),
          allDay: e.allDay,
          place: e.place,
          memo: e.memo,
        );
        final row = old[(e.eventId, occurrence)];
        if (row == null) {
          final found = detached.indexWhere(
            (d) =>
                d.occurrenceStart == occurrence &&
                _sameContent(_toEvent(d, const []), withId(d.id)),
          );
          if (found >= 0) {
            final id = detached.removeAt(found).id;
            seen.add(id);
            await (update(this.events)..where((t) => t.id.equals(id))).write(
              EventsCompanion(
                calendarId: Value(calendar.id),
                deviceEventId: Value(e.eventId),
              ),
            );
            if (occurrence != null) {
              sharesBySeries[e.eventId] ??= await _sharesOf(id);
            }
            continue;
          }
        }
        final event = withId(row?.id ?? const Uuid().v4());
        if (!seen.add(event.id)) continue;
        if (row != null && _sameContent(_toEvent(row, const []), event)) {
          continue;
        }
        await into(this.events).insertOnConflictUpdate(
          _companion(event).copyWith(
            calendarId: Value(calendar.id),
            deviceEventId: Value(e.eventId),
            occurrenceStart: Value(occurrence),
            imported: const Value(true),
          ),
        );
        await _markChanged(event.id, content: true);
        if (row == null && occurrence != null) {
          final shares = sharesBySeries[e.eventId];
          if (shares != null) await _replaceShares(event.id, shares);
        }
      }

      // 읽은 기간 안에 있었는데 이번에 없는 것은 휴대폰에서 지워진 일정이다.
      await _purge([
        for (final r in rows)
          if (!seen.contains(r.id) && _toEvent(r, const []).overlaps(from, to))
            r,
      ]);
    }
  });

  Future<Set<String>> _sharesOf(String eventId) async => {
    for (final s in await (select(
      eventShares,
    )..where((s) => s.eventId.equals(eventId))).get())
      s.memberId,
  };

  /// 휴대폰 달력에서 사라진 일정을 지운다.
  /// 서버에 올라간 것은 다음 동기화 때 서버에서도 지우게 표시만 남긴다.
  Future<void> _purge(Iterable<EventRow> rows) async {
    for (final r in rows) {
      if (!r.onServer) {
        await _remove(r.id);
        continue;
      }
      await _replaceShares(r.id, const {});
      await (update(events)..where((e) => e.id.equals(r.id))).write(
        EventsCompanion(
          deletedAt: Value(DateTime.now()),
          calendarId: const Value(null),
          deviceEventId: const Value(null),
        ),
      );
      await _markChanged(r.id, content: true);
    }
  }

  Future<void> _remove(String id) async {
    await eventShares.deleteWhere((s) => s.eventId.equals(id));
    await events.deleteWhere((e) => e.id.equals(id));
  }

  /// 휴대폰에서 바뀐 것을 서버에 보내야 한다고 적는다.
  Future<void> _markChanged(
    String id, {
    bool content = false,
    bool shares = false,
  }) => (update(events)..where((e) => e.id.equals(id))).write(
    EventsCompanion.custom(
      revision: events.revision + const Constant(1),
      contentDirty: content ? const Constant(true) : null,
      sharesDirty: shares ? const Constant(true) : null,
    ),
  );

  @override
  Future<List<EventChange>> pendingChanges(String myId) async {
    final shared = existsQuery(
      select(eventShares)..where((s) => s.eventId.equalsExp(events.id)),
    );
    final confirmDirty = existsQuery(
      select(eventShares)..where(
        (s) => s.eventId.equalsExp(events.id) & s.confirmDirty.equals(true),
      ),
    );
    final rows =
        await (select(events)..where((e) {
              final mine = e.ownerId.equals(myId);
              final dirty = e.contentDirty | e.sharesDirty | confirmDirty;
              return mine & e.onServer & (dirty | e.deletedAt.isNotNull()) |
                  mine & e.onServer.not() & e.deletedAt.isNull() & shared |
                  mine.not() &
                      (e.contentDirty | confirmDirty) &
                      e.deletedAt.isNull();
            }))
            .get();
    final shares = await _allShares();
    return [
      for (final r in rows)
        EventChange(
          event: _toEvent(r, shares[r.id] ?? const []),
          revision: r.revision,
          contentChanged: r.contentDirty || !r.onServer,
          sharesChanged: r.sharesDirty || !r.onServer,
          deleted: r.deletedAt != null,
          requestConfirmation: {
            if (r.ownerId == myId)
              for (final s in shares[r.id] ?? const <EventShare>[])
                if (s.confirmDirty) s.memberId,
          },
          answer: switch ((shares[r.id] ?? const <EventShare>[])
              .where((s) => s.memberId == myId && s.confirmDirty)
              .firstOrNull) {
            final s? when r.ownerId != myId =>
              s.declined ? EventAnswer.declined : EventAnswer.confirmed,
            _ => null,
          },
          // 이 휴대폰에서 가져온 묶음은 늘 같은 값이 나오게 만든다.
          seriesId:
              r.seriesId ??
              (r.occurrenceStart != null && r.calendarId != null
                  ? const Uuid().v5(r.calendarId, r.deviceEventId!)
                  : null),
          occurrenceStart: r.occurrenceStart,
        ),
    ];
  }

  @override
  Future<void> applySync(
    String myId,
    List<EventChange> sent,
    SyncResult result,
  ) => transaction(() async {
    for (final change in sent) {
      final id = change.event.id;
      final row = await (select(
        events,
      )..where((e) => e.id.equals(id))).getSingleOrNull();
      final status = result.statuses[id];
      if (row == null || status == null || status == ChangeStatus.failed) {
        continue;
      }
      final unchanged = row.revision == change.revision;
      final removed = status == ChangeStatus.removed;
      if (status == ChangeStatus.gone ||
          removed && row.deletedAt != null ||
          // 예전 휴대폰에서 가져온 일정은 공유를 풀면 여기 둘 까닭이 없다.
          removed && unchanged && row.deviceEventId == null) {
        await _remove(id);
        continue;
      }
      await (update(events)..where((e) => e.id.equals(id))).write(
        EventsCompanion(
          onServer: Value(!removed),
          contentDirty: unchanged ? const Value(false) : const Value.absent(),
          sharesDirty: unchanged ? const Value(false) : const Value.absent(),
        ),
      );
      if (unchanged) {
        await (update(eventShares)..where((s) => s.eventId.equals(id))).write(
          const EventSharesCompanion(confirmDirty: Value(false)),
        );
      }
    }

    final local = {for (final r in await select(events).get()) r.id: r};
    final shares = await _allShares();
    for (final remote in result.events) {
      final event = remote.event;
      final row = local.remove(event.id);
      // 이 휴대폰의 달력에서 온 내용은 휴대폰 달력이 원본이다.
      if (row == null ||
          !row.contentDirty &&
              row.deviceEventId == null &&
              !_sameContent(_toEvent(row, const []), event)) {
        await into(events).insertOnConflictUpdate(
          _companion(event).copyWith(
            imported: Value(event.imported),
            seriesId: Value(remote.seriesId),
            occurrenceStart: Value(remote.occurrenceStart),
            onServer: const Value(true),
          ),
        );
      } else if (!row.onServer) {
        // 지난번에 저장됐지만 답을 못 받은 일정이다.
        await (update(events)..where((e) => e.id.equals(event.id))).write(
          const EventsCompanion(onServer: Value(true)),
        );
      }
      final had = shares[event.id] ?? const <EventShare>[];
      if ((row == null || !row.sharesDirty) &&
          !setEquals({for (final s in had) s.memberId}, event.sharedWith)) {
        await _replaceShares(event.id, event.sharedWith);
      }
      // 확인을 누른 뒤 시각이 바뀌었으면 아직 못 보낸 답은 버린다.
      final moved =
          row != null &&
          event.ownerId != myId &&
          !_toEvent(row, const []).samePeriodAs(event);
      final before = {for (final s in had) s.memberId: s};
      for (final memberId in event.sharedWith) {
        final requested = event.confirmRequested.contains(memberId);
        final confirmed = event.confirmed.contains(memberId);
        final declined = event.declined.contains(memberId);
        final old = before[memberId];
        if (old != null && old.confirmDirty && !moved ||
            requested == (old?.confirmRequested ?? false) &&
                confirmed == (old?.confirmed ?? false) &&
                declined == (old?.declined ?? false)) {
          continue;
        }
        await (update(eventShares)..where(
              (s) => s.eventId.equals(event.id) & s.memberId.equals(memberId),
            ))
            .write(
              EventSharesCompanion(
                confirmRequested: Value(requested),
                confirmed: Value(confirmed),
                declined: Value(declined),
                confirmDirty: const Value(false),
              ),
            );
      }
    }

    // 서버에 있던 일정이 목록에 없으면 지워졌거나 공유가 풀린 것이다.
    for (final r in local.values.where((r) => r.onServer)) {
      if (r.ownerId == myId && (r.contentDirty || r.sharesDirty)) continue;
      if (r.deviceEventId == null) {
        await _remove(r.id);
      } else {
        await _replaceShares(r.id, const {});
        await (update(events)..where((e) => e.id.equals(r.id))).write(
          const EventsCompanion(onServer: Value(false)),
        );
      }
    }
  });

  Future<Map<String, List<EventShare>>> _allShares() async {
    final result = <String, List<EventShare>>{};
    for (final s in await select(eventShares).get()) {
      result.putIfAbsent(s.eventId, () => []).add(s);
    }
    return result;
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
    startDate: Value(e.allDay ? dateText(e.start) : null),
    endDate: Value(e.allDay ? dateText(e.end) : null),
    updatedAt: DateTime.now(),
  );

  /// 계속 공유하는 사람의 확인 기록은 그대로 둔다.
  Future<void> _replaceShares(String eventId, Set<String> memberIds) async {
    await eventShares.deleteWhere(
      (s) => s.eventId.equals(eventId) & s.memberId.isNotIn(memberIds),
    );
    for (final memberId in memberIds) {
      await into(eventShares).insert(
        EventSharesCompanion.insert(eventId: eventId, memberId: memberId),
        mode: InsertMode.insertOrIgnore,
      );
    }
  }
}

CalendarEvent _toEvent(EventRow row, List<EventShare> shares) => CalendarEvent(
  id: row.id,
  ownerId: row.ownerId,
  title: row.title,
  start: row.allDay ? DateTime.parse(row.startDate!) : row.startAt!,
  end: row.allDay ? DateTime.parse(row.endDate!) : row.endAt!,
  allDay: row.allDay,
  place: row.place,
  memo: row.memo,
  sharedWith: {for (final s in shares) s.memberId},
  confirmRequested: {
    for (final s in shares)
      if (s.confirmRequested) s.memberId,
  },
  confirmed: {
    for (final s in shares)
      if (s.confirmed) s.memberId,
  },
  declined: {
    for (final s in shares)
      if (s.declined) s.memberId,
  },
  imported: row.imported || row.deviceEventId != null,
  recurring: row.occurrenceStart != null,
  reminder: row.reminder,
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
