// 부른 사람이 남긴 가족 알림을 Firebase(FCM)로 보낸다. 앱이 일정을 동기화한 뒤에 부른다.
// 누구에게 무엇을 알릴지는 DB(take_notifications)가 정한다. 규칙은 docs/HANDOFF.md 14번.
// Supabase 화면에 파일 하나로 붙여 넣을 수 있게 다른 파일을 불러오지 않는다.

declare const Deno: { env: { get(name: string): string | undefined } };

type Item = {
  id: string;
  kind: 'shared' | 'confirm' | 'changed' | 'cancelled' | 'confirmed' | 'declined';
  actor: string;
  title: string;
  event_id: string;
  start_at: string | null;
  start_date: string | null;
  recurring: boolean;
  tokens: string[];
};
type Account = { project_id: string; client_email: string; private_key: string };

const timeoutMs = 8000;

const headlines: Record<Item['kind'], string> = {
  shared: '일정을 공유했어요',
  confirm: '확인을 요청했어요',
  changed: '일정을 수정했어요',
  cancelled: '일정을 삭제했어요',
  confirmed: '확인했어요',
  declined: '못 간대요',
};

export default {
  async fetch(request: Request): Promise<Response> {
    if (request.method !== 'POST') return failure(405, 'method_not_allowed');
    const actor = await memberOf(request);
    if (!actor) return failure(401, 'not_allowed');

    try {
      const account = JSON.parse(secret('FCM_SERVICE_ACCOUNT')) as Account;
      const accessToken = await signIn(account);
      const { batch, items } = await callDatabase('take_notifications', { actor });
      const sent: string[] = [];
      const dead: string[] = [];
      await Promise.all(
        (items as Item[]).map(async (item) => {
          const results = await Promise.all(
            item.tokens.map(async (token) => {
              const result = await push(account, accessToken, token, item);
              if (result === 'dead') dead.push(token);
              return result;
            }),
          );
          // 한 대라도 받았거나 받을 휴대폰이 없으면 끝난 것이다. 모두 실패했으면 남겨 두었다가 다시 보낸다.
          if (results.every((r) => r === 'dead') || results.includes('sent')) sent.push(item.id);
        }),
      );
      if (items.length > 0) {
        await callDatabase('finish_notifications', { batch, sent, dead_tokens: dead });
      }
      // 앱은 남은 것이 있으면 나중에 다시 부른다.
      return Response.json({ sent: sent.length, left: items.length - sent.length });
    } catch (error) {
      console.error(String(error));
      return failure(502, 'send_failed');
    }
  },
};

const failure = (status: number, error: string) => Response.json({ error }, { status });

function secret(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} 없음`);
  return value;
}

/** 부른 사람의 권한으로 자기 로그인을 읽는다. 가족이 아니면 null. */
async function memberOf(request: Request): Promise<string | null> {
  const response = await fetch(
    `${Deno.env.get('SUPABASE_URL')}/rest/v1/member_logins?select=member_id&limit=1`,
    {
      headers: {
        apikey: request.headers.get('apikey') ?? '',
        authorization: request.headers.get('authorization') ?? '',
      },
      signal: AbortSignal.timeout(timeoutMs),
    },
  ).catch(() => null);
  if (!response?.ok) return null;
  const rows = await response.json().catch(() => null);
  return Array.isArray(rows) ? (rows[0]?.member_id ?? null) : null;
}

/** 서버 권한으로 DB 함수를 부른다. 키는 Supabase가 넣어 준다. */
async function callDatabase(name: string, params: unknown) {
  const keys = Deno.env.get('SUPABASE_SECRET_KEYS');
  const key = (keys && JSON.parse(keys).default) || secret('SUPABASE_SERVICE_ROLE_KEY');
  const response = await fetch(`${secret('SUPABASE_URL')}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: key,
      'content-type': 'application/json',
      // 예전 방식 키(JWT)는 Authorization에도 넣어야 서버 권한이 된다.
      ...(key.startsWith('sb_') ? {} : { authorization: `Bearer ${key}` }),
    },
    body: JSON.stringify(params),
    signal: AbortSignal.timeout(timeoutMs),
  });
  if (!response.ok) throw new Error(`${name}: HTTP ${response.status}`);
  const text = await response.text();
  return text ? JSON.parse(text) : null;
}

