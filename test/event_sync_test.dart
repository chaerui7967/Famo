import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:famo/data/database.dart';
import 'package:famo/data/event_sync.dart';
import 'package:famo/data/family_server.dart';
import 'package:famo/data/phone_calendar.dart';
import 'package:famo/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_family_server.dart';

/// 서버 SQL의 규칙을 그대로 흉내 낸다. 규칙 자체는 supabase/tests에서 본다.
class _Server {
  final events = <String, ServerEvent>{};
  final fail = <String>{};

  SyncResult sync(String me, List<EventChange> changes) {
    final statuses = {for (final c in changes) c.event.id: _save(me, c)};
    return SyncResult(
      myId: me,
      statuses: statuses,
      events: [
        for (final e in events.values)
          if (e.event.ownerId == me)
            e
          else if (e.event.sharedWith.contains(me))
            ServerEvent(
              e.event.copyWith(sharedWith: {me}), // 확인 상태도 내 것만 남는다
              seriesId: e.seriesId,
              occurrenceStart: e.occurrenceStart,
            ),
      ],
    );
  }

  ChangeStatus _save(String me, EventChange c) {
    final e = c.event;
    if (fail.contains(e.id)) return ChangeStatus.failed;
    final mine = e.ownerId == me;
    if (mine && (c.deleted || e.imported && e.sharedWith.isEmpty)) {
      events.remove(e.id);
      return ChangeStatus.removed;
    }
    final old = events[e.id]?.event;
    if (old == null && !mine ||
        !mine &&
            (old!.imported && c.contentChanged ||
                !old.sharedWith.contains(me))) {
      return ChangeStatus.gone;
    }
    final content = old == null || c.contentChanged ? e : old;
    final shares = old == null || mine && c.sharesChanged
        ? e.sharedWith
        : old.sharedWith;
    final moved = old != null && !content.samePeriodAs(old);
    final answer = content.samePeriodAs(e) ? c.answer : null;
    Set<String> answers(Set<String>? old, EventAnswer kind) => {
      for (final id in old ?? const <String>{})
        if (id == me ? answer == null : !moved) id,
      if (answer == kind) me,
    };
    events[e.id] = ServerEvent(
      content.copyWith(
        sharedWith: shares,
        confirmRequested: {...?old?.confirmRequested, ...c.requestConfirmation},
        confirmed: answers(old?.confirmed, EventAnswer.confirmed),
        declined: answers(old?.declined, EventAnswer.declined),
      ),
      seriesId: c.seriesId,
      occurrenceStart: c.occurrenceStart,
    );
    return ChangeStatus.saved;
  }
}

class _Connection extends FakeFamilyServer {
  _Connection(this.server, this.me);

  final _Server server;
  final String me;
  final sent = <List<EventChange>>[];
  bool offline = false;

  /// 서버에는 저장됐지만 답이 오지 않는 상황.
  bool loseAnswer = false;

  /// 보낸 뒤 답이 오기 전에 할 일.
  Future<void> Function()? meanwhile;

  @override
  Future<SyncResult> syncEvents(List<EventChange> changes) async {
    if (offline) throw const FamilyException(FamilyError.offline);
    sent.add(changes);
    final result = server.sync(me, changes);
    if (loseAnswer) throw const FamilyException(FamilyError.offline);
    final action = meanwhile;
    meanwhile = null;
    await action?.call();
    return result;
  }
}

class _Phone {
  _Phone(_Server server, this.me)
    : db = AppDatabase(executor: NativeDatabase.memory()) {
    addTearDown(db.close);
    connection = _Connection(server, me);
    _sync = EventSync(store: db, server: connection);
  }

  final String me;
  final AppDatabase db;
  late final _Connection connection;
  late final EventSync _sync;

  Future<void> sync() => _sync.run(me);
  Future<List<CalendarEvent>> events() => db.watchEvents().first;
  Future<CalendarEvent> only() async => (await events()).single;
  Future<List<String>> titles() async =>
      [for (final e in await events()) e.title]..sort();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late _Server server;
  late _Phone mom, dad;
  setUp(() {
    server = _Server();
    mom = _Phone(server, 'mom');
    dad = _Phone(server, 'dad');
  });

  CalendarEvent event(String id, {Set<String> sharedWith = const {}}) =>
      CalendarEvent(
        id: id,
        ownerId: 'mom',
        title: '치과',
        start: DateTime(2026, 12, 24, 10),
        end: DateTime(2026, 12, 24, 11),
        sharedWith: sharedWith,
      );

