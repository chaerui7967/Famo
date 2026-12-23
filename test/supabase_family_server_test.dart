import 'dart:convert';
import 'dart:io';

import 'package:famo/data/event_sync.dart';
import 'package:famo/data/family_server.dart';
import 'package:famo/data/supabase_family_server.dart';
import 'package:famo/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 실제 서버 대신 HTTP 요청만 흉내 낸다. 표와 권한은 supabase/tests에서 본다.
void main() {
  late List<String> requests;
  late http.Response Function(http.Request request) rpc;

  http.Response json(Object? body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  http.Response dbError(String message, [String code = 'P0001']) =>
      json({'message': message, 'code': code}, 400);

  SupabaseFamilyServer open({bool offline = false}) {
    Future<http.Response> answer(http.Request request) async {
      if (offline) throw http.ClientException('no network');
      final path = request.url.path;
      requests.add('$path ${request.body}');
      if (path == '/auth/v1/signup') {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        String part(Object o) =>
            base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
        return json({
          'access_token':
              '${part({'alg': 'HS256'})}.${part({'exp': now + 3600, 'sub': 'u1'})}.c2ln',
          'token_type': 'bearer',
          'expires_in': 3600,
          'refresh_token': 'r',
          'user': {
            'id': 'u1',
            'aud': 'authenticated',
            'created_at': '2026-12-23T00:00:00Z',
            'app_metadata': <String, Object>{},
            'user_metadata': <String, Object>{},
            'is_anonymous': true,
          },
        });
      }
      if (path.startsWith('/rest/v1/rpc/') || path.startsWith('/functions/')) {
        return rpc(request);
      }
      return switch (path) {
        '/rest/v1/member_logins' => json([
          {'member_id': 'm2'},
        ]),
        '/rest/v1/families' => json({'id': 'f', 'name': '우리집'}),
        '/rest/v1/members' => json([
          {
            'id': 'm3',
            'display_name': '아빠',
            'role': 'member',
            'color_index': 2,
          },
          {'id': 'm1', 'display_name': '엄마', 'role': 'owner', 'color_index': 0},
          {
            'id': 'm2',
            'display_name': '채리',
            'role': 'member',
            'color_index': 1,
          },
        ]),
        _ => json({'message': 'unexpected $path'}, 404),
      };
    }

    final client = SupabaseClient(
      'http://famo.test',
      'key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        final response = await answer(request);
        // 실제 응답처럼 어떤 요청의 답인지 넣는다.
        return http.Response.bytes(
          response.bodyBytes,
          response.statusCode,
          headers: response.headers,
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    return SupabaseFamilyServer(client);
  }

  Matcher fails(FamilyError error) =>
      throwsA(isA<FamilyException>().having((e) => e.error, 'error', error));

  setUp(() {
    requests = [];
    rpc = (_) => json('m2');
  });

  test('로그인한 적이 없으면 서버에 묻지 않는다', () async {
    await expectLater(open().fetch(), fails(FamilyError.signedOut));
    expect(requests, isEmpty);
  });

  test('나가기, 내보내기, 없애기는 서버 함수를 부른다', () async {
    rpc = (_) => http.Response('', 204);
    final server = open();
    await server.leave();
    await server.removeMember('m3');
    await server.deleteFamily();
    expect(requests.map((r) => r.split('/').last.trim()), [
      startsWith('leave_family'),
      'remove_member {"member":"m3"}',
      startsWith('delete_family'),
    ]);
    rpc = (_) => dbError('not_allowed');
    await expectLater(server.leave(), fails(FamilyError.notAllowed));
  });

  test('들어갈 때 익명으로 로그인하고, 나를 맨 앞에 둔다', () async {
    final family = await open().join('ABCDE23456', myName: '채리');
    expect(requests.first, startsWith('/auth/v1/signup'));
    expect(
      requests[1],
      '/rest/v1/rpc/join_family {"code":"ABCDE23456","display_name":"채리"}',
    );
    expect((family.name, family.myId), ('우리집', 'm2'));
    expect(family.members.map((m) => (m.alias, m.name, m.isOwner)), [
      ('나', '채리', false),
      ('엄마', '엄마', true),
      ('아빠', '아빠', false),
    ]);
  });

  test('이미 들어간 가족이 있으면 그대로 이어간다', () async {
    rpc = (_) => dbError('already_joined');
    final family = await open().create(familyName: '우리집', myName: '채리');
    expect(family.myId, 'm2');
  });

  test('코드를 만든다', () async {
    rpc = (_) => json('ABCDE-23456');
    final server = open();
    expect(await server.createInvite(), 'ABCDE-23456');
    await server.createReconnectCode('m1');
    expect(requests.last, '/rest/v1/rpc/create_reconnect_code {"member":"m1"}');
  });

  test('서버 오류를 알아볼 수 있는 오류로 바꾼다', () async {
    final server = open();
    for (final (message, code, error) in [
      ('invalid_code', 'P0001', FamilyError.invalidCode),
      ('family_full', 'P0001', FamilyError.familyFull),
      ('not_allowed', 'P0001', FamilyError.notAllowed),
      ('null value in column', '23502', FamilyError.nameRequired),
      ('뜻밖의 오류', 'XX000', FamilyError.unknown),
    ]) {
      rpc = (_) => dbError(message, code);
      await expectLater(server.join('ABCDE23456'), fails(error));
    }
    await expectLater(
      open(offline: true).join('ABCDE23456'),
      fails(FamilyError.offline),
    );
  });

  test('휴대폰을 등록하고 가족에게 알린다', () async {
    rpc = (request) => request.url.path.startsWith('/functions/')
        ? json({'sent': 1, 'left': 1})
        : http.Response('', 204);
    final server = open();
    await server.registerPushToken('fid');
    expect(requests.last, '/rest/v1/rpc/register_push_token {"token":"fid"}');
    expect(await server.sendNotifications(), isFalse);
    expect(requests.last, startsWith('/functions/v1/send-notifications'));

    // 함수를 아직 배포하지 않은 서버다.
    rpc = (_) => json({'message': 'not found'}, 404);
    expect(await server.sendNotifications(), isTrue);
    rpc = (_) => json({'error': 'send_failed'}, 502);
    await expectLater(server.sendNotifications(), fails(FamilyError.unknown));
  });

  test('장소를 찾는다', () async {
    rpc = (_) => json({
      'places': [
        {'name': '한정식집', 'address': '서울 1'},
        {'name': '서울 2', 'address': ''},
      ],
    });
    final server = open();
    final places = await server.searchPlaces('한정식');
    expect(requests.last, '/functions/v1/search-places {"query":"한정식"}');
    expect(places.map((p) => p.text), ['한정식집, 서울 1', '서울 2']);

    rpc = (_) => json({'error': 'search_failed'}, 502);
    await expectLater(server.searchPlaces('한정식'), fails(FamilyError.unknown));
    await expectLater(
      open(offline: true).searchPlaces('한정식'),
      fails(FamilyError.offline),
    );
  });

  // supabase/tests도 같은 파일로 진짜 SQL을 확인한다. 한쪽만 고치면 여기서 걸린다.
  group('동기화 모양', () {
    Object? fixture(String name) => jsonDecode(
      File('supabase/tests/fixtures/$name.json').readAsStringSync(),
    );
    const mom = '00000000-0000-4000-8000-000000000001';
    const dad = '00000000-0000-4000-8000-000000000002';
    final dentist = CalendarEvent(
      id: '00000000-0000-4000-8000-0000000000a1',
      ownerId: mom,
      title: '치과',
      start: DateTime.utc(2026, 12, 24, 10).toLocal(),
      end: DateTime.utc(2026, 12, 24, 11, 30).toLocal(),
      place: '2층',
      memo: '보험증',
      sharedWith: const {dad},
      confirmRequested: const {dad},
    );
    final trip = CalendarEvent(
      id: '00000000-0000-4000-8000-0000000000a2',
      ownerId: mom,
      title: '제주 여행',
      start: DateTime(2026, 12, 30),
      end: DateTime(2027, 1, 2),
      allDay: true,
      sharedWith: const {dad},
      imported: true,
      recurring: true,
    );
    final occurrence = DateTime.utc(2026, 12, 29, 15).toLocal();

    test('보내는 모양', () {
      expect([
        changeToJson(
          EventChange(
            event: dentist,
            revision: 1,
            requestConfirmation: const {dad},
          ),
        ),
        changeToJson(
          EventChange(
            event: trip,
            revision: 1,
            seriesId: '00000000-0000-4000-8000-0000000000b1',
            occurrenceStart: occurrence,
          ),
        ),
      ], fixture('sync_request'));
    });

    test('답은 이름으로 보낸다', () {
      Object? sent(EventAnswer answer) => changeToJson(
        EventChange(event: dentist, revision: 1, answer: answer),
      )['answer'];
      // 서버 함수 apply_change가 이 두 글자를 본다.
      expect(sent(EventAnswer.confirmed), 'confirmed');
      expect(sent(EventAnswer.declined), 'declined');
    });

    test('받는 모양', () async {
      rpc = (_) => json(fixture('sync_response'));
      final result = await open().syncEvents(const []);
      expect(result.myId, mom);
      expect(result.statuses.values, everyElement(ChangeStatus.saved));
      Object fields(CalendarEvent e) => (
        (e.id, e.ownerId, e.title, e.place, e.memo),
        (e.start, e.end, e.allDay, e.imported, e.recurring),
        (e.sharedWith.single, e.confirmRequested.length, e.confirmed.length),
      );
      expect(result.events.map((e) => fields(e.event)), [
        fields(dentist),
        fields(trip),
      ]);
      expect(result.events.last.occurrenceStart, occurrence);
    });

    test('서버 제한보다 긴 글은 이모지를 쪼개지 않고 자른다', () {
      final sent = changeToJson(
        EventChange(event: dentist.copyWith(title: '🎂' * 201), revision: 1),
      );
      expect(sent['title'], '🎂' * 200);
    });
  });
}
