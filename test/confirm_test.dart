import 'package:famo/main.dart';
import 'package:famo/models.dart';
import 'package:famo/sample_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_phone_calendar.dart';
import 'support/memory_event_store.dart';

Future<void> _open(
  WidgetTester tester,
  List<CalendarEvent> events, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    FamoApp(
      family: sampleFamily,
      store: MemoryEventStore(events),
      phone: FakePhoneCalendar(),
      today: DateTime(2026, 12, 22),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

CalendarEvent _event(
  String title,
  int day, {
  String owner = 'mom',
  Set<String> sharedWith = const {'me'},
  Set<String> requested = const {'me'},
  Set<String> confirmed = const {},
  Set<String> declined = const {},
}) => CalendarEvent(
  id: title,
  ownerId: owner,
  title: title,
  start: DateTime(2026, 12, day, 10),
  end: DateTime(2026, 12, day, 11),
  sharedWith: sharedWith,
  confirmRequested: requested,
  confirmed: confirmed,
  declined: declined,
);

void main() {
  testWidgets('확인할 일정을 가까운 순서로 하나씩 확인한다', (tester) async {
    await _open(tester, [
      _event('병원', 28),
      _event('김장', 26, owner: 'dad'),
      _event('지난 일', 20),
      _event('이미 확인', 27, confirmed: {'me'}),
      _event('요청 없음', 27, requested: {}),
    ]);
    await _tap(tester, find.text('확인할 일정 2개 · 아빠 · 김장'));
    expect(find.textContaining('아빠의 확인 요청이 있어요'), findsOneWidget);
    await _tap(tester, find.text('확인했어요'));
    // 이름을 꺼 뒀던 가족이어도 그 날짜와 일정이 보인다.
    expect(find.text('12월 26일 토요일'), findsOneWidget);
    expect(find.text('10:00 · 아빠'), findsOneWidget);
    expect(find.text('공유됨'), findsOneWidget);

    await _tap(tester, find.text('확인할 일정 1개 · 엄마 · 병원'));
    await _tap(tester, find.text('확인했어요'));
    expect(find.textContaining('확인할 일정'), findsNothing);

    await _tap(tester, find.text('10:00 · 엄마'));
    expect(find.text('확인했다고 답했어요'), findsOneWidget);
  });

  testWidgets('못 간다고 답하고, 나중에 바꿀 수 있다', (tester) async {
    await _open(tester, [_event('김장', 26)]);
    await _tap(tester, find.textContaining('확인할 일정 1개'));
    await _tap(tester, find.text('못 가요'));
    expect(find.text('가족에게 못 간다고 알려 줄게요'), findsOneWidget);
    expect(find.textContaining('확인할 일정'), findsNothing);

    await _tap(tester, find.text('못 가요'));
    expect(find.text('못 간다고 답했어요'), findsOneWidget);
    await _tap(tester, find.text('확인했어요로 바꾸기'));
    expect(find.text('공유됨'), findsOneWidget);
  });

  testWidgets('만든 사람은 누가 확인했는지 보고, 남은 가족에게 요청한다', (tester) async {
    await _open(tester, [
      _event(
        '가족 저녁',
        22,
        owner: 'me',
        sharedWith: {'mom', 'dad', 'jiwoo'},
        requested: {'mom', 'dad'},
        confirmed: {'mom'},
        declined: {'dad'},
      ),
    ]);
    await _tap(tester, find.text('못 가요 1'));
    expect(find.text('엄마 확인했어요'), findsOneWidget);
    expect(find.text('아빠 못 간대요'), findsOneWidget);
    await _tap(tester, find.text('지우에게도 확인 요청하기'));
    expect(find.text('지우에게 확인을 요청했어요'), findsOneWidget);
    expect(find.text('못 가요 1'), findsOneWidget);

    // 공유를 풀면 확인 목록에서도 빠진다.
    await _tap(tester, find.text('못 가요 1'));
    expect(find.text('지우 아직 답이 없어요'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('share-mom')));
    expect(find.text('엄마 확인했어요'), findsNothing);
  });

  testWidgets('새 일정을 공유하면서 확인을 요청한다', (tester) async {
    await _open(tester, []);
    await _tap(tester, find.byTooltip('새 일정'));
    expect(find.text('확인 요청'), findsNothing);
    await tester.enterText(find.byType(TextField).first, '할머니 생신');
    await _tap(tester, find.byKey(const ValueKey('share-mom')));
    await _tap(tester, find.text('확인 요청'));
    await _tap(tester, find.text('저장하고 공유'));
    expect(find.text('엄마에게 공유하고 확인을 요청했어요'), findsOneWidget);
    expect(find.text('확인 0/1'), findsOneWidget);
  });

  testWidgets('작은 화면, 큰 글자에서도 넘치지 않는다', (tester) async {
    await _open(
      tester,
      [_event('아주 길어서 한 줄에 다 들어가지 않는 일정 이름', 26)],
      size: const Size(360, 640),
      textScale: 1.5,
    );
    await _tap(tester, find.textContaining('확인할 일정 1개'));
    await _tap(tester, find.text('못 가요'));
    expect(find.textContaining('확인할 일정'), findsNothing);
    // 아래 안내가 사라진 뒤에 누른다.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    // 답을 바꾸는 줄도 넘치지 않아야 한다.
    await _tap(tester, find.text('못 가요'));
    expect(find.text('확인했어요로 바꾸기'), findsOneWidget);
  });

  testWidgets('작은 화면에서 답 상태가 길어도 넘치지 않는다', (tester) async {
    await _open(
      tester,
      [
        _event(
          '가족 저녁',
          22,
          owner: 'me',
          sharedWith: {'mom', 'dad'},
          requested: {'mom', 'dad'},
          confirmed: {'mom'},
          declined: {'dad'},
        ),
      ],
      size: const Size(360, 640),
      textScale: 1.5,
    );
    await _tap(tester, find.text('못 가요 1'));
    expect(find.text('아빠 못 간대요'), findsOneWidget);
  });
}
