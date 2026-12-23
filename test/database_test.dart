import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:famo/data/database.dart';
import 'package:famo/data/event_sync.dart';
import 'package:famo/data/phone_calendar.dart';
import 'package:famo/models.dart';
import 'package:flutter_test/flutter_test.dart';

CalendarEvent _event(
  String id, {
  String title = '치과',
  DateTime? start,
  DateTime? end,
  bool allDay = false,
  Set<String> sharedWith = const {},
}) => CalendarEvent(
  id: id,
  ownerId: 'me',
  title: title,
  start: start ?? DateTime(2026, 12, 22, 19, 30),
  end: end ?? DateTime(2026, 12, 22, 20, 30),
  allDay: allDay,
  sharedWith: sharedWith,
);

void main() {
  // 테스트마다 새로 열고 닫으므로 동시에 열릴 일이 없다.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  setUp(() => db = AppDatabase(executor: NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<List<CalendarEvent>> read() => db.watchEvents().first;

  test('저장한 내용을 그대로 읽는다', () async {
    await db.saveEvent(_event('a', sharedWith: {'mom', 'dad'}));
    await db.saveEvent(_event('b', title: '혼자'));
    final events = {for (final e in await read()) e.id: e};
    expect(events.keys, {'a', 'b'});
    final a = events['a']!;
    expect(a.title, '치과');
    expect(a.ownerId, 'me');
    expect(a.start, DateTime(2026, 12, 22, 19, 30));
    expect(a.end, DateTime(2026, 12, 22, 20, 30));
    expect(a.sharedWith, {'mom', 'dad'});
    expect(events['b']!.sharedWith, isEmpty);
  });

  test('같은 일정을 다시 저장하면 바뀌고, 공유를 푼 사람은 빠진다', () async {
    await db.saveEvent(_event('a', sharedWith: {'mom', 'dad'}));
    await db.saveEvent(_event('a', title: '치과 변경', sharedWith: {'dad'}));
    final e = (await read()).single;
    expect(e.title, '치과 변경');
    expect(e.sharedWith, {'dad'});
  });

  test('종일 일정은 날짜 글자로 저장하고, 시간 일정과 서로 바꿀 수 있다', () async {
    await db.saveEvent(
      _event(
        'a',
        allDay: true,
        start: DateTime(2026, 12, 30),
        end: DateTime(2027, 1, 2),
      ),
    );
    var row = await db.select(db.events).getSingle();
    expect((row.startDate, row.endDate), ('2026-12-30', '2027-01-02'));
    expect(row.startAt, isNull);
    final e = (await read()).single;
    expect((e.start, e.end), (DateTime(2026, 12, 30), DateTime(2027, 1, 2)));

    await db.saveEvent(_event('a'));
    row = await db.select(db.events).getSingle();
    expect(row.startDate, isNull);
    expect((await read()).single.start, DateTime(2026, 12, 22, 19, 30));
  });

  test('삭제하면 목록에서 빠지지만 삭제 표시는 남는다', () async {
    await db.saveEvent(_event('a'));
    await db.deleteEvent('a');
    expect(await read(), isEmpty);
    final row = await db.select(db.events).getSingle();
    expect(row.deletedAt, isNotNull);

    // 늦게 도착한 저장이 지운 일정을 되살리지 않는다.
    await db.saveEvent(_event('a'));
    expect(await read(), isEmpty);
  });

  test('바뀔 때마다 새 목록을 알려준다', () async {
    final counts = db.watchEvents().map((l) => l.length);
    final done = expectLater(counts, emitsInOrder([0, 1, 0]));
    await pumpEventQueue();
    await db.saveEvent(_event('a'));
    await pumpEventQueue();
    await db.deleteEvent('a');
    await done;
  });

  test('앱을 껐다 켜도 남는다', () async {
    final dir = Directory.systemTemp.createTempSync('famo_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    AppDatabase open() =>
        AppDatabase(executor: NativeDatabase(File('${dir.path}/famo.sqlite')));

    final first = open();
    await first.saveEvent(_event('mine', sharedWith: {'mom'}));
    await first.close();

    final second = open();
    final events = {for (final e in await second.watchEvents().first) e.id: e};
    await second.close();
    expect(events.keys, {'mine'});
    expect(events['mine']!.sharedWith, {'mom'});
  });

  test('장소와 메모도 남는다', () async {
    await db.saveEvent(_event('a').copyWith(place: '병원', memo: '보험증'));
    final e = (await read()).single;
    expect((e.place, e.memo), ('병원', '보험증'));
  });

  test('이전 버전 저장 파일을 열어도 일정이 남는다', () async {
    final old = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) => raw.execute('''
          CREATE TABLE events (id TEXT NOT NULL PRIMARY KEY, owner_id TEXT NOT NULL,
            title TEXT NOT NULL, all_day INTEGER NOT NULL, start_at INTEGER, end_at INTEGER,
            start_date TEXT, end_date TEXT, updated_at INTEGER NOT NULL, deleted_at INTEGER);
          CREATE TABLE event_shares (event_id TEXT NOT NULL, member_id TEXT NOT NULL,
            PRIMARY KEY (event_id, member_id));
          INSERT INTO events VALUES ('old', 'me', '옛 일정', 1, NULL, NULL,
            '2026-12-22', '2026-12-22', 0, NULL);
          INSERT INTO event_shares VALUES ('old', 'mom');
          INSERT INTO events VALUES ('sample-1', 'mom', '예시', 1, NULL, NULL,
            '2026-12-22', '2026-12-22', 0, NULL);
          INSERT INTO event_shares VALUES ('sample-1', 'me');
          PRAGMA user_version = 1;
        '''),
      ),
    );
    addTearDown(old.close);
    final e = (await old.watchEvents().first).single;
    expect((e.title, e.place, e.imported), ('옛 일정', '', false));
    expect(e.sharedWith, {'mom'});
    expect(await old.select(old.eventShares).get(), hasLength(1));
    expect(await old.loadFamily(), isNull);
    await old.setConnectedCalendars('me', {'1': '개인'});
    expect(await old.connectedCalendarIds(), {'1'});
  });

  test('가족에 들어가면 혼자 쓰던 일정과 달력이 내 것으로 이어진다', () async {
    expect(await db.loadFamily(), isNull);
    await db.saveEvent(_event('a'));
    await db.setConnectedCalendars('me', {'1': '개인'});
    const family = Family(
      id: 'f',
      name: '우리집',
      myId: 'm2',
      members: [
        Member(id: 'm2', alias: '나', name: '채리', colorIndex: 1),
        Member(id: 'm1', alias: '엄마', name: '엄마', colorIndex: 0, isOwner: true),
      ],
    );
    // 새로고침할 때마다 다시 저장해도 같아야 한다.
    await db.saveFamily(family);
    await db.saveFamily(family);

    expect((await read()).single.ownerId, 'm2');
    expect((await db.select(db.calendars).getSingle()).ownerId, 'm2');
    final loaded = (await db.loadFamily())!;
    expect((loaded.name, loaded.myId), ('우리집', 'm2'));
    expect(
      loaded.members.map(
        (m) => (m.id, m.alias, m.name, m.colorIndex, m.isOwner),
      ),
      [('m2', '나', '채리', 1, false), ('m1', '엄마', '엄마', 0, true)],
    );
  });

  group('휴대폰 달력', () {
    final from = DateTime(2026, 9, 22);
    final to = DateTime(2027, 12, 22);
    PhoneEvent phone(
      String id,
      DateTime start, {
      String calendar = '1',
      String title = '회의',
      bool recurring = false,
    }) => PhoneEvent(
      calendarId: calendar,
      eventId: id,
      title: title,
      start: start,
      end: start.add(const Duration(hours: 1)),
      recurring: recurring,
    );
    Future<void> import(
      List<PhoneEvent> events, {
      Set<String> ids = const {'1'},
    }) => db.importEvents(calendarIds: ids, events: events, from: from, to: to);
    // 저장소가 버리는 밀리초까지 넣어 본다.
    final day1 = DateTime(2026, 12, 7, 10, 0, 0, 123);
    final day2 = DateTime(2026, 12, 14, 10, 0, 0, 123);
    final day3 = DateTime(2026, 12, 21, 10, 0, 0, 123);

    setUp(() => db.setConnectedCalendars('me', {'1': '개인', '2': '회사'}));

    test('여러 번 가져와도 중복되지 않고 나만 보기로 시작한다', () async {
      final events = [
        phone('a', day1),
        phone('w', day1, recurring: true),
        phone('w', day2, recurring: true),
      ];
      await import(events);
      final first = await read();
      await import(events);
      final second = await read();
      expect(second.length, 3);
      expect(second.map((e) => e.id).toSet(), first.map((e) => e.id).toSet());
      expect(second.every((e) => e.imported && e.sharedWith.isEmpty), isTrue);
    });

    test('휴대폰에서 옮기면 같은 일정이 바뀌고 공유는 유지된다', () async {
      await import([phone('a', day1)]);
      final id = (await read()).single.id;
      await db.setShares(id, {'mom'});
      await import([phone('a', day3, title: '옮긴 회의')]);
      final e = (await read()).single;
      expect((e.id, e.title, e.start.day), (id, '옮긴 회의', 21));
      expect(e.sharedWith, {'mom'});
    });

    test('반복 일정의 공유는 모든 회차와 새 회차에 적용된다', () async {
      final weekly = [
        phone('w', day1, recurring: true),
        phone('w', day2, recurring: true),
      ];
      await import([...weekly, phone('a', day1)]);
      final one = (await read()).firstWhere((e) => e.recurring);
      await db.setShares(one.id, {'dad'});
      await import([
        ...weekly,
        phone('w', day3, recurring: true),
        phone('a', day1),
      ]);
      final events = await read();
      expect(events.where((e) => e.recurring).length, 3);
      for (final e in events) {
        expect(e.sharedWith, e.recurring ? {'dad'} : isEmpty);
      }
    });

    test('휴대폰에서 지운 것만 사라지고, 기간 밖과 앱 일정은 남는다', () async {
      await db.saveEvent(_event('mine'));
      await import([
        phone('a', day1),
        phone('b', day2),
        phone('old', DateTime(2026, 9, 1)),
      ]);
      await import([phone('b', day2)]);
      expect(
        (await read()).map((e) => (e.id == 'mine', e.start.month, e.start.day)),
        unorderedEquals([(true, 12, 22), (false, 12, 14), (false, 9, 1)]),
      );
    });

    test('연결을 풀면 그 달력 일정과 공유가 지워지고, 다시 연결하면 나만 보기다', () async {
      final events = [phone('a', day1), phone('b', day2, calendar: '2')];
      await import(events, ids: {'1', '2'});
      for (final e in await read()) {
        await db.setShares(e.id, {'mom'});
      }
      await db.setConnectedCalendars('me', {'2': '회사'});
      expect((await read()).single.start.day, 14);
      expect(await db.select(db.eventShares).get(), hasLength(1));

      await db.setConnectedCalendars('me', {'1': '개인', '2': '회사'});
      await import(events, ids: {'1', '2'});
      final back = (await read()).firstWhere((e) => e.start.day == 7);
      expect(back.sharedWith, isEmpty);
    });
  });

  test('가족에서 나가면 내 일정만 남고 혼자 쓰는 상태가 된다', () async {
    const family = Family(
      id: 'f',
      name: '우리집',
      myId: 'm1',
      members: [
        Member(id: 'm1', alias: '나', colorIndex: 0),
        Member(id: 'm2', alias: '엄마', colorIndex: 1),
      ],
    );
    PhoneEvent work(String title) => PhoneEvent(
      calendarId: '1',
      eventId: 'e',
      title: title,
      start: DateTime(2026, 12, 7, 10),
      end: DateTime(2026, 12, 7, 11),
    );
    Future<void> import(String title) => db.importEvents(
      calendarIds: {'1'},
      events: [work(title)],
      from: DateTime(2026, 9),
      to: DateTime(2027, 12),
    );
    CalendarEvent of(String id, String owner, {bool imported = false}) =>
        CalendarEvent(
          id: id,
          ownerId: owner,
          title: id,
          start: DateTime(2026, 12, 22, 10),
          end: DateTime(2026, 12, 22, 11),
          sharedWith: {owner == 'm1' ? 'm2' : 'm1'},
          imported: imported,
        );

    await db.saveEvent(_event('혼자'));
    await db.setReminder('혼자', 30);
    await db.setConnectedCalendars('me', {'1': '회사'});
    await db.saveFamily(family);
    await import('회의');
    final meeting = (await read()).singleWhere((e) => e.title == '회의');
    expect(meeting.ownerId, 'm1');
    await db.setShares(meeting.id, {'m2'});
    await db.saveEvent(of('공유', 'm1'));
    await db.saveEvent(of('지움', 'm1'));
    final sent = await db.pendingChanges('m1');
    await db.applySync(
      'm1',
      sent,
      SyncResult(
        myId: 'm1',
        statuses: {for (final c in sent) c.event.id: ChangeStatus.saved},
        events: [
          for (final c in sent)
            ServerEvent(
              c.event,
              seriesId: c.seriesId,
              occurrenceStart: c.occurrenceStart,
            ),
          ServerEvent(of('엄마 일정', 'm2')),
          ServerEvent(of('다른 휴대폰 달력', 'm1', imported: true)),
        ],
      ),
    );
    await db.deleteEvent('지움');
    expect(await read(), hasLength(5));

    await db.leaveFamily();
    expect(await db.loadFamily(), isNull);
    final left = {for (final e in await read()) e.title: e};
    expect(left.keys, {'치과', '공유', '회의'});
    for (final e in left.values) {
      expect(e.ownerId, Family.soloId);
      expect(e.sharedWith, isEmpty);
    }
    expect(left['치과']!.reminder, 30);
    expect(await db.pendingChanges(Family.soloId), isEmpty);
    // 달력 연결도 이어져 같은 일정으로 갱신된다.
    await import('회의 변경');
    final after = (await read()).singleWhere((e) => e.imported);
    expect((after.id, after.title), (meeting.id, '회의 변경'));

    // 다른 가족에 들어가 다시 공유하면 새로 올라간다.
    await db.saveFamily(
      const Family(
        id: 'g',
        name: '새집',
        myId: 'n1',
        members: [Member(id: 'n1', alias: '나', colorIndex: 0)],
      ),
    );
    expect(await db.pendingChanges('n1'), isEmpty);
    await db.setShares('공유', {'n2'});
    final again = (await db.pendingChanges('n1')).single;
    expect((again.event.ownerId, again.contentChanged), ('n1', true));
  });
}
