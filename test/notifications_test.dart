import 'package:famo/data/family_server.dart';
import 'package:famo/event/event_form_sheet.dart';
import 'package:famo/main.dart';
import 'package:famo/models.dart';
import 'package:famo/notifications/reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_family_server.dart';
import 'support/fake_notifications.dart';
import 'support/fake_phone_calendar.dart';
import 'support/memory_event_store.dart';

const _family = Family(
  id: 'f',
  name: '우리집',
  myId: 'm1',
  members: [
    Member(id: 'm1', alias: '나', name: '채리', colorIndex: 0, isOwner: true),
    Member(id: 'm2', alias: '엄마', name: '엄마', colorIndex: 1),
    Member(id: 'm3', alias: '지우', name: '지우', colorIndex: 2),
  ],
);

/// 알림은 진짜 시계로 고르므로 늘 앞날인 날짜를 쓴다.
final _day = DateTime(DateTime.now().year + 2, 5, 10);

CalendarEvent _event(
  String id, {
  String owner = 'm1',
  DateTime? start,
  bool allDay = false,
  int? reminder,
  Set<String> sharedWith = const {},
  Set<String> confirmRequested = const {},
  Set<String> confirmed = const {},
  bool imported = false,
}) {
  final from = start ?? DateTime(_day.year, _day.month, _day.day, 18);
  return CalendarEvent(
    id: id,
    ownerId: owner,
    title: id,
    start: from,
    end: allDay ? from : from.add(const Duration(hours: 1)),
    allDay: allDay,
    place: '한정식집',
    reminder: reminder,
    sharedWith: sharedWith,
    confirmRequested: confirmRequested,
    confirmed: confirmed,
    imported: imported,
  );
}

