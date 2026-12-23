import 'package:drift_flutter/drift_flutter.dart';
import 'package:famo/data/database.dart';
import 'package:famo/data/event_sync.dart';
import 'package:famo/data/family_server.dart';
import 'package:famo/data/phone_calendar.dart';
import 'package:famo/main.dart';
import 'package:famo/models.dart';
import 'package:famo/notifications/notifications.dart';
import 'package:famo/notifications/reminders.dart';
import 'package:famo/sample_data.dart';
import 'package:famo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 크롬에는 휴대폰 달력이 없어 가짜를 쓴다.
class PreviewPhone implements PhoneCalendar {
  var _status = PhonePermission.notAsked;
  @override
  Future<PhonePermission> permission() async => _status;
  @override
  Future<PhonePermission> requestPermission() async =>
      _status = PhonePermission.granted;
  @override
  Future<void> openSettings() async {}
  @override
  Future<List<PhoneCalendarInfo>> calendars() async => const [
    PhoneCalendarInfo(
      id: '1',
      name: '개인(가짜)',
      account: '휴대폰에 저장된 달력',
      color: 0xFF2F3FC4,
    ),
    PhoneCalendarInfo(
      id: '2',
      name: '회사(가짜)',
      account: '구글 me@example.com',
      color: 0xFF0B7068,
    ),
    PhoneCalendarInfo(
      id: '3',
      name: '생일(가짜)',
      account: '연락처',
      color: 0xFFB8285A,
      suggested: false,
    ),
  ];
  @override
  Future<List<PhoneEvent>> events(DateTime from, DateTime to) async => [
    PhoneEvent(
      calendarId: '1',
      eventId: 'trip',
      title: '제주 여행',
      start: DateTime(2026, 12, 28),
      end: DateTime(2026, 12, 30),
      allDay: true,
      place: '제주',
      memo: '렌터카 예약 확인',
    ),
    PhoneEvent(
      calendarId: '1',
      eventId: 'hair',
      title: '미용실',
      start: DateTime(2026, 12, 24, 15),
      end: DateTime(2026, 12, 24, 16),
    ),
    for (final d in [3, 10, 17, 24, 31])
      PhoneEvent(
        calendarId: '2',
        eventId: 'weekly',
        title: '주간 보고',
        start: DateTime(2026, 12, d, 9),
        end: DateTime(2026, 12, d, 10),
        recurring: true,
      ),
    PhoneEvent(
      calendarId: '3',
      eventId: 'bd',
      title: '민수 생일',
      start: DateTime(2026, 12, 27),
      end: DateTime(2026, 12, 27),
      allDay: true,
    ),
  ];
}

/// 서버 흉내. 아무 코드 10자리로 들어가면 예시 가족이 되고, AAAAA-AAAAA는 틀린 코드다.
class PreviewServer implements FamilyServer {
  PreviewServer(this.store, this.family);

  final AppDatabase store;
  Family? family;
  int _syncs = 0;

  Future<void> _wait() => Future.delayed(const Duration(milliseconds: 600));

  @override
  Future<Family?> fetch() async => family;

  @override
  Future<Family> create({
    required String familyName,
    required String myName,
  }) async {
    await _wait();
    return family = Family(
      id: 'preview',
      name: familyName,
      myId: 'me',
      members: [
        Member(
          id: 'me',
          alias: '나',
          name: myName,
          colorIndex: 0,
          isOwner: true,
        ),
      ],
    );
  }

  @override
  Future<Family> join(String code, {String? myName}) async {
    await _wait();
    if (code.toUpperCase() == 'AAAAAAAAAA') {
      throw const FamilyException(FamilyError.invalidCode);
    }
    for (final event in sampleEvents) {
      await store.saveEvent(event);
    }
    return family = sampleFamily;
  }

  @override
  Future<String> createInvite() async {
    await _wait();
    return 'FAMXY-23456';
  }

  @override
  Future<String> createReconnectCode(String memberId) async {
    await _wait();
    return 'RECNN-34567';
  }

