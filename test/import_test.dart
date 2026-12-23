import 'package:device_calendar_plus/device_calendar_plus.dart'
    show Event, EventAvailability, EventStatus;
import 'package:famo/data/calendar_sync.dart';
import 'package:famo/data/phone_calendar.dart';
import 'package:famo/main.dart';
import 'package:famo/sample_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_phone_calendar.dart';
import 'support/memory_event_store.dart';

final _today = DateTime(2026, 12, 22);

const _calendars = [
  PhoneCalendarInfo(id: '1', name: '개인', account: '휴대폰에 저장된 달력'),
  PhoneCalendarInfo(id: '2', name: '회사', account: '구글 a@b.c'),
  PhoneCalendarInfo(id: '3', name: '공휴일', account: '구글', suggested: false),
];

final _events = [
  PhoneEvent(
    calendarId: '1',
    eventId: 'trip',
    title: '제주 여행',
    start: DateTime(2026, 12, 21),
    end: DateTime(2026, 12, 23),
    allDay: true,
    place: '제주',
    memo: '우산 챙기기',
  ),
  PhoneEvent(
    calendarId: '2',
    eventId: 'weekly',
    title: '주간 회의',
    start: DateTime(2026, 12, 24, 9),
    end: DateTime(2026, 12, 24, 10),
    recurring: true,
  ),
];

FakePhoneCalendar _phone(PhonePermission status) => FakePhoneCalendar(
  status: status,
  calendarList: _calendars,
  eventList: _events,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  FakePhoneCalendar phone,
  MemoryEventStore store, {
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    FamoApp(family: sampleFamily, store: store, phone: phone, today: _today),
  );
  await tester.pump();
  await _tap(tester, find.byTooltip('휴대폰 달력 가져오기'));
}

