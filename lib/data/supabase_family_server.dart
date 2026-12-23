import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import 'family_server.dart';

/// supabase/migrations의 함수를 부른다.
class SupabaseFamilyServer implements FamilyServer {
  SupabaseFamilyServer(this._client);

  final SupabaseClient _client;

  @override
  Future<Family?> fetch() => _guard(_fetch);

  Future<Family?> _fetch() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    // 행 권한 때문에 내 로그인, 내 가족, 우리 구성원만 돌아온다.
    final login = await _client
        .from('member_logins')
        .select('member_id')
        .eq('auth_user_id', user.id)
        .maybeSingle();
    if (login == null) return null;
    final family = await _client.from('families').select('id, name').single();
    final members = await _client
        .from('members')
        .select('id, display_name, role, color_index');
    return familyFromRows(login['member_id'] as String, family, members);
  }

  @override
  Future<Family> create({required String familyName, required String myName}) =>
      _enter('create_family', {
        'family_name': familyName,
        'display_name': myName,
      });

  @override
  Future<Family> join(String code, {String? myName}) =>
      _enter('join_family', {'code': code, 'display_name': myName});

  Future<Family> _enter(String function, Map<String, Object?> params) =>
      _guard(() async {
        if (_client.auth.currentSession == null) {
          await _client.auth.signInAnonymously();
        }
        try {
          await _client.rpc<Object?>(function, params: params);
        } on PostgrestException catch (e) {
          // 지난번에 성공했지만 답을 못 받은 경우다. 그대로 이어간다.
          if (e.message != 'already_joined') rethrow;
        }
        final family = await _fetch();
        if (family == null) throw const FamilyException(FamilyError.unknown);
        return family;
      });

  @override
  Future<String> createInvite() =>
      _guard(() => _client.rpc<String>('create_invite'));

  @override
  Future<String> createReconnectCode(String memberId) => _guard(
    () => _client.rpc<String>(
      'create_reconnect_code',
      params: {'member': memberId},
    ),
  );

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FamilyException {
      rethrow;
    } catch (error, stack) {
      debugPrint('가족 서버 오류: $error\n$stack');
      throw FamilyException(familyErrorOf(error));
    }
  }
}

FamilyError familyErrorOf(Object error) => switch (error) {
  PostgrestException(message: 'invalid_code') => FamilyError.invalidCode,
  PostgrestException(message: 'family_full') => FamilyError.familyFull,
  PostgrestException(message: 'not_allowed') => FamilyError.notAllowed,
  // 초대 코드를 이름 없이 쓰면 이름 칸이 비어 저장되지 않는다.
  PostgrestException(code: '23502') => FamilyError.nameRequired,
  PostgrestException() => FamilyError.unknown,
  AuthRetryableFetchException() => FamilyError.offline,
  AuthException() => FamilyError.unknown,
  // http 패키지의 ClientException과 SocketException. 플랫폼마다 종류가 다르다.
  Exception() => FamilyError.offline,
  _ => FamilyError.unknown,
};

Family familyFromRows(
  String myId,
  Map<String, dynamic> family,
  List<Map<String, dynamic>> members,
) => Family(
  id: family['id'] as String,
  name: family['name'] as String,
  myId: myId,
  members:
      [
        for (final m in members)
          Member(
            id: m['id'] as String,
            alias: m['id'] == myId ? '나' : m['display_name'] as String,
            name: m['display_name'] as String,
            colorIndex: m['color_index'] as int,
            isOwner: m['role'] == 'owner',
          ),
      ]..sort((a, b) {
        // 나를 맨 앞에, 나머지는 들어온 순서(색 번호)대로 둔다.
        if ((a.id == myId) != (b.id == myId)) return a.id == myId ? -1 : 1;
        return a.colorIndex.compareTo(b.colorIndex);
      }),
);
