import 'package:famo/event/event_form_sheet.dart';
import 'package:famo/main.dart';
import 'package:famo/models.dart';
import 'package:flutter/services.dart';
import 'package:famo/sample_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_phone_calendar.dart';
import 'support/memory_event_store.dart';

void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 홈에서 [day]일을 고르고 목록의 [meta] 일정을 연다.
Future<void> _openEvent(
  WidgetTester tester,
  int day,
  String meta, {
  bool family = false,
}) async {
  await tester.pumpWidget(
    FamoApp(
      family: sampleFamily,
      store: MemoryEventStore.sample(),
      phone: FakePhoneCalendar(),
      today: DateTime(2026, 12, 22),
    ),
  );
  if (family) await _tap(tester, find.text('가족 일정'));
  await _tap(tester, find.byKey(ValueKey(DateTime(2026, 12, day))));
  await _tap(tester, find.text(meta));
}

void main() {
  testWidgets('내 일정은 시간, 공유 대상, 버튼 세 개가 보인다', (tester) async {
    _size(tester, const Size(390, 844));
    await _openEvent(tester, 25, '18:00 · 나');
    expect(find.text('12월 25일 금요일 18:00~19:00'), findsOneWidget);
    expect(find.text('나의 일정'), findsOneWidget);
    expect(find.text('엄마, 아빠, 지우에게 보여요.'), findsOneWidget);
    for (final label in ['삭제', '수정', '글로 보내기']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('공유받은 일정은 수정만 되고 삭제와 공유 변경은 없다', (tester) async {
    _size(tester, const Size(390, 844));
    await _openEvent(tester, 23, '18:00 · 지우', family: true);
    expect(find.text('지우의 일정'), findsOneWidget);
    expect(find.text('삭제'), findsNothing);
    expect(find.text('함께 볼 가족'), findsNothing);

    await _tap(tester, find.text('수정'));
    expect(find.text('일정 수정'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '공연 보러 가기');
    await _tap(tester, find.widgetWithText(FilledButton, '저장'));
    // 달력 칸과 아래 목록 두 곳에 나온다.
    expect(find.text('공연 보러 가기'), findsNWidgets(2));
    expect(find.text('18:00 · 지우'), findsOneWidget);
    expect(find.text('공유됨'), findsOneWidget);
  });

  testWidgets('공유 대상은 누르는 즉시 바뀌고 닫아도 남는다', (tester) async {
    _size(tester, const Size(390, 844));
    await _openEvent(tester, 22, '10:00 · 나');
    await _tap(tester, find.byKey(const ValueKey('share-mom')));
    expect(find.text('엄마에게 보여요.'), findsOneWidget);
    await _tap(tester, find.byTooltip('닫기'));
    expect(find.text('공유됨'), findsOneWidget);

    await _tap(tester, find.text('10:00 · 나'));
    expect(find.text('엄마에게 보여요.'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('share-mom')));
    await _tap(tester, find.byTooltip('닫기'));
    expect(find.text('공유됨'), findsNothing);
  });

  testWidgets('공유를 바꾼 직후 수정해도 바꾼 공유가 유지된다', (tester) async {
    _size(tester, const Size(390, 844));
    await _openEvent(tester, 22, '10:00 · 나');
    await _tap(tester, find.byKey(const ValueKey('share-dad')));
    await _tap(tester, find.text('수정'));
    await _tap(tester, find.byIcon(Icons.calendar_today_outlined));
    await _tap(
      tester,
      find.descendant(of: find.byType(Dialog), matching: find.text('24')),
    );
    await _tap(tester, find.text('확인'));
    await _tap(tester, find.widgetWithText(FilledButton, '저장'));
    expect(find.text('12월 24일 목요일'), findsOneWidget);
    expect(find.text('10:00 · 나'), findsOneWidget);
    expect(find.text('공유됨'), findsOneWidget);
  });

  testWidgets('삭제는 한 번 더 묻고, 취소하면 남는다', (tester) async {
    _size(tester, const Size(390, 844));
    await _openEvent(tester, 25, '18:00 · 나');
    await _tap(tester, find.text('삭제'));
    expect(find.textContaining('엄마, 아빠, 지우에게도'), findsOneWidget);
    await _tap(tester, find.text('취소'));
    expect(find.text('나의 일정'), findsOneWidget);

    await _tap(tester, find.text('삭제'));
    await _tap(tester, find.text('삭제하기'));
    expect(find.text('일정을 삭제했어요'), findsOneWidget);
    expect(find.text('18:00 · 나'), findsNothing);
    expect(find.textContaining('일정이 없어요'), findsOneWidget);
  });

  testWidgets('글로 보내기는 일정 내용을 공유 창에 넘긴다', (tester) async {
    _size(tester, const Size(390, 844));
    Object? sent;
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      sent = call.arguments;
      return 'ok';
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await _openEvent(tester, 25, '18:00 · 나');
    await _tap(tester, find.text('글로 보내기'));
    expect((sent! as Map)['text'], '가족 저녁\n2026년 12월 25일 금요일 18:00~19:00');
  });

  testWidgets('장소와 메모를 적으면 상세와 보내는 글에 나온다', (tester) async {
    _size(tester, const Size(390, 844));
    await _openEvent(tester, 25, '18:00 · 나');
    expect(find.byIcon(Icons.place_outlined), findsNothing);
    await _tap(tester, find.text('수정'));
    await tester.enterText(find.byKey(const ValueKey('input-장소')), ' 한정식집 ');
    await tester.enterText(
      find.byKey(const ValueKey('input-메모')),
      '케이크 찾기\n7시까지',
    );
    await _tap(tester, find.widgetWithText(FilledButton, '저장'));
    await _tap(tester, find.text('18:00 · 나 · 한정식집'));
    expect(find.text('한정식집'), findsOneWidget);
    expect(find.text('케이크 찾기\n7시까지'), findsOneWidget);
  });

  test('보내는 글에는 적은 것만 넣는다', () {
    final event = CalendarEvent(
      id: '1',
      ownerId: 'me',
      title: '저녁',
      start: DateTime(2026, 12, 25, 18),
      end: DateTime(2026, 12, 25, 19),
    );
    const base = '저녁\n2026년 12월 25일 금요일 18:00~19:00';
    expect(event.shareText, base);
    expect(
      event.copyWith(place: '한정식집', memo: '케이크').shareText,
      '$base\n장소: 한정식집\n케이크',
    );
  });

  testWidgets('작은 화면, 큰 글자에서도 넘치지 않는다', (tester) async {
    _size(tester, const Size(360, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _openEvent(tester, 25, '18:00 · 나');
    await _tap(tester, find.text('삭제'));
    expect(find.text('일정을 삭제할까요?'), findsOneWidget);
  });

  testWidgets('여러 날짜리 종일 일정은 이름만 고쳐도 길이가 유지된다', (tester) async {
    _size(tester, const Size(390, 844));
    CalendarEvent? edited;
    final event = CalendarEvent(
      id: 'trip',
      ownerId: 'me',
      title: '여행',
      start: DateTime(2026, 12, 30),
      end: DateTime(2027, 1, 2),
      allDay: true,
      sharedWith: const {'mom'},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  edited = await showEditEventSheet(context, event),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('열기'));
    await tester.enterText(find.byType(TextField).first, '겨울 여행');
    await _tap(tester, find.byType(FilledButton));
    expect(edited!.title, '겨울 여행');
    expect(edited!.id, 'trip');
    expect(edited!.end, DateTime(2027, 1, 2));
    expect(edited!.sharedWith, {'mom'});
  });

  test('기간 문구', () {
    CalendarEvent e(DateTime start, DateTime end, {bool allDay = false}) =>
        CalendarEvent(
          id: '1',
          ownerId: 'me',
          title: 't',
          start: start,
          end: end,
          allDay: allDay,
        );
    final d31 = DateTime(2026, 12, 31);
    final d1 = DateTime(2027);
    expect(
      e(DateTime(2026, 12, 31, 23), DateTime(2027, 1, 1, 0, 30)).periodLabel,
      '12월 31일 목요일 23:00 ~ 1월 1일 금요일 00:30',
    );
    expect(e(d31, d31, allDay: true).periodLabel, '12월 31일 목요일 하루 종일');
    expect(e(d31, d1, allDay: true).periodLabel, '12월 31일 목요일 ~ 1월 1일 금요일');
  });
}
