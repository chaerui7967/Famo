import 'package:famo/data/event_sync.dart';
import 'package:famo/data/family_server.dart';
import 'package:famo/models.dart';

class FakeFamilyServer implements FamilyServer {
  FakeFamilyServer([this.family]);

  Family? family;

  /// 정하면 다음 부름부터 모두 이 오류로 실패한다.
  FamilyError? error;
  final calls = <String>[];

  /// 동기화할 때 받을 가족 일정.
  List<CalendarEvent> events = [];

  /// 장소를 찾으면 받을 결과.
  List<Place> places = [];

  T _answer<T>(String call, T Function() value) {
    calls.add(call);
    if (error case final e?) throw FamilyException(e);
    return value();
  }

  @override
  Future<Family?> fetch() async => _answer('fetch', () => family);

  @override
  Future<Family> create({
    required String familyName,
    required String myName,
  }) async => _answer(
    'create $familyName $myName',
    () => family = Family(
      id: 'f',
      name: familyName,
      myId: 'm1',
      members: [
        Member(
          id: 'm1',
          alias: '나',
          name: myName,
          colorIndex: 0,
          isOwner: true,
        ),
      ],
    ),
  );

  @override
  Future<Family> join(String code, {String? myName}) async => _answer(
    'join $code $myName',
    () => family = Family(
      id: 'f',
      name: '우리집',
      myId: 'm2',
      members: [
        Member(id: 'm2', alias: '나', name: myName ?? '채리', colorIndex: 1),
        const Member(
          id: 'm1',
          alias: '엄마',
          name: '엄마',
          colorIndex: 0,
          isOwner: true,
        ),
      ],
    ),
  );

  @override
  Future<String> createInvite() async => _answer('invite', () => 'ABCDE-23456');

  @override
  Future<String> createReconnectCode(String memberId) async =>
      _answer('reconnect $memberId', () => 'FGHJK-34567');

  @override
  Future<void> leave() async => _answer('leave', () => family = null);

  @override
  Future<void> removeMember(String memberId) async => _answer(
    'remove $memberId',
    () => family = Family(
      id: family!.id,
      name: family!.name,
      myId: family!.myId,
      members: [
        for (final m in family!.members)
          if (m.id != memberId) m,
      ],
    ),
  );

  @override
  Future<void> deleteFamily() async => _answer('delete', () => family = null);

  @override
  Future<void> registerPushToken(String token) async =>
      _answer('register $token', () {});

  /// 끄면 보내지 못한 알림이 남는다.
  bool notifies = true;

  @override
  Future<bool> sendNotifications() async => _answer('notify', () => notifies);

  @override
  Future<List<Place>> searchPlaces(String query) async =>
      _answer('places $query', () => places);

  @override
  Future<SyncResult> syncEvents(List<EventChange> changes) async => _answer(
    'sync',
    () => SyncResult(
      myId: family!.myId,
      statuses: const {},
      events: events.map(ServerEvent.new).toList(),
    ),
  );
}