void main() {
  group('울릴 시각', () {
    final now = DateTime(2026, 12, 23, 12);
    List<DateTime> times(List<CalendarEvent> events) => [
      for (final r in upcomingReminders(events, now)) r.at,
    ];

    test('시작 전 몇 분, 종일은 그날이나 전날 오전 9시', () {
      final at = DateTime(2026, 12, 25, 18);
      final day = DateTime(2026, 12, 25);
      expect(
        times([
          _event('a', start: at, reminder: 0),
          _event('b', start: at, reminder: 24 * 60),
          _event('c', start: day, allDay: true, reminder: -9 * 60),
          _event('d', start: day, allDay: true, reminder: 15 * 60),
          _event('e', start: at),
        ]),
        [
          DateTime(2026, 12, 24, 9),
          DateTime(2026, 12, 24, 18),
          DateTime(2026, 12, 25, 9),
          DateTime(2026, 12, 25, 18),
        ],
      );
    });

    test('지난 것은 빼고 가까운 50개만 고른다', () {
      final events = [
        _event('past', start: now, reminder: 0),
        for (var i = 60; i > 0; i--)
          _event('e$i', start: now.add(Duration(days: i)), reminder: 10),
      ];
      final picked = upcomingReminders(events, now);
      expect(picked, hasLength(50));
      expect(picked.first.eventId, 'e1');
      expect(picked.last.eventId, 'e50');
      expect(picked.first.body, '12월 24일 목요일 12:00~13:00\n한정식집');
    });

    test('종일을 켜고 끄면 뜻이 통하는 알림으로 바뀐다', () {
      expect(reminderFor(30, allDay: true), -9 * 60);
      expect(reminderFor(-9 * 60, allDay: false), 10);
      expect(reminderFor(null, allDay: true), isNull);
      expect(reminderFor(30, allDay: false), 30);
    });
  });

  late MemoryEventStore store;
  late FakeNotifications notifications;
  late FakeFamilyServer server;

  Future<void> open(
    WidgetTester tester, {
    List<CalendarEvent> events = const [],
    Family family = _family,
    bool allowed = true,
    String? token,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    store = MemoryEventStore(events);
    notifications = FakeNotifications(allowed: allowed, token: token);
    server = FakeFamilyServer(family.isSolo ? null : family);
    await tester.pumpWidget(
      FamoApp(
        family: family,
        store: store,
        phone: FakePhoneCalendar(),
        server: server,
        notifications: notifications,
        today: _day,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('새 일정에 알림을 고르면 권한을 묻고 예약한다', (tester) async {
    await open(tester, family: Family.solo);
    expect(notifications.asked, 0);
    await tester.tap(find.byTooltip('새 일정'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('없음'));
    await tap(tester, find.text('30분 전'));
    await tap(tester, find.text('저장'));
    expect(notifications.asked, 1);
    expect(
      notifications.scheduled.single.at,
      DateTime(_day.year, 5, 10, 17, 30),
    );
  });

  testWidgets('알림을 고르지 않으면 권한을 묻지 않는다', (tester) async {
    await open(tester, family: Family.solo);
    await tester.tap(find.byTooltip('새 일정'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('저장'));
    expect(notifications.asked, 0);
    expect(notifications.scheduled, isEmpty);
  });

  testWidgets('공유받은 일정에도 내 알림을 걸고 끌 수 있다', (tester) async {
    await open(
      tester,
      allowed: false,
      events: [
        _event('생신', owner: 'm2', sharedWith: const {'m1'}),
      ],
    );
    notifications.openedController.add('생신');
    await tester.pumpAndSettle();
    await tap(tester, find.text('없음'));
    await tap(tester, find.text('시작할 때'));
    expect(notifications.scheduled.single.at, DateTime(_day.year, 5, 10, 18));
    expect(find.textContaining('휴대폰 설정에서'), findsOneWidget);
    await tap(tester, find.text('시작할 때'));
    await tap(tester, find.text('없음'));
    expect(notifications.scheduled, isEmpty);
  });

  testWidgets('시각이 바뀌거나 지워지면 예약도 바뀐다', (tester) async {
    await open(tester, events: [_event('치과', reminder: 10)]);
    expect(notifications.scheduled.single.at.minute, 50);
    final moved = _event(
      '치과',
      reminder: 10,
      start: DateTime(_day.year, 6, 1, 9),
    );
    await store.saveEvent(moved);
    await tester.pumpAndSettle();
    expect(notifications.scheduled.single.at, DateTime(_day.year, 6, 1, 8, 50));
    await store.deleteEvent('치과');
    await tester.pumpAndSettle();
    expect(notifications.scheduled, isEmpty);
  });

  testWidgets('내 휴대폰 달력에서 온 일정에는 알림 칸이 없다', (tester) async {
    await open(tester, events: [_event('회의', imported: true)]);
    notifications.openedController.add('회의');
    await tester.pumpAndSettle();
    expect(find.text('글로 보내기'), findsOneWidget);
    expect(find.text('알림'), findsNothing);
  });

  testWidgets('알림을 누르면 이름을 꺼 둔 가족의 일정도 연다', (tester) async {
    await open(tester);
    server.events = [
      _event('방금 온 일정', owner: 'm2', sharedWith: const {'m1'}),
    ];
    notifications.openedController.add('방금 온 일정');
    await tester.pumpAndSettle();
    expect(find.text('엄마의 일정'), findsOneWidget);
  });

  testWidgets('적던 창이 있으면 덮지 않고, 없는 일정은 알려 준다', (tester) async {
    await open(tester, events: [_event('치과')]);
    await tester.tap(find.byTooltip('새 일정'));
    await tester.pumpAndSettle();
    notifications.openedController.add('치과');
    await tester.pumpAndSettle();
    expect(find.byType(EventFormSheet), findsOneWidget);
    expect(find.text('글로 보내기'), findsNothing);
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    notifications.openedController.add('없는 것');
    await tester.pumpAndSettle();
    expect(find.textContaining('지워졌거나'), findsOneWidget);
  });

  testWidgets('가족이 있으면 휴대폰을 한 번 등록하고, 소식이 오면 바로 받는다', (tester) async {
    await open(tester, token: 'phone');
    expect(server.calls.where((c) => c == 'register phone'), hasLength(1));
    final before = server.calls.where((c) => c == 'sync').length;
    notifications.receivedController.add(null);
    await tester.pumpAndSettle();
    expect(server.calls.where((c) => c == 'sync'), hasLength(before + 1));
    expect(server.calls.where((c) => c == 'register phone'), hasLength(1));
  });

  testWidgets('혼자 쓰면 등록하지 않고, 등록에 실패하면 다음에 다시 한다', (tester) async {
    await open(tester, family: Family.solo, token: 'phone');
    expect(server.calls, isNot(contains('register phone')));

    await tester.pumpWidget(const SizedBox());
    store = MemoryEventStore(const []);
    notifications = FakeNotifications(token: 'phone');
    server = FakeFamilyServer(_family)..error = FamilyError.offline;
    await tester.pumpWidget(
      FamoApp(
        family: _family,
        store: store,
        phone: FakePhoneCalendar(),
        server: server,
        notifications: notifications,
        today: _day,
      ),
    );
    await tester.pumpAndSettle();
    server
      ..error = null
      ..calls.clear();
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(server.calls, contains('register phone'));
  });

  testWidgets('답이 없는 가족에게만 다시 알린다', (tester) async {
    await open(
      tester,
      events: [
        _event(
          '생신',
          sharedWith: const {'m2', 'm3'},
          confirmRequested: const {'m2', 'm3'},
          confirmed: const {'m2'},
        ),
      ],
    );
    await tap(tester, find.text('생신').last);
    await tap(tester, find.text('답이 없는 가족에게 다시 알리기'));
    expect(find.text('지우에게 다시 요청했어요'), findsOneWidget);
  });

  testWidgets('작은 화면과 큰 글씨에서도 알림 칸과 고르는 창이 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(
      tester,
      events: [
        _event(
          '생신',
          sharedWith: const {'m2', 'm3'},
          confirmRequested: const {'m2', 'm3'},
        ),
      ],
    );
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    notifications.openedController.add('생신');
    await tester.pumpAndSettle();
    expect(find.text('답이 없는 가족에게 다시 알리기'), findsOneWidget);
    await tap(tester, find.text('없음'));
    expect(tester.takeException(), isNull);
    expect(find.text('하루 전'), findsOneWidget);
  });
}
