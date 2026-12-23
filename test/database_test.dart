import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:famo/data/database.dart';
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

  test('앱을 껐다 켜도 남고, 지운 예시 일정이 다시 생기지 않는다', () async {
    final dir = Directory.systemTemp.createTempSync('famo_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    AppDatabase open() => AppDatabase(
      executor: NativeDatabase(File('${dir.path}/famo.sqlite')),
      initialEvents: [_event('sample-1'), _event('sample-2')],
    );

    final first = open();
    expect((await first.watchEvents().first).length, 2);
    await first.deleteEvent('sample-1');
    await first.saveEvent(_event('mine', sharedWith: {'mom'}));
    await first.close();

    final second = open();
    final events = {for (final e in await second.watchEvents().first) e.id: e};
    await second.close();
    expect(events.keys, {'sample-2', 'mine'});
    expect(events['mine']!.sharedWith, {'mom'});
  });
}
