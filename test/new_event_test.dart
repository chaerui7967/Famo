import 'package:famo/event/event_form_sheet.dart';
import 'package:famo/main.dart';
import 'package:famo/models.dart';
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

Future<void> _openFromHome(WidgetTester tester) async {
  _size(tester, const Size(390, 844));
  await tester.pumpWidget(
    FamoApp(
      family: sampleFamily,
      store: MemoryEventStore.sample(),
      phone: FakePhoneCalendar(),
      today: DateTime(2026, 12, 22),
    ),
  );
  await tester.tap(find.byTooltip('새 일정'));
  await tester.pumpAndSettle();
}

/// 창만 띄우고, 저장한 일정을 돌려주는 함수를 받는다.
Future<CalendarEvent? Function()> _openSheet(
  WidgetTester tester, {
  int family = 3,
}) async {
  CalendarEvent? saved;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => saved = await showNewEventSheet(
              context,
              date: DateTime(2026, 12, 31),
              myId: 'me',
              members: [
                const Member(id: 'me', alias: '나', colorIndex: 0),
                for (var i = 1; i <= family; i++)
                  Member(id: '$i', alias: '긴이름가족$i', colorIndex: i),
              ],
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
  return () => saved;
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 시간 선택 창을 숫자 입력으로 바꿔 시각을 넣는다.
Future<void> _enterTime(
  WidgetTester tester,
  Finder field,
  String hour,
  String minute,
) async {
  await _tapVisible(tester, field);
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final inputs = find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(inputs.at(0), hour);
  await tester.enterText(inputs.at(1), minute);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('저장하면 고른 날짜에 바로 보인다', (tester) async {
    await _openFromHome(tester);
    expect(find.text('12월 22일 화요일'), findsNWidgets(2));
    expect(find.text('아무도 고르지 않으면 나만 볼 수 있어요.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '  할머니 생신 식사 ');
    await _tapVisible(tester, find.widgetWithText(FilledButton, '저장'));
    expect(find.text('18:00 · 나'), findsOneWidget);
    expect(find.text('할머니 생신 식사'), findsOneWidget);
    expect(find.text('공유됨'), findsNothing);
    expect(find.text('일정을 저장했어요'), findsOneWidget);
  });

  testWidgets('가족을 고르면 공유 일정으로 저장된다', (tester) async {
    await _openFromHome(tester);
    await _tapVisible(tester, find.byKey(const ValueKey('share-mom')));
    await _tapVisible(tester, find.byKey(const ValueKey('share-dad')));
    expect(find.text('엄마, 아빠에게 보여요.'), findsOneWidget);
    await _tapVisible(tester, find.byKey(const ValueKey('share-dad')));
    expect(find.text('엄마에게 보여요.'), findsOneWidget);

    await _tapVisible(tester, find.text('저장하고 공유'));
    expect(find.text('엄마에게 공유했어요'), findsOneWidget);
    expect(find.text('공유됨'), findsOneWidget);
  });

  testWidgets('날짜를 고른 뒤 키보드가 다시 올라오지 않는다', (tester) async {
    await _openFromHome(tester);
    await tester.enterText(find.byType(TextField).first, '김장');
    expect(tester.testTextInput.isVisible, isTrue);
    await _tapVisible(tester, find.byIcon(Icons.calendar_today_outlined));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('김장'), findsOneWidget);
  });

  testWidgets('저장에 실패하면 저장했다고 하지 않고 알린다', (tester) async {
    _size(tester, const Size(390, 844));
    final store = MemoryEventStore.sample()..failWrites = true;
    await tester.pumpWidget(
      FamoApp(
        family: sampleFamily,
        store: store,
        phone: FakePhoneCalendar(),
        today: DateTime(2026, 12, 22),
      ),
    );
    await tester.tap(find.byTooltip('새 일정'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.widgetWithText(FilledButton, '저장'));
    expect(find.text('저장하지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
    expect(find.text('일정을 저장했어요'), findsNothing);
  });

  testWidgets('닫으면 저장하지 않는다', (tester) async {
    await _openFromHome(tester);
    await tester.enterText(find.byType(TextField).first, '버릴 일정');
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('버릴 일정'), findsNothing);
  });

  testWidgets('날짜 선택 창이 한국어로 열리고 고른 날짜가 반영된다', (tester) async {
    await _openFromHome(tester);
    await _tapVisible(tester, find.byIcon(Icons.calendar_today_outlined));
    expect(find.text('2026년 12월'), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('27')),
    );
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.text('12월 27일 일요일'), findsOneWidget);
  });

  testWidgets('종료는 시작 1시간 뒤이고, 시작을 옮기면 같이 움직인다', (tester) async {
    _size(tester, const Size(390, 844));
    final saved = await _openSheet(tester);
    await _enterTime(tester, find.text('18:00'), '23', '30');
    expect(find.text('종료 시간 (다음 날)'), findsOneWidget);
    await _tapVisible(tester, find.byType(FilledButton));
    expect(saved()!.start, DateTime(2026, 12, 31, 23, 30));
    expect(saved()!.end, DateTime(2027, 1, 1, 0, 30));
    expect(saved()!.title, '새 일정');
  });

  testWidgets('종료를 시작보다 이르게 고르면 다음 날로 본다', (tester) async {
    _size(tester, const Size(390, 844));
    final saved = await _openSheet(tester);
    await _enterTime(tester, find.text('19:00'), '9', '15');
    await _tapVisible(tester, find.byType(FilledButton));
    expect(saved()!.start, DateTime(2026, 12, 31, 18));
    expect(saved()!.end, DateTime(2027, 1, 1, 9, 15));
  });

  testWidgets('하루 종일이면 시간을 묻지 않고 날짜만 저장한다', (tester) async {
    _size(tester, const Size(390, 844));
    final saved = await _openSheet(tester);
    await _tapVisible(tester, find.text('하루 종일'));
    expect(find.text('시작 시간'), findsNothing);
    await _tapVisible(tester, find.byType(FilledButton));
    expect(saved()!.allDay, isTrue);
    expect(saved()!.start, DateTime(2026, 12, 31));
    expect(saved()!.end, DateTime(2026, 12, 31));
  });

  testWidgets('작은 화면, 큰 글자, 가족 9명, 키보드가 올라와도 저장할 수 있다', (tester) async {
    _size(tester, const Size(360, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final saved = await _openSheet(tester, family: 9);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.byKey(const ValueKey('share-9')));
    await _tapVisible(tester, find.byType(FilledButton));
    expect(saved()!.sharedWith, {'9'});
  });
}