let cached: { token: string; until: number } | null = null;

/** 서비스 계정으로 FCM을 부를 때 쓸 한 시간짜리 토큰을 받는다. */
async function signIn(account: Account): Promise<string> {
  if (cached && cached.until > Date.now()) return cached.token;
  const now = Math.floor(Date.now() / 1000);
  const unsigned = [
    { alg: 'RS256', typ: 'JWT' },
    {
      iss: account.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    },
  ]
    .map((part) => base64Url(new TextEncoder().encode(JSON.stringify(part))))
    .join('.');
  const der = Uint8Array.from(atob(account.private_key.replace(/-----[^-]+-----|\s/g, '')), (c) =>
    c.charCodeAt(0),
  );
  const algorithm = { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' };
  const key = await crypto.subtle.importKey('pkcs8', der, algorithm, false, ['sign']);
  const signature = await crypto.subtle.sign(
    algorithm.name,
    key,
    new TextEncoder().encode(unsigned),
  );
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${unsigned}.${base64Url(new Uint8Array(signature))}`,
    }),
    signal: AbortSignal.timeout(timeoutMs),
  });
  if (!response.ok) throw new Error(`구글 로그인: HTTP ${response.status}`);
  const { access_token, expires_in } = await response.json();
  // 쓰는 도중에 끝나지 않게 5분 일찍 새로 받는다.
  cached = { token: access_token, until: Date.now() + (expires_in - 300) * 1000 };
  return access_token;
}

function base64Url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
}

async function push(
  account: Account,
  accessToken: string,
  token: string,
  item: Item,
): Promise<'sent' | 'dead' | 'failed'> {
  const cancelled = item.kind === 'cancelled';
  try {
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${accessToken}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            // Firebase 설치 ID. 앱이 register_push_token으로 등록한 값이다.
            fid: token,
            notification: { title: `${item.actor} · ${headlines[item.kind]}`, body: summary(item) },
            // 지운 일정은 누르면 홈만 연다.
            data: cancelled ? {} : { event_id: item.event_id },
            android: {
              priority: 'HIGH',
              ttl: '86400s',
              // tag가 같으면 새 알림이 앞 알림을 바꾼다. 답은 사람마다 따로 쌓는다.
              notification: {
                channel_id: 'family',
                tag: ['confirmed', 'declined'].includes(item.kind)
                  ? `${item.event_id}/${item.actor}`
                  : item.event_id,
              },
            },
          },
        }),
        signal: AbortSignal.timeout(timeoutMs),
      },
    );
    if (response.ok) return 'sent';
    const body = await response.text();
    // 앱을 지웠거나 토큰이 바뀐 휴대폰이다.
    if (response.status === 404 && body.includes('UNREGISTERED')) return 'dead';
    console.error(`FCM: HTTP ${response.status}`);
  } catch (error) {
    console.error(`FCM: ${(error as Error).name}`);
  }
  return 'failed';
}

/** 예: 할머니 생신 · 12월 25일 금요일 18:00 */
function summary(item: Item): string {
  // 묶음 전체에 대한 알림이라 날짜가 없다.
  if (item.recurring && ['shared', 'changed', 'cancelled'].includes(item.kind))
    return `${item.title} · 반복 일정`;
  const day = { month: 'long', day: 'numeric', weekday: 'long' } as const;
  const when = item.start_at
    ? new Intl.DateTimeFormat('ko-KR', {
        ...day,
        hour: '2-digit',
        minute: '2-digit',
        hourCycle: 'h23',
        timeZone: 'Asia/Seoul',
      }).format(new Date(item.start_at))
    : new Intl.DateTimeFormat('ko-KR', { ...day, timeZone: 'UTC' }).format(
        new Date(`${item.start_date}T00:00:00Z`),
      );
  return `${item.title} · ${when}`;
}
