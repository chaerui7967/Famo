// 알림 보내기 함수를 가짜 Supabase, 구글 응답으로 시험한다.
import assert from 'node:assert/strict';
import { createVerify, generateKeyPairSync } from 'node:crypto';
import { beforeEach, test } from 'node:test';

const { privateKey, publicKey } = generateKeyPairSync('rsa', {
  modulusLength: 2048,
  privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  publicKeyEncoding: { type: 'spki', format: 'pem' },
});
const secrets = {
  SUPABASE_URL: 'http://famo.test',
  SUPABASE_SECRET_KEYS: '{"default":"sb_secret_test"}',
  FCM_SERVICE_ACCOUNT: JSON.stringify({
    project_id: 'famo-test',
    client_email: 'push@famo-test',
    private_key: privateKey,
  }),
};
globalThis.Deno = { env: { get: (name) => secrets[name] } };
const { default: app } = await import('../functions/send-notifications/index.ts');

let calls, logs, member, items, fcm;

const item = (more) => ({
  id: 'n1',
  kind: 'shared',
  actor: '엄마',
  title: '할머니 생신',
  event_id: 'e1',
  start_at: '2026-12-25T09:00:00+00:00',
  start_date: null,
  recurring: false,
  tokens: ['phone-1'],
  ...more,
});

beforeEach(() => {
  calls = { google: [], fcm: [], db: [] };
  logs = [];
  console.error = (line) => logs.push(line);
  member = [{ member_id: 'mom' }];
  items = [item()];
  fcm = () => Response.json({ name: 'ok' });
  globalThis.fetch = async (input, init = {}) => {
    const url = new URL(input);
    if (url.pathname === '/rest/v1/member_logins') {
      assert.equal(init.headers.authorization, 'Bearer mom');
      return Response.json(member);
    }
    if (url.host === 'famo.test') {
      const name = url.pathname.split('/').pop();
      calls.db.push([name, JSON.parse(init.body), init.headers]);
      return name === 'take_notifications'
        ? Response.json({ batch: 'b1', items })
        : new Response(null, { status: 204 });
    }
    if (url.host === 'oauth2.googleapis.com') {
      calls.google.push(init.body);
      return Response.json({ access_token: 'google-token', expires_in: 3600 });
    }
    assert.equal(url.href, 'https://fcm.googleapis.com/v1/projects/famo-test/messages:send');
    assert.equal(init.headers.authorization, 'Bearer google-token');
    const { message } = JSON.parse(init.body);
    calls.fcm.push(message);
    return fcm(message.fid);
  };
});

async function send() {
  const response = await app.fetch(
    new Request('http://famo.test/functions/v1/send-notifications', {
      method: 'POST',
      headers: { apikey: 'public', authorization: 'Bearer mom' },
    }),
  );
  return { status: response.status, ...(await response.json()) };
}
const finished = () => calls.db.find(([name]) => name === 'finish_notifications')?.[1];

test('서비스 계정으로 로그인해 보내고 끝났다고 적는다', async () => {
  assert.deepEqual(await send(), { status: 200, sent: 1, left: 0 });

  const [header, claims, signature] = calls.google[0].get('assertion').split('.');
  assert.ok(
    createVerify('RSA-SHA256')
      .update(`${header}.${claims}`)
      .verify(publicKey, Buffer.from(signature, 'base64url')),
  );
  const { iss, scope } = JSON.parse(Buffer.from(claims, 'base64url'));
  assert.deepEqual([iss, scope], [
    'push@famo-test',
    'https://www.googleapis.com/auth/firebase.messaging',
  ]);

  assert.deepEqual(calls.fcm, [
    {
      fid: 'phone-1',
      notification: {
        title: '엄마 · 일정을 공유했어요',
        body: '할머니 생신 · 12월 25일 금요일 18:00',
      },
      data: { event_id: 'e1' },
      android: {
        priority: 'HIGH',
        ttl: '86400s',
        notification: { channel_id: 'family', tag: 'e1' },
      },
    },
  ]);
  const [name, params, headers] = calls.db[0];
  assert.deepEqual([name, params, headers.apikey], [
    'take_notifications',
    { actor: 'mom' },
    'sb_secret_test',
  ]);
  assert.deepEqual(finished(), { batch: 'b1', sent: ['n1'], dead_tokens: [] });

  // 한 시간 동안은 구글에 다시 로그인하지 않는다.
  await send();
  assert.equal(calls.google.length, 1);
});

test('종류마다 알맞은 글을 보낸다', async () => {
  items = [
    item({ kind: 'confirm', start_at: null, start_date: '2027-01-01' }),
    item({ kind: 'cancelled' }),
    item({ kind: 'declined', actor: '지우' }),
    item({ title: '주간 보고', recurring: true }),
    item({ title: '주간 보고', recurring: true, kind: 'confirm' }),
  ];
  await send();
  assert.deepEqual(
    calls.fcm.map((m) => [m.notification.title, m.notification.body, m.data.event_id]),
    [
      ['엄마 · 확인을 요청했어요', '할머니 생신 · 1월 1일 금요일', 'e1'],
      ['엄마 · 일정을 삭제했어요', '할머니 생신 · 12월 25일 금요일 18:00', undefined],
      ['지우 · 못 간대요', '할머니 생신 · 12월 25일 금요일 18:00', 'e1'],
      ['엄마 · 일정을 공유했어요', '주간 보고 · 반복 일정', 'e1'],
      ['엄마 · 확인을 요청했어요', '주간 보고 · 12월 25일 금요일 18:00', 'e1'],
    ],
  );
});

test('앱을 지운 휴대폰은 빼고, 잠깐 실패한 것은 남겨 둔다', async () => {
  items = [
    item({ id: 'gone', tokens: ['dead'] }),
    item({ id: 'both', tokens: ['dead2', 'phone-1'] }),
    item({ id: 'later', tokens: ['busy'] }),
    item({ id: 'crash', tokens: ['offline'] }),
    item({ id: 'none', tokens: [] }),
  ];
  fcm = (token) => {
    if (token.startsWith('dead')) {
      return Response.json({ error: { details: [{ errorCode: 'UNREGISTERED' }] } }, { status: 404 });
    }
    if (token === 'offline') throw new TypeError('fetch failed');
    return token === 'busy' ? new Response('', { status: 503 }) : Response.json({});
  };
  assert.deepEqual(await send(), { status: 200, sent: 3, left: 2 });
  const { sent, dead_tokens } = finished();
  assert.deepEqual(sent.sort(), ['both', 'gone', 'none']);
  assert.deepEqual(dead_tokens.sort(), ['dead', 'dead2']);
  assert.doesNotMatch(logs.join(), /할머니|busy|offline|google-token/);
});

test('가족이 아니면 아무것도 가져가지 않는다', async () => {
  member = [];
  assert.equal((await send()).status, 401);
  assert.equal(calls.db.length, 0);
});

test('Firebase 키가 없으면 알림을 가져가지 않고 남겨 둔다', async () => {
  const saved = secrets.FCM_SERVICE_ACCOUNT;
  delete secrets.FCM_SERVICE_ACCOUNT;
  assert.deepEqual(await send(), { status: 502, error: 'send_failed' });
  assert.equal(calls.db.length, 0);
  secrets.FCM_SERVICE_ACCOUNT = saved;
});