  test('공유한 일정만 서버에 올라가고 가족에게 간다', () async {
    await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
    await mom.db.saveEvent(event('secret'));
    await mom.sync();
    await dad.sync();
    expect(server.events.keys, ['a']);
    final got = await dad.only();
    expect((got.id, got.ownerId, got.sharedWith.single), ('a', 'mom', 'dad'));
    expect(await mom.titles(), hasLength(2));

    // 바뀐 것이 없으면 다시 보내지 않는다.
    await mom.sync();
    expect(mom.connection.sent.last, isEmpty);
  });

  test('나중에 공유해도 내용까지 올라간다', () async {
    await mom.db.saveEvent(event('a'));
    await mom.sync();
    await mom.db.setShares('a', {'dad'});
    await mom.sync();
    await dad.sync();
    expect((await dad.only()).title, '치과');
  });

  test('가족이 고친 내용이 돌아오고, 공유만 바꾸면 되돌리지 않는다', () async {
    await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
    await mom.sync();
    await dad.sync();
    await dad.db.saveEvent((await dad.only()).copyWith(title: '치과 변경'));
    await dad.sync();
    // 엄마는 아직 옛 내용을 가진 채로 공유만 바꾼다.
    await mom.db.setShares('a', {'dad', 'kid'});
    await mom.sync();
    final e = await mom.only();
    expect(e.title, '치과 변경');
    expect(e.sharedWith, {'dad', 'kid'});
  });

  test('공유를 풀거나 지우면 상대 휴대폰에서도 사라진다', () async {
    for (final id in ['a', 'b']) {
      await mom.db.saveEvent(event(id, sharedWith: {'dad'}));
    }
    await mom.sync();
    await dad.sync();
    expect(await dad.titles(), hasLength(2));

    await mom.db.setShares('a', {});
    await mom.db.deleteEvent('b');
    // 그사이 아빠가 고쳤어도 사라진다.
    await dad.db.saveEvent((await dad.events()).first.copyWith(title: '늦은 수정'));
    await mom.sync();
    await dad.sync();
    expect(await dad.titles(), isEmpty);
    expect(await mom.titles(), ['치과']);
    expect(await mom.db.select(mom.db.events).get(), hasLength(1));
  });

  test('인터넷이 없을 때 바꾼 것은 남아 있다가 나중에 간다', () async {
    mom.connection.offline = true;
    await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
    await expectLater(mom.sync(), throwsA(isA<FamilyException>()));
    expect(await mom.titles(), ['치과']);

    mom.connection.offline = false;
    await mom.sync();
    await dad.sync();
    expect(await dad.titles(), ['치과']);
  });

  test('답을 못 받은 뒤 공유를 풀거나 지워도 서버에 남지 않는다', () async {
    await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
    await mom.db.saveEvent(event('b', sharedWith: {'dad'}));
    mom.connection.loseAnswer = true;
    await expectLater(mom.sync(), throwsA(anything));
    await mom.db.deleteEvent('a');
    await mom.db.setShares('b', {});

    mom.connection.loseAnswer = false;
    await mom.sync();
    await mom.sync();
    await dad.sync();
    expect(server.events.keys, ['b']);
    expect(await dad.titles(), isEmpty);
    expect(await mom.titles(), ['치과']);
  });

  test('보내는 사이에 바꾼 내용은 덮어쓰지 않고 다음에 보낸다', () async {
    await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
    mom.connection.meanwhile = () => mom.db.saveEvent(
      event('a', sharedWith: {'dad', 'kid'}).copyWith(title: '방금 고침'),
    );
    await mom.sync();
    expect((await mom.only()).title, '방금 고침');
    await mom.sync();
    final e = server.events['a']!.event;
    expect(e.title, '방금 고침');
    expect(e.sharedWith, {'dad', 'kid'});
  });

  test('도는 중에 또 부르면 한 번 더 돌아 새 변경까지 보낸다', () async {
    late Future<void> second;
    mom.connection.meanwhile = () async {
      await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
      second = mom.sync();
    };
    await mom.sync();
    await second;
    expect(server.events.keys, ['a']);
    expect(mom.connection.sent, hasLength(2));
  });

  test('저장하지 못한 일정이 있으면 알리고 다음에 다시 보낸다', () async {
    server.fail.add('a');
    await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
    await mom.db.saveEvent(event('b', sharedWith: {'dad'}));
    await expectLater(mom.sync(), throwsStateError);
    expect(server.events.keys, ['b']);
    server.fail.clear();
    await mom.sync();
    expect(server.events.keys, unorderedEquals(['a', 'b']));
  });

