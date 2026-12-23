import 'dart:async';

import 'package:famo/data/family_server.dart';
import 'package:famo/event/event_form_sheet.dart';
import 'package:famo/main.dart';
import 'package:famo/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_family_server.dart';
import 'support/fake_phone_calendar.dart';
import 'support/memory_event_store.dart';

const _family = Family(
  id: 'f',
  name: '우리집',
  myId: 'm1',
  members: [Member(id: 'm1', alias: '나', name: '채리', colorIndex: 0)],
);
const _pause = Duration(milliseconds: 400);
final _field = find.byKey(const ValueKey('input-장소'));

void main() {
  late List<String> queries;
  late Map<String, Completer<List<Place>>> answers;
  CalendarEvent? saved;

  setUp(() {
    queries = [];
    answers = {};
    saved = null;
  });

  Future<List<Place>> search(String query) {
    queries.add(query);
    return (answers[query] = Completer()).future;
  }

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    double keyboard = 0,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => saved = await showNewEventSheet(
                context,
                date: DateTime(2026, 12, 25),
                myId: 'm1',
                members: _family.members,
                searchPlaces: search,
              ),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  Future<void> answer(
    WidgetTester tester,
    String query,
    List<Place> places,
  ) async {
    answers[query]!.complete(places);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('저장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
  }

  testWidgets('두 글자 이상 쓰고 멈췄을 때만 찾는다', (tester) async {
    await open(tester);
    await tester.enterText(_field, '한');
    await tester.pump(_pause * 2);
    expect(queries, isEmpty);

    await tester.enterText(_field, '한정');
    await tester.pump(_pause ~/ 2);
    await tester.enterText(_field, '한정식');
    await tester.pump(_pause ~/ 2);
    expect(queries, isEmpty);
    await tester.pump(_pause);
    expect(queries, ['한정식']);
  });

  testWidgets('추천을 누르면 이름과 주소가 들어가고 다시 찾지 않는다', (tester) async {
    await open(tester);
    await tester.enterText(_field, '한정식');
    await tester.pump(_pause);
    await answer(tester, '한정식', const [
      Place(name: '한정식집', address: '서울 1'),
      Place(name: '서울 2'),
    ]);
    expect(find.text('서울 2'), findsOneWidget);
    await tester.tap(find.text('한정식집'));
    await tester.pump(_pause * 2);
    await tester.pumpAndSettle();
    expect(find.text('서울 2'), findsNothing);
    expect(queries, hasLength(1));
    await save(tester);
    expect(saved!.place, '한정식집, 서울 1');
  });

  testWidgets('늦게 온 답은 새로 적은 글의 추천을 덮지 않는다', (tester) async {
    await open(tester);
    await tester.enterText(_field, '한정');
    await tester.pump(_pause);
    await tester.enterText(_field, '한정식');
    await tester.pump(_pause);
    await answer(tester, '한정식', const [Place(name: '새 답')]);
    await answer(tester, '한정', const [Place(name: '옛 답')]);
    expect(find.text('새 답'), findsOneWidget);
    expect(find.text('옛 답'), findsNothing);

    await tester.enterText(_field, '');
    await tester.pumpAndSettle();
    expect(find.text('새 답'), findsNothing);
  });

  testWidgets('찾지 못해도 적은 글로 저장된다', (tester) async {
    await open(tester);
    await tester.enterText(_field, '할머니 댁');
    await tester.pump(_pause);
    answers['할머니 댁']!.completeError(const FamilyException(FamilyError.offline));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await save(tester);
    expect(saved!.place, '할머니 댁');
  });

  testWidgets('답을 기다리다 창을 닫아도 된다', (tester) async {
    await open(tester);
    await tester.enterText(_field, '한정식');
    await tester.pump(_pause);
    await save(tester);
    expect(saved!.place, '한정식');
    await answer(tester, '한정식', const [Place(name: '한정식집')]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('다른 칸으로 가면 추천을 숨긴다', (tester) async {
    await open(tester);
    await tester.enterText(_field, '한정식');
    await tester.pump(_pause);
    await answer(tester, '한정식', const [Place(name: '한정식집')]);
    expect(find.text('한정식집'), findsOneWidget);
    await tester.showKeyboard(find.byKey(const ValueKey('input-메모')));
    await tester.pumpAndSettle();
    expect(find.text('한정식집'), findsNothing);
  });

  testWidgets('작은 화면, 큰 글씨, 키보드가 있어도 추천을 누를 수 있다', (tester) async {
    await open(
      tester,
      size: const Size(360, 640),
      textScale: 1.5,
      keyboard: 260,
    );
    await tester.enterText(_field, '한정식');
    await tester.pump(_pause);
    await answer(tester, '한정식', [
      for (var i = 1; i <= 5; i++)
        Place(
          name: '아주 긴 이름의 한정식집 전국 본점 $i',
          address: '서울특별시 강남구 테헤란로 $i, 지하 1층',
        ),
    ]);
    expect(tester.takeException(), isNull);
    final first = find.text('아주 긴 이름의 한정식집 전국 본점 1');
    // 키보드 위에 보인다.
    expect(tester.getRect(first).bottom, lessThan(640 - 260));
    expect(tester.getRect(_field).top, greaterThanOrEqualTo(0));
    await tester.tap(first);
    await tester.pumpAndSettle();
    await save(tester);
    expect(saved!.place, startsWith('아주 긴 이름의 한정식집 전국 본점 1, 서울'));
  });

  group('홈에서', () {
    Future<FakeFamilyServer> openNew(WidgetTester tester, Family family) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final server = FakeFamilyServer(family)
        ..places = const [Place(name: '한정식집')];
      await tester.pumpWidget(
        FamoApp(
          family: family,
          store: MemoryEventStore([]),
          phone: FakePhoneCalendar(),
          server: server,
          today: DateTime(2026, 12, 22),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('새 일정'));
      await tester.pumpAndSettle();
      await tester.enterText(_field, '한정식');
      await tester.pump(_pause);
      await tester.pumpAndSettle();
      return server;
    }

    testWidgets('가족이 있으면 서버로 찾는다', (tester) async {
      final server = await openNew(tester, _family);
      expect(server.calls, contains('places 한정식'));
      expect(find.text('한정식집'), findsOneWidget);
    });

    testWidgets('혼자 쓰면 서버를 부르지 않는다', (tester) async {
      final server = await openNew(tester, Family.solo);
      expect(server.calls.where((c) => c.startsWith('places')), isEmpty);
    });
  });
}