  @override
  Future<void> registerPushToken(String token) async {}
  @override
  Future<bool> sendNotifications() async => true;

  /// 지어낸 장소다. 실제 앱은 전국 주소, 식당, 카페에서 찾는다.
  @override
  Future<List<Place>> searchPlaces(String query) async {
    await _wait();
    const places = [
      Place(name: '한정식 예시점', address: '서울특별시 강남구 예시로 12'),
      Place(name: '한정식 견본', address: '경기도 성남시 분당구 견본로 34, 2층'),
      Place(name: '한마음치과빌딩', address: '서울특별시 송파구 보기로 56'),
      Place(name: '카페 한낮', address: '서울특별시 마포구 예시로 7'),
    ];
    return [
      for (final p in places)
        if (query.split(' ').every(p.text.contains)) p,
    ];
  }

  /// 내가 요청하면 다음 동기화부터 가족이 한 명씩 답한 것으로 한다.
  /// 지우는 못 간다고 답한다.
  CalendarEvent _answerOneMore(CalendarEvent e, List<EventChange> changes) {
    final waiting = e.confirmRequested
        .difference(e.confirmed)
        .difference(e.declined);
    if (waiting.isEmpty || changes.any((c) => c.event.id == e.id)) return e;
    final who = waiting.first;
    return who == 'jiwoo'
        ? e.copyWith(declined: {...e.declined, who})
        : e.copyWith(confirmed: {...e.confirmed, who});
  }

  /// 저장소에 있는 것을 서버 목록인 것처럼 돌려준다.
  /// 예시 가족이면 두 번째부터 엄마가 새로 공유한 일정이 하나 더 온다.
  @override
  Future<SyncResult> syncEvents(List<EventChange> changes) async {
    await _wait();
    final deleted = {
      for (final c in changes)
        if (c.deleted) c.event.id,
    };
    final events = await store.watchEvents().first;
    return SyncResult(
      myId: 'me',
      statuses: {
        for (final c in changes)
          c.event.id: c.deleted ? ChangeStatus.removed : ChangeStatus.saved,
      },
      events: [
        for (final e in events)
          if (!deleted.contains(e.id))
            ServerEvent(e.ownerId == 'me' ? _answerOneMore(e, changes) : e),
        if (family == sampleFamily &&
            ++_syncs > 1 &&
            !events.any((e) => e.id == 'preview-mom'))
          ServerEvent(
            CalendarEvent(
              id: 'preview-mom',
              ownerId: 'mom',
              title: '김장 도와주기',
              start: DateTime(2026, 12, 26, 11),
              end: DateTime(2026, 12, 26, 15),
              memo: '방금 엄마가 공유한 것처럼 보이는 예시',
              sharedWith: const {'me'},
              confirmRequested: const {'me'},
            ),
          ),
      ],
    );
  }
}

/// 크롬에서는 고르는 화면만 보인다. 실제로 울리지는 않는다.
class PreviewNotifications implements Notifications {
  @override
  Stream<String> get opened => const Stream.empty();
  @override
  Stream<void> get received => const Stream.empty();
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> schedule(List<Reminder> reminders) async {}
  @override
  Future<String?> pushToken() async => null;
}

/// 앱 글꼴은 패키지 이름이 붙어 들어오므로 앱이 쓰는 이름으로 다시 등록한다.
Future<void> _loadFonts() {
  final loader = FontLoader(famoFont);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(
      rootBundle.load('packages/famo/assets/fonts/IBMPlexSansKR-$weight.ttf'),
    );
  }
  return loader.load();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _loadFonts();
  final store = AppDatabase(
    executor: driftDatabase(
      name: 'famo',
      // 두 파일은 pubspec.lock의 sqlite3, drift 버전과 같은 릴리스에서 받았다.
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    ),
  );
  final family = await loadFamily(store);
  runApp(
    FamoApp(
      phone: PreviewPhone(),
      notifications: PreviewNotifications(),
      store: store,
      family: family,
      server: PreviewServer(store, family.isSolo ? null : family),
    ),
  );
}
