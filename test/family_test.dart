import 'package:famo/data/family_server.dart';
import 'package:famo/main.dart';
import 'package:famo/models.dart';
import 'package:famo/sample_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_family_server.dart';
import 'support/fake_phone_calendar.dart';
import 'support/memory_event_store.dart';

final _today = DateTime(2026, 12, 22);

Future<MemoryEventStore> _open(
  WidgetTester tester, {
  FamilyServer? server,
  Family family = Family.solo,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final store = MemoryEventStore([
    CalendarEvent(
      id: 'mine',
      ownerId: family.myId,
      title: '치과',
      start: DateTime(2026, 12, 22, 10),
      end: DateTime(2026, 12, 22, 11),
    ),
  ]);
  await tester.pumpWidget(
    FamoApp(
      store: store,
      phone: FakePhoneCalendar(),
      server: server,
      family: family,
      today: _today,
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) =>
    tester.enterText(find.byKey(ValueKey('input-$label')), text);

void main() {
  testWidgets('가족을 만들면 쓰던 일정이 남고 바로 초대할 수 있다', (tester) async {
    final server = FakeFamilyServer();
    final store = await _open(tester, server: server);
    expect(find.text('가족 일정'), findsNothing);
    expect(find.text('치과'), findsWidgets);

    await _tap(tester, find.text('가족 추가'));
    await _tap(tester, find.text('가족 만들기'));
    await _tap(tester, find.text('만들기'));
    expect(find.text('가족 이름을 적어 주세요.'), findsOneWidget);
    await _type(tester, '가족 이름', ' 우리집 ');
    await _tap(tester, find.text('만들기'));
    expect(find.text('내 이름을 적어 주세요.'), findsOneWidget);
    await _type(tester, '가족에게 보일 내 이름', '채리');
    await _tap(tester, find.text('만들기'));

    expect(server.calls, contains('create 우리집 채리'));
    expect(store.family!.myId, 'm1');
    expect(find.text('채리 (나)'), findsOneWidget);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await _tap(tester, find.text('초대 코드 만들기'));
    expect(find.text('ABCDE-23456'), findsOneWidget);
    expect(find.textContaining('7일 안에 한 명만'), findsOneWidget);
    await _tap(tester, find.text('복사'));
    expect(copied, 'ABCDE-23456');
    expect(find.text('복사했어요'), findsOneWidget);

    await _tap(tester, find.byIcon(Icons.close));
    expect(find.text('가족 일정'), findsOneWidget);
    expect(find.text('치과'), findsWidgets);
  });

  testWidgets('초대 코드가 틀리면 알려주고, 맞으면 들어간다', (tester) async {
    final server = FakeFamilyServer();
    await _open(tester, server: server);
    await _tap(tester, find.text('가족 추가'));
    await _tap(tester, find.text('초대 코드로 들어가기'));
    await _type(tester, '초대 코드', 'abcde');
    await _type(tester, '가족에게 보일 내 이름', '채리');
    await _tap(tester, find.text('들어가기'));
    expect(find.text('코드 10자리를 모두 적어 주세요.'), findsOneWidget);

    await _type(tester, '초대 코드', 'abcde-23456');
    server.error = FamilyError.invalidCode;
    await _tap(tester, find.text('들어가기'));
    expect(find.text(FamilyError.invalidCode.message), findsOneWidget);

    server.error = null;
    await _tap(tester, find.text('들어가기'));
    expect(server.calls, contains('join abcde23456 채리'));
    expect(find.text('우리집 가족이 됐어요'), findsOneWidget);
    expect(find.text('엄마'), findsOneWidget);
    expect(find.text('내 일정만'), findsOneWidget);
  });

  testWidgets('휴대폰을 바꾸면 이름 없이 재연결 코드만 적는다', (tester) async {
    final server = FakeFamilyServer();
    await _open(tester, server: server);
    await _tap(tester, find.text('가족 추가'));
    await _tap(tester, find.text('휴대폰 다시 연결하기'));
    expect(find.text('가족에게 보일 내 이름'), findsNothing);
    await _type(tester, '재연결 코드', 'FGHJK-34567');
    await _tap(tester, find.text('들어가기'));
    expect(server.calls, contains('join FGHJK34567 null'));
    expect(find.text('우리집 가족이 됐어요'), findsOneWidget);
  });

  testWidgets('뒤로 가기는 첫 화면으로 돌아간 다음 창을 닫는다', (tester) async {
    await _open(tester, server: FakeFamilyServer());
    await _tap(tester, find.text('가족 추가'));
    await _tap(tester, find.text('가족 만들기'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('가족과 함께 쓰기'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('가족과 함께 쓰기'), findsNothing);
  });

  testWidgets('서버를 연결하지 않은 앱은 그렇다고 알려준다', (tester) async {
    await _open(tester);
    await _tap(tester, find.text('가족 추가'));
    expect(find.textContaining('아직 서버를 연결하지 않은'), findsOneWidget);
    expect(find.text('가족 만들기'), findsNothing);
  });

  testWidgets('만든 사람은 가족의 재연결 코드를 경고와 함께 만든다', (tester) async {
    final server = FakeFamilyServer(sampleFamily);
    await _open(tester, server: server, family: sampleFamily);
    await _tap(tester, find.byTooltip('가족 관리'));
    await _tap(tester, find.byKey(const ValueKey('reconnect-mom')));
    expect(server.calls.last, 'reconnect mom');
    expect(find.text('FGHJK-34567'), findsOneWidget);
    expect(find.textContaining('비공개 일정까지'), findsOneWidget);
  });

  testWidgets('초대받은 사람은 자기 재연결 코드만 만든다', (tester) async {
    final server = FakeFamilyServer();
    final family = await server.join('x', myName: '채리');
    await _open(tester, server: server, family: family);
    await _tap(tester, find.byTooltip('가족 관리'));
    expect(find.text('초대 코드 만들기'), findsNothing);
    expect(find.byKey(const ValueKey('reconnect-m2')), findsOneWidget);
    expect(find.byKey(const ValueKey('reconnect-m1')), findsNothing);
  });

  testWidgets('인터넷이 없으면 저장해 둔 가족을 보여주고, 관리 창을 열면 새 가족을 받는다', (tester) async {
    final server = FakeFamilyServer()..error = FamilyError.offline;
    final alone = Family(
      id: 'sample',
      name: '우리집',
      myId: 'me',
      members: [sampleFamily.members.first],
    );
    await _open(tester, server: server, family: alone);
    expect(find.text('가족 일정'), findsOneWidget);
    await _tap(tester, find.byTooltip('가족 관리'));
    await _tap(tester, find.text('초대 코드 만들기'));
    expect(find.text(FamilyError.offline.message), findsOneWidget);
    await _tap(tester, find.byIcon(Icons.close));

    server
      ..error = null
      ..family = sampleFamily;
    await _tap(tester, find.byTooltip('가족 관리'));
    expect(find.byKey(const ValueKey('reconnect-mom')), findsOneWidget);
  });

  testWidgets('작은 화면과 큰 글자에서도 넘치지 않는다', (tester) async {
    await _open(
      tester,
      server: FakeFamilyServer(),
      size: const Size(360, 640),
      textScale: 1.5,
    );
    await _tap(tester, find.text('가족 추가'));
    await _tap(tester, find.text('가족 만들기'));
    await _type(tester, '가족 이름', '우리집');
    await _type(tester, '가족에게 보일 내 이름', '채리');
    await _tap(tester, find.text('만들기'));
    await _tap(tester, find.text('초대 코드 만들기'));
    expect(find.text('ABCDE-23456'), findsOneWidget);
  });

  testWidgets('가족이 공유한 일정을 받고, 열어 두면 1분마다 다시 받는다', (tester) async {
    CalendarEvent fromMom(String id, String title) => CalendarEvent(
      id: id,
      ownerId: 'mom',
      title: title,
      start: DateTime(2026, 12, 22, 14),
      end: DateTime(2026, 12, 22, 15),
      sharedWith: const {'me'},
    );
    final server = FakeFamilyServer(sampleFamily)
      ..events = [fromMom('a', '김장')];
    await _open(tester, server: server, family: sampleFamily);
    await _tap(tester, find.text('엄마'));
    expect(find.text('김장'), findsWidgets);

    server.events = [fromMom('b', '병원')];
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('14:00 · 엄마'), findsNWidgets(2));
  });

  testWidgets('연결이 끊기면 알려주고, 다시 시도하면 사라진다', (tester) async {
    final server = FakeFamilyServer(sampleFamily)..error = FamilyError.offline;
    await _open(tester, server: server, family: sampleFamily);
    final note = find.textContaining('가족과 연결이 안 돼요');
    expect(note, findsOneWidget);
    await _tap(tester, note);
    expect(find.textContaining('아직 연결하지 못했어요'), findsOneWidget);

    server.error = null;
    await _tap(tester, note);
    expect(note, findsNothing);
    expect(find.text('가족 일정을 새로 받았어요'), findsOneWidget);
  });

  testWidgets('혼자 쓰는 동안에는 일정을 서버에 보내지 않는다', (tester) async {
    final server = FakeFamilyServer();
    await _open(tester, server: server);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(server.calls, isNot(contains('sync')));
  });

  CalendarEvent fromMom() => CalendarEvent(
    id: 'mom-1',
    ownerId: 'mom',
    title: '김장',
    start: DateTime(2026, 12, 22, 14),
    end: DateTime(2026, 12, 22, 15),
    sharedWith: const {'me'},
  );
  const asMember = Family(
    id: 'sample',
    name: '우리집',
    myId: 'me',
    members: [
      Member(id: 'me', alias: '나', name: '채리', colorIndex: 1),
      Member(id: 'mom', alias: '엄마', colorIndex: 0, isOwner: true),
    ],
  );

  testWidgets('가족에서 나가면 내 일정만 남고 혼자 쓰는 상태가 된다', (tester) async {
    final server = FakeFamilyServer(asMember)..events = [fromMom()];
    final store = await _open(tester, server: server, family: asMember);
    store.family = asMember;
    await _tap(tester, find.text('엄마'));
    expect(find.text('김장'), findsWidgets);

    await _tap(tester, find.byTooltip('가족 관리'));
    expect(find.byKey(const ValueKey('remove-mom')), findsNothing);
    await _tap(tester, find.text('가족 나가기'));
    await _tap(tester, find.text('취소'));
    expect(server.calls, isNot(contains('leave')));

    server.error = FamilyError.offline;
    await _tap(tester, find.text('가족 나가기'));
    await _tap(tester, find.text('나가기'));
    expect(find.text(FamilyError.offline.message), findsOneWidget);
    expect(store.family, isNotNull);

    server.error = null;
    await _tap(tester, find.text('가족 나가기'));
    await _tap(tester, find.text('나가기'));
    expect(server.calls, contains('leave'));
    expect(find.text('가족에서 나왔어요'), findsOneWidget);
    expect(store.family, isNull);
    expect(find.text('가족 추가'), findsOneWidget);
    expect(find.text('치과'), findsWidgets);
    expect(find.text('김장'), findsNothing);
  });

  testWidgets('만든 사람은 가족을 내보내고, 가족을 없앤다', (tester) async {
    final server = FakeFamilyServer(sampleFamily);
    final store = await _open(tester, server: server, family: sampleFamily);
    store.family = sampleFamily;
    await _tap(tester, find.byTooltip('가족 관리'));
    expect(find.byKey(const ValueKey('remove-me')), findsNothing);
    expect(find.text('가족 나가기'), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('remove-dad')));
    await _tap(tester, find.text('내보내기'));
    expect(server.calls, contains('remove dad'));
    expect(find.byKey(const ValueKey('remove-dad')), findsNothing);
    expect(find.byKey(const ValueKey('remove-mom')), findsOneWidget);

    await _tap(tester, find.text('가족 없애기'));
    await _tap(tester, find.text('없애기'));
    expect(server.calls, contains('delete'));
    expect(find.text('가족을 없앴어요'), findsOneWidget);
    expect(find.text('가족 추가'), findsOneWidget);
    expect(find.text('치과'), findsWidgets);
  });

  testWidgets('다른 휴대폰에서 끊기면 열어 둔 창을 닫은 뒤 혼자 쓰는 상태가 된다', (tester) async {
    final server = FakeFamilyServer(asMember)..events = [fromMom()];
    final store = await _open(tester, server: server, family: asMember);
    store.family = asMember;
    await _tap(tester, find.byTooltip('새 일정'));
    server.family = null;
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(store.family, isNotNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(store.family, isNull);
    expect(find.textContaining('가족 연결이 끊겼어요'), findsOneWidget);
    expect(find.text('가족 추가'), findsOneWidget);
    expect(find.text('치과'), findsWidgets);
  });

  testWidgets('로그인이 풀렸거나 인터넷이 없으면 가족과 일정을 지우지 않는다', (tester) async {
    for (final error in [FamilyError.signedOut, FamilyError.offline]) {
      final server = FakeFamilyServer()..error = error;
      final store = await _open(tester, server: server, family: asMember);
      store.family = asMember;
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(store.family, isNotNull);
      expect(find.text('가족 추가'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('작은 화면과 큰 글자에서도 가족 관리 창이 넘치지 않는다', (tester) async {
    await _open(
      tester,
      server: FakeFamilyServer(sampleFamily),
      family: sampleFamily,
      size: const Size(360, 640),
      textScale: 1.5,
    );
    await _tap(tester, find.byTooltip('가족 관리'));
    await _tap(tester, find.text('가족 없애기'));
    expect(find.text('가족을 없앨까요?'), findsOneWidget);
  });
}