  test('다른 구성원의 답이 오면 휴대폰 일정을 건드리지 않는다', () async {
    await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
    await mom.sync();
    final wrong = EventSync(
      store: mom.db,
      server: _Connection(server, 'stranger'),
    );
    await expectLater(wrong.run('mom'), throwsStateError);
    expect(await mom.titles(), ['치과']);
  });

  group('확인 요청', () {
    Future<void> both() async {
      await mom.sync();
      await dad.sync();
    }

    test('공유하면서 요청하고, 확인하면 만든 사람이 안다', () async {
      await mom.db.saveEvent(
        event(
          'a',
          sharedWith: {'dad', 'kid'},
        ).copyWith(confirmRequested: {'dad', 'kid'}),
      );
      await both();
      expect((await dad.only()).waitsFor('dad'), isTrue);
      await dad.db.answerEvent('a', 'dad');
      expect((await dad.only()).waitsFor('dad'), isFalse);
      await dad.sync();
      await mom.sync();
      final e = await mom.only();
      expect(e.confirmRequested, {'dad', 'kid'});
      expect(e.confirmed, {'dad'});

      await both();
      expect(mom.connection.sent.last, isEmpty);
      expect(dad.connection.sent.last, isEmpty);
    });

    test('나중에 요청해도 가고, 공유 대상을 바꿔도 확인 기록이 남는다', () async {
      await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
      await both();
      expect((await dad.only()).waitsFor('dad'), isFalse);
      await mom.db.requestConfirmation('a', {'dad'});
      await both();
      await dad.db.answerEvent('a', 'dad');
      await dad.sync();
      await mom.db.setShares('a', {'dad', 'kid'});
      await mom.sync();
      expect((await mom.only()).confirmed, {'dad'});
      expect((await mom.only()).confirmRequested, {'dad'});
    });

    test('답이 없으면 다시 요청하고, 답한 사람에게는 다시 묻지 않는다', () async {
      await mom.db.saveEvent(
        event(
          'a',
          sharedWith: {'dad', 'kid'},
        ).copyWith(confirmRequested: {'dad', 'kid'}),
      );
      await both();
      await dad.db.answerEvent('a', 'dad');
      await dad.sync();
      await mom.sync();
      await mom.db.requestConfirmation('a', {'dad', 'kid'});
      final change = (await mom.db.pendingChanges('mom')).single;
      expect(change.requestConfirmation, {'kid'});
      expect(change.contentChanged, isFalse);
    });

    test('알림은 이 휴대폰에만 있고, 가족이 고쳐도 남는다', () async {
      await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
      await both();
      await dad.db.setReminder('a', 30);
      expect(await dad.db.pendingChanges('dad'), isEmpty);
      await mom.db.saveEvent(
        (await mom.only()).copyWith(title: '바뀐 이름', reminder: () => 10),
      );
      await both();
      final received = await dad.only();
      expect((received.title, received.reminder), ('바뀐 이름', 30));
      expect((await mom.only()).reminder, 10);
    });

    test('바꾼 것이 있을 때만 가족에게 알리고, 실패하면 다음에 다시 한다', () async {
      int notified() => mom.connection.calls.where((c) => c == 'notify').length;
      await mom.sync();
      expect(notified(), 0);
      mom.connection.notifies = false;
      await mom.db.saveEvent(event('a', sharedWith: {'dad'}));
      await mom.sync();
      await pumpEventQueue();
      expect(notified(), 1);
      mom.connection.notifies = true;
      await mom.sync();
      await pumpEventQueue();
      expect(notified(), 2);
      await mom.sync();
      await pumpEventQueue();
      expect(notified(), 2);
    });

    test('못 간다고 답하고, 답을 바꾸면 바뀐 답만 남는다', () async {
      await mom.db.saveEvent(
        event('a', sharedWith: {'dad'}).copyWith(confirmRequested: {'dad'}),
      );
      await both();
      await dad.db.answerEvent('a', 'dad', declined: true);
      await dad.sync();
      await mom.sync();
      var e = await mom.only();
      expect(e.declined, {'dad'});
      expect(e.confirmed, isEmpty);
      expect((await dad.only()).waitsFor('dad'), isFalse);

      await dad.db.answerEvent('a', 'dad');
      await dad.sync();
      await mom.sync();
      e = await mom.only();
      expect(e.declined, isEmpty);
      expect(e.confirmed, {'dad'});
    });

    test('시간이 바뀌면 다시 묻고, 바뀌기 전 시간을 본 확인은 버린다', () async {
      final first = event(
        'a',
        sharedWith: {'dad'},
      ).copyWith(confirmRequested: {'dad'});
      await mom.db.saveEvent(first);
      await both();
      // 아빠가 인터넷 없이 확인하는 동안 엄마가 시간을 옮긴다.
      await dad.db.answerEvent('a', 'dad');
      await mom.db.saveEvent(
        (await mom.only()).copyWith(end: DateTime(2026, 12, 24, 15)),
      );
      await mom.sync();
      await dad.sync();
      final e = await dad.only();
      expect(e.end.hour, 15);
      expect(e.waitsFor('dad'), isTrue);
      await mom.sync();
      expect((await mom.only()).confirmed, isEmpty);

      await dad.db.answerEvent('a', 'dad');
      await dad.sync();
      await mom.sync();
      expect((await mom.only()).confirmed, {'dad'});
    });
  });

