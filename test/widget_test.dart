import 'package:famo/dates.dart';
import 'package:famo/home/home_screen.dart';
import 'package:famo/main.dart';
import 'package:famo/models.dart';
import 'package:famo/sample_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_phone_calendar.dart';
import 'support/memory_event_store.dart';

final _today = DateTime(2026, 12, 22);

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  Widget? app,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    app ??
        FamoApp(
          family: sampleFamily,
          store: MemoryEventStore.sample(),
          phone: FakePhoneCalendar(),
          today: _today,
        ),
  );
  // 저장소가 첫 목록을 줄 때까지 기다린다.
  await tester.pump();
}

void main() {
  testWidgets('처음에는 내 일정만 보인다', (tester) async {
    await _open(tester);
    expect(find.text('12월 22일 화요일'), findsOneWidget);
    expect(find.text('내 일정만'), findsOneWidget);
    expect(find.text('10:00 · 나'), findsOneWidget);
    expect(find.text('19:30 · 나'), findsOneWidget);
    expect(find.text('장보기'), findsNothing);
    expect(find.text('공연'), findsNothing);
  });

  testWidgets('이름을 누르면 그 사람 일정만 더해지고 다시 누르면 빠진다', (tester) async {
    await _open(tester);
    await tester.tap(find.text('엄마'));
    await tester.pump();
    expect(find.text('14:00 · 엄마'), findsOneWidget);
    expect(find.text('나, 엄마'), findsOneWidget);
    expect(find.text('등산'), findsNothing);

    await tester.tap(find.text('엄마'));
    await tester.pump();
    expect(find.text('14:00 · 엄마'), findsNothing);
  });

  testWidgets('가족 일정 버튼은 모두 켜고 끈다', (tester) async {
    await _open(tester);
    await tester.tap(find.text('가족 일정'));
    await tester.pump();
    expect(find.text('가족 모두'), findsOneWidget);
    expect(find.text('+3개'), findsOneWidget);

    await tester.tap(find.text('가족 일정'));
    await tester.pump();
    expect(find.text('내 일정만'), findsOneWidget);
  });

  testWidgets('날짜를 고르고 달을 넘긴다', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(ValueKey(DateTime(2026, 12, 18))));
    await tester.pump();
    expect(find.text('12월 18일 금요일'), findsOneWidget);
    expect(find.text('하루 종일 · 나'), findsOneWidget);

    await tester.tap(find.byTooltip('다음 달'));
    await tester.pump();
    expect(find.text('1월 1일 금요일'), findsOneWidget);
    expect(find.textContaining('일정이 없어요'), findsOneWidget);
  });

  testWidgets('달 이름을 누르면 연도와 달을 골라 이동한다', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('달 고르기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('다음 해'));
    await tester.pump();
    expect(find.text('2027년'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('month-3')));
    await tester.pumpAndSettle();
    expect(find.text('3월 1일 월요일'), findsOneWidget);

    await tester.tap(find.byTooltip('달 고르기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('오늘로 가기'));
    await tester.pumpAndSettle();
    expect(find.text('12월 22일 화요일'), findsOneWidget);
  });

  // 화면이 넘치면 flutter_test가 오류로 잡는다.
  testWidgets('작은 화면, 큰 글자, 10명, 6주짜리 달에서도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final day = DateTime(2026, 8, 12);
    await _open(
      tester,
      size: const Size(360, 640),
      app: MaterialApp(
        home: HomeScreen(
          today: day,
          family: Family(
            id: 'f',
            name: '우리집',
            myId: '0',
            members: [
              for (var i = 0; i < 10; i++)
                Member(id: '$i', alias: '긴이름가족$i', colorIndex: i),
            ],
          ),
          phone: FakePhoneCalendar(),
          store: MemoryEventStore([
            for (var i = 0; i < 10; i++)
              CalendarEvent(
                id: '$i',
                ownerId: '$i',
                title: '아주 길어서 한 줄에 다 들어가지 않는 일정 이름 $i',
                start: day,
                end: day,
                sharedWith: const {'0'},
              ),
          ]),
        ),
      ),
    );
    await tester.tap(find.text('가족 일정'));
    await tester.pump();
    expect(monthCells(day).length, 42);
    await tester.tap(find.byTooltip('달 고르기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('다음 달'));
    await tester.pump();
    expect(find.text('9월 1일 화요일'), findsOneWidget);
  });

  test('나에게 공유하지 않은 가족 일정은 이름을 켜도 나오지 않는다', () {
    final events = [
      CalendarEvent(
        id: 'a',
        ownerId: 'mom',
        title: '비공개',
        start: _today,
        end: _today,
      ),
      CalendarEvent(
        id: 'b',
        ownerId: 'mom',
        title: '아빠에게만',
        start: _today,
        end: _today,
        sharedWith: const {'dad'},
      ),
      CalendarEvent(
        id: 'c',
        ownerId: 'mom',
        title: '나에게',
        start: _today,
        end: _today,
        sharedWith: const {'me'},
      ),
    ];
    final shown = visibleEvents(
      events,
      myId: 'me',
      shownMemberIds: {'me', 'mom'},
    );
    expect(shown.map((e) => e.id), ['c']);
  });

  test('달력 칸은 일요일에 시작하고 그 달을 모두 덮는다', () {
    for (var m = 1; m <= 24; m++) {
      final month = DateTime(2026, m);
      final cells = monthCells(month);
      expect(cells.length % 7, 0);
      expect(cells.first.weekday, DateTime.sunday);
      expect(
        cells.where((d) => d.month == month.month).length,
        DateTime(month.year, month.month + 1, 0).day,
      );
    }
    expect(monthCells(DateTime(2026, 8)).length, 42);
  });
}
