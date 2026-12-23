import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../dates.dart';
import '../models.dart';
import 'event_sync.dart';
import 'family_server.dart';

/// supabase/migrations의 함수를 부른다.
class SupabaseFamilyServer implements FamilyServer {
  SupabaseFamilyServer(this._client);

  final SupabaseClient _client;

  @override
  Future<Family?> fetch() => _guard(() {
    // 로그인이 풀린 것을 가족에서 빠진 것으로 보면 받은 일정이 지워진다.
    if (_client.auth.currentUser == null) {
      throw const FamilyException(FamilyError.signedOut);
    }
    return _fetch();
  });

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
      // params를 빼면 본문으로 null이 간다.
      _guard(() => _client.rpc<String>('create_invite', params: const {}));

  @override
  Future<String> createReconnectCode(String memberId) => _guard(
    () => _client.rpc<String>(
      'create_reconnect_code',
      params: {'member': memberId},
    ),
  );

  @override
  Future<void> leave() => _guard(() => _client.rpc<void>('leave_family'));

  @override
  Future<void> removeMember(String memberId) => _guard(
    () => _client.rpc<void>('remove_member', params: {'member': memberId}),
  );

  @override
  Future<void> deleteFamily() =>
      _guard(() => _client.rpc<void>('delete_family'));

  @override
  Future<SyncResult> syncEvents(List<EventChange> changes) => _guard(
    () async => syncResultFromJson(
      await _client.rpc<Map<String, dynamic>>(
        'sync_events',
        params: {'changes': changes.map(changeToJson).toList()},
      ),
    ),
  );

  @override
  Future<void> registerPushToken(String token) => _guard(
    () => _client.rpc<void>('register_push_token', params: {'token': token}),
  );

  /// supabase/functions/send-notifications를 부른다.
  @override
  Future<bool> sendNotifications() => _guard(() async {
    try {
      final response = await _client.functions.invoke('send-notifications');
      return (response.data as Map<String, dynamic>)['left'] == 0;
    } on FunctionException catch (e) {
      // 알림을 켜지 않은 서버다. 다시 불러도 소용없다.
      if (e.status == 404) return true;
      rethrow;
    }
  });

  /// supabase/functions/search-places를 부른다.
  @override
  Future<List<Place>> searchPlaces(String query) => _guard(() async {
    final response = await _client.functions.invoke(
      'search-places',
      body: {'query': query},
    );
    final places = (response.data as Map<String, dynamic>)['places'] as List;
    return [
      for (final p in places.cast<Map<String, dynamic>>())
        Place(name: p['name'] as String, address: p['address'] as String),
    ];
  });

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
  // 서버 함수가 답은 했지만 실패했다. 닿지 못했으면 status가 0이다.
  FunctionException(status: != 0) => FamilyError.unknown,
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

// 아래 두 변환의 모양은 supabase/tests/fixtures가 기준이다. 앱과 서버 테스트가 같이 쓴다.

Map<String, Object?> changeToJson(EventChange change) {
  final e = change.event;
  return {
    'id': e.id,
    'owner_id': e.ownerId,
    'content_changed': change.contentChanged,
    'shares_changed': change.sharesChanged,
    'deleted': change.deleted,
    // 휴대폰 달력에서 온 글은 서버 제한보다 길 수 있다.
    'title': _cut(e.title, maxTitleLength),
    'place': _cut(e.place, maxPlaceLength),
    'memo': _cut(e.memo, maxMemoLength),
    'all_day': e.allDay,
    'start_at': e.allDay ? null : _utcText(e.start),
    'end_at': e.allDay ? null : _utcText(e.end),
    'start_date': e.allDay ? dateText(e.start) : null,
    'end_date': e.allDay ? dateText(e.end) : null,
    'imported': e.imported,
    'series_id': change.seriesId,
    'occurrence_start': switch (change.occurrenceStart) {
      final d? => _utcText(d),
      null => null,
    },
    'shared_with': e.sharedWith.toList()..sort(),
    'request_confirmation': change.requestConfirmation.toList()..sort(),
    'answer': change.answer?.name,
  };
}

SyncResult syncResultFromJson(Map<String, dynamic> json) => SyncResult(
  myId: json['member_id'] as String,
  statuses: {
    for (final MapEntry(:key, :value)
        in (json['statuses'] as Map<String, dynamic>).entries)
      key: ChangeStatus.values.byName(value as String),
  },
  events: [
    for (final e in (json['events'] as List).cast<Map<String, dynamic>>())
      _serverEvent(e),
  ],
);

ServerEvent _serverEvent(Map<String, dynamic> e) {
  final allDay = e['all_day'] as bool;
  final occurrence = e['occurrence_start'] as String?;
  // 날짜는 그대로, 시각은 이 휴대폰의 시간대로 바꿔 읽는다.
  DateTime read(String name) => allDay
      ? DateTime.parse(e['${name}_date'] as String)
      : DateTime.parse(e['${name}_at'] as String).toLocal();
  Set<String> ids(String name) => {...(e[name] as List).cast<String>()};
  return ServerEvent(
    CalendarEvent(
      id: e['id'] as String,
      ownerId: e['owner_id'] as String,
      title: e['title'] as String,
      start: read('start'),
      end: read('end'),
      allDay: allDay,
      place: e['place'] as String,
      memo: e['memo'] as String,
      sharedWith: ids('shared_with'),
      confirmRequested: ids('confirm_requested'),
      confirmed: ids('confirmed'),
      declined: ids('declined'),
      imported: e['imported'] as bool,
      recurring: occurrence != null,
    ),
    seriesId: e['series_id'] as String?,
    occurrenceStart: occurrence == null
        ? null
        : DateTime.parse(occurrence).toLocal(),
  );
}

String _utcText(DateTime d) => d.toUtc().toIso8601String();

/// Postgres처럼 글자(코드 포인트) 수로 자른다.
String _cut(String text, int max) =>
    text.length <= max ? text : String.fromCharCodes(text.runes.take(max));