  group('휴대폰 달력에서 가져온 일정', () {
    final from = DateTime(2026, 9, 22);
    final to = DateTime(2027, 12, 22);
    PhoneEvent weekly(int day, {String title = '회의'}) => PhoneEvent(
      calendarId: '1',
      eventId: 'w',
      title: title,
      start: DateTime(2026, 12, day, 10),
      end: DateTime(2026, 12, day, 11),
      recurring: true,
    );
    Future<void> import(_Phone phone, List<PhoneEvent> events) =>
        phone.db.importEvents(
          ownerId: 'mom',
          calendarIds: {'1'},
          events: events,
          from: from,
          to: to,
        );
    setUp(() async {
      await mom.db.setConnectedCalendars('mom', {'1': '회사'});
      await import(mom, [weekly(7), weekly(14)]);
    });
    Future<void> share() async =>
        mom.db.setShares((await mom.events()).first.id, {'dad'});

    test('공유한 반복 일정은 모든 회차가 한 묶음으로 간다', () async {
      await mom.sync();
      expect(server.events, isEmpty);
      await share();
      await mom.sync();
      await dad.sync();
      final got = await dad.events();
      expect(got.every((e) => e.imported && e.recurring), isTrue);
      expect(got, hasLength(2));
      expect(server.events.values.map((e) => e.seriesId).toSet(), hasLength(1));
      expect(server.events.values.first.seriesId, isNotNull);
    });

    test('가져온 일정도 확인할 수 있고, 요청은 그 회차만이다', () async {
      await share();
      await mom.db.requestConfirmation((await mom.events()).first.id, {'dad'});
      await mom.sync();
      await dad.sync();
      final asked = (await dad.events()).where((e) => e.waitsFor('dad'));
      await dad.db.answerEvent(asked.single.id, 'dad');
      await dad.sync();
      await mom.sync();
      expect(await dad.titles(), hasLength(2));
      expect(
        (await mom.events()).where((e) => e.confirmed.contains('dad')),
        hasLength(1),
      );
    });

    test('휴대폰에서 바꾸거나 지우면 가족에게도 반영된다', () async {
      await share();
      await mom.sync();
      await import(mom, [weekly(14, title: '회의 변경'), weekly(21)]);
      await mom.sync();
      await dad.sync();
      expect(await dad.titles(), ['회의', '회의 변경']);
      expect({for (final e in await dad.events()) e.start.day}, {14, 21});

      await mom.db.setConnectedCalendars('mom', {});
      await mom.sync();
      await dad.sync();
      expect(await dad.titles(), isEmpty);
      expect(await mom.db.select(mom.db.events).get(), isEmpty);
    });

    test('공유를 풀면 서버에서는 지우고 내 휴대폰에는 남긴다', () async {
      await share();
      await mom.sync();
      await mom.db.setShares((await mom.events()).first.id, {});
      await mom.sync();
      expect(server.events, isEmpty);
      expect(await mom.titles(), hasLength(2));
      await mom.sync();
      expect(await mom.titles(), hasLength(2));
    });

    test('휴대폰을 바꿔 다시 가져와도 두 개가 되지 않고 공유가 이어진다', () async {
      await share();
      await mom.sync();
      final phone = _Phone(server, 'mom');
      await phone.sync();
      expect(await phone.titles(), hasLength(2));
      await phone.db.setConnectedCalendars('mom', {'9': '회사'});
      await phone.db.importEvents(
        ownerId: 'mom',
        calendarIds: {'9'},
        events: [
          for (final day in [7, 14, 21])
            PhoneEvent(
              calendarId: '9',
              eventId: 'other-id',
              title: '회의',
              start: DateTime(2026, 12, day, 10),
              end: DateTime(2026, 12, day, 11),
              recurring: true,
            ),
        ],
        from: from,
        to: to,
      );
      final events = await phone.events();
      expect(events, hasLength(3));
      expect(events.every((e) => e.sharedWith.contains('dad')), isTrue);
      await phone.sync();
      expect(server.events, hasLength(3));
    });
  });
}
