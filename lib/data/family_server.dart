import '../models.dart';
import 'event_sync.dart';

enum FamilyError {
  invalidCode('코드가 맞지 않거나 이미 썼거나 기한이 지났어요. 새 코드를 받아 주세요.'),
  nameRequired('처음 들어오는 초대 코드예요. 뒤로 가서 ‘초대 코드로 들어가기’를 눌러 주세요.'),
  familyFull('가족은 10명까지 함께할 수 있어요.'),
  signedOut('로그인이 풀렸어요. 재연결 코드로 다시 들어와 주세요.'),
  notAllowed('이 작업은 할 수 없어요.'),
  offline('서버에 연결하지 못했어요. 인터넷을 확인하고 다시 시도해 주세요.'),
  unknown('문제가 생겼어요. 잠시 뒤 다시 시도해 주세요.');

  const FamilyError(this.message);

  final String message;
}

class FamilyException implements Exception {
  const FamilyException(this.error);

  final FamilyError error;

  @override
  String toString() => 'FamilyException(${error.name})';
}

/// 가족을 만들고 초대하고, 일정을 주고받는 서버. 실패하면 [FamilyException]을 던진다.
abstract interface class FamilyServer {
  /// 지금 가족. 가족에서 빠졌으면 null, 로그인한 적이 없으면 [FamilyError.signedOut].
  Future<Family?> fetch();
  Future<Family> create({required String familyName, required String myName});

  /// 초대 코드면 [myName]이 필요하고, 재연결 코드면 필요 없다.
  Future<Family> join(String code, {String? myName});

  /// 7일 동안 한 번 쓸 수 있는 코드.
  Future<String> createInvite();

  /// 하루 동안 한 번 쓸 수 있는 코드.
  Future<String> createReconnectCode(String memberId);

  /// 가족에서 나간다. 가족을 만든 사람은 할 수 없다.
  Future<void> leave();

  /// 구성원을 내보낸다. 가족을 만든 사람만 한다.
  Future<void> removeMember(String memberId);

  /// 가족을 없앤다. 가족을 만든 사람만 한다.
  Future<void> deleteFamily();

  /// [changes]를 저장하고 지금 볼 수 있는 일정 전체를 받는다.
  Future<SyncResult> syncEvents(List<EventChange> changes);

  /// 이 휴대폰으로 가족 소식을 받게 등록한다.
  Future<void> registerPushToken(String token);

  /// 방금 바꾼 일정을 가족 휴대폰에 알린다. 남은 것이 있으면 false.
  Future<bool> sendNotifications();

  /// 이름이나 주소로 장소를 찾는다.
  Future<List<Place>> searchPlaces(String query);
}