void main() {
  testWidgets('버튼을 누를 때 권한을 묻고, 고른 달력만 가져온다', (tester) async {
    final phone = _phone(PhonePermission.notAsked);
    final store = MemoryEventStore([]);
    await _open(tester, phone, store);
    expect(phone.requests, 0);
    await _tap(tester, find.text('달력 불러오기'));
    expect(phone.requests, 1);
    expect(find.text('구글 a@b.c · 일정 1개'), findsOneWidget);
    // 읽기 전용 달력은 미리 고르지 않는다.
    expect(find.text('달력 2개 가져오기'), findsOneWidget);

    await _tap(tester, find.text('회사'));
    await _tap(tester, find.text('달력 1개 가져오기'));
    expect(find.text('달력 1개를 연결했어요'), findsOneWidget);
    expect(store.connected, {'1'});
    // 21~23일 사흘 모두와 22일 목록에 나온다.
    expect(find.text('제주 여행'), findsNWidgets(4));
    expect(find.text('하루 종일 · 나 · 제주'), findsOneWidget);
    expect(find.text('공유됨'), findsNothing);
    expect(find.text('주간 회의'), findsNothing);
  });

  testWidgets('가져온 일정은 공유와 글로 보내기만 된다', (tester) async {
    final phone = _phone(PhonePermission.granted);
    await _open(tester, phone, MemoryEventStore([]));
    await _tap(tester, find.text('달력 2개 가져오기'));
    await _tap(tester, find.text('하루 종일 · 나 · 제주'));
    expect(find.text('우산 챙기기'), findsOneWidget);
    expect(find.text('수정'), findsNothing);
    expect(find.text('삭제'), findsNothing);
    expect(find.text('글로 보내기'), findsOneWidget);
    expect(find.textContaining('모든 회차'), findsNothing);
    await _tap(tester, find.byTooltip('닫기'));

    await _tap(tester, find.byKey(ValueKey(DateTime(2026, 12, 24))));
    await _tap(tester, find.text('09:00 · 나'));
    expect(find.textContaining('모든 회차'), findsOneWidget);
  });

  testWidgets('권한을 거절하면 설정을 안내하고, 켜고 돌아오면 이어진다', (tester) async {
    final phone = _phone(PhonePermission.notAsked)
      ..afterRequest = PhonePermission.denied;
    await _open(tester, phone, MemoryEventStore.sample());
    await _tap(tester, find.text('달력 불러오기'));
    expect(find.textContaining('달력 권한이 꺼져 있어요'), findsOneWidget);
    await _tap(tester, find.text('설정 열기'));
    expect(phone.settingsOpened, 1);

    phone.status = PhonePermission.granted;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('달력 2개 가져오기'), findsOneWidget);
  });

  testWidgets('이미 연결한 달력은 체크돼 있고, 모두 풀 수 있다', (tester) async {
    final phone = _phone(PhonePermission.granted);
    final store = MemoryEventStore([])..connected = {'2'};
    await _open(tester, phone, store);
    expect(find.text('달력 1개 가져오기'), findsOneWidget);
    await _tap(tester, find.text('회사'));
    expect(find.textContaining('famo에서 사라지고'), findsOneWidget);
    await _tap(tester, find.text('연결 모두 풀기'));
    expect(store.connected, isEmpty);
    expect(find.text('연결한 달력이 없어요'), findsOneWidget);
  });

  testWidgets('읽기나 저장에 실패하면 알리고 다시 시도할 수 있다', (tester) async {
    final phone = _phone(PhonePermission.granted)..failReads = true;
    final store = MemoryEventStore([]);
    await _open(tester, phone, store);
    expect(find.text('휴대폰 달력을 읽지 못했어요.'), findsOneWidget);
    phone.failReads = false;
    await _tap(tester, find.text('다시 시도'));

    phone.failReads = true;
    await _tap(tester, find.text('달력 2개 가져오기'));
    expect(find.textContaining('가져오지 못했어요'), findsOneWidget);
    expect(store.connected, isEmpty);
    phone.failReads = false;
    await _tap(tester, find.text('달력 2개 가져오기'));
    expect(store.connected, {'1', '2'});
  });

  testWidgets('작은 화면, 큰 글자에서도 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(
      tester,
      _phone(PhonePermission.granted),
      MemoryEventStore([]),
      size: const Size(360, 640),
    );
    await _tap(tester, find.text('달력 2개 가져오기'));
  });

  testWidgets('앱을 다시 앞으로 가져오면 바뀐 일정을 읽고, 권한은 묻지 않는다', (tester) async {
    final phone = _phone(PhonePermission.granted);
    await _open(tester, phone, MemoryEventStore([]));
    await _tap(tester, find.text('달력 2개 가져오기'));
    phone.eventList = [];
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('제주 여행'), findsNothing);
    expect(phone.requests, 0);
  });

  test('가져오는 기간은 과거 3개월부터 앞으로 12개월', () {
    expect(CalendarSync.range(DateTime(2026, 12, 22, 15)), (
      DateTime(2026, 9, 22),
      DateTime(2027, 12, 22),
    ));
  });

  test('휴대폰 일정 변환: 종일의 끝 날짜와 빈 제목', () {
    Event event(DateTime start, DateTime end, {bool allDay = false}) => Event(
      eventId: 'e',
      instanceId: 'i',
      calendarId: '1',
      title: ' ',
      startDate: start,
      endDate: end,
      isAllDay: allDay,
      availability: EventAvailability.busy,
      status: EventStatus.none,
      isRecurring: false,
    );
    final trip = phoneEventFrom(
      event(DateTime(2026, 12, 21), DateTime(2026, 12, 24), allDay: true),
    );
    expect(
      (trip.start, trip.end),
      (DateTime(2026, 12, 21), DateTime(2026, 12, 23)),
    );
    expect(trip.title, '(제목 없음)');
    // 하루짜리인데 끝이 시작과 같게 오는 기기도 있다.
    final day = phoneEventFrom(
      event(DateTime(2026, 12, 21), DateTime(2026, 12, 21), allDay: true),
    );
    expect(day.end, DateTime(2026, 12, 21));
  });

  test('계정 문구', () {
    expect(accountLabel('LOCAL', 'My calendar'), '휴대폰에 저장된 달력');
    expect(accountLabel('com.google', 'a@b.c'), '구글 a@b.c');
    expect(accountLabel('com.osp.app.signin', '삼성 계정'), '삼성 계정');
    expect(accountLabel(null, null), '휴대폰 달력');
  });
}
