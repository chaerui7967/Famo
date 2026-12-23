// migrations/의 SQL을 이 PC 안의 Postgres(PGlite)에 올려 권한을 시험한다.
// Supabase가 미리 만들어 두는 역할과 auth.uid()만 흉내 낸다.
import { PGlite } from '@electric-sql/pglite';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { readFileSync, readdirSync } from 'node:fs';
import { afterEach, before, beforeEach, test } from 'node:test';

const migrations = new URL('../migrations/', import.meta.url);

let empty; // migrations까지 마친 DB. 테스트마다 복사해 쓴다.
let db;
let mom, dad, kid, stranger; // { login, id }

/** 그 사람의 휴대폰에서 실행한다. */
async function as(who, sql, params = []) {
  return db.transaction(async (tx) => {
    await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [who?.login ?? '']);
    await tx.exec(`set local role ${who ? 'authenticated' : 'anon'}`);
    const result = await tx.query(sql, params);
    return result.rows;
  });
}
const one = async (...args) => (await as(...args))[0];
const denied = (promise, pattern = /permission denied|row-level security|not_allowed/) =>
  assert.rejects(promise, pattern);

async function phone() {
  const login = randomUUID();
  await db.query('insert into auth.users (id) values ($1)', [login]);
  return { login };
}
async function createFamily(name) {
  const who = await phone();
  who.id = (await one(who, `select create_family('우리집', $1) id`, [name])).id;
  return who;
}
async function join(owner, name) {
  const { code } = await one(owner, 'select create_invite() code');
  const who = await phone();
  who.id = (await one(who, 'select join_family($1, $2) id', [code, name])).id;
  return who;
}
async function addEvent(owner, sharedWith = [], { title = '병원', imported = false } = {}) {
  const id = randomUUID();
  await as(
    owner,
    `insert into events (id, owner_id, title, all_day, start_at, end_at, imported)
     values ($1, $2, $3, false, '2026-12-24T10:00Z', '2026-12-24T11:00Z', $4)`,
    [id, owner.id, title, imported],
  );
  for (const m of sharedWith) {
    await as(owner, 'insert into event_shares (event_id, member_id) values ($1, $2)', [id, m.id]);
  }
  return id;
}
const titles = async (who) =>
  (await as(who, 'select title from events order by title')).map((r) => r.title);

before(async () => {
  const db = await PGlite.create();
  await db.exec(`
    create role anon; create role authenticated; create role service_role bypassrls;
    grant usage on schema public to anon, authenticated, service_role;
    create schema auth; grant usage on schema auth to anon, authenticated, service_role;
    create table auth.users (id uuid primary key);
    create function auth.uid() returns uuid language sql stable
      as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
    -- 예전 Supabase 프로젝트처럼 모두 열려 있는 기본값에서도 안전해야 한다.
    alter default privileges in schema public grant all on tables to anon, authenticated;
    alter default privileges in schema public grant execute on functions to anon, authenticated;
  `);
  for (const file of readdirSync(migrations).sort()) {
    await db.exec(readFileSync(new URL(file, migrations), 'utf8'));
  }
  empty = await db.dumpDataDir('none');
  await db.close();
});

beforeEach(async () => {
  db = await PGlite.create({ loadDataDir: empty });
  mom = await createFamily('엄마');
  dad = await join(mom, '아빠');
  kid = await join(mom, '지우');
  stranger = await createFamily('남');
});
afterEach(() => db.close());

test('공유하지 않은 일정은 가족에게도 보이지 않는다', async () => {
  await addEvent(mom, [], { title: '비밀' });
  await addEvent(mom, [dad], { title: '아빠에게만' });
  assert.deepEqual(await titles(mom), ['비밀', '아빠에게만']);
  assert.deepEqual(await titles(dad), ['아빠에게만']);
  assert.deepEqual(await titles(kid), []);
  assert.deepEqual(await titles(stranger), []);
  // 가족에 들어오지 않은 로그인
  assert.deepEqual(await titles(await phone()), []);
});

test('id를 알아도 일정과 공유 목록을 볼 수 없다', async () => {
  const id = await addEvent(mom, [dad]);
  assert.deepEqual(await as(kid, 'select * from events where id = $1', [id]), []);
  assert.deepEqual(await as(kid, 'select * from event_shares where event_id = $1', [id]), []);
  const secret = await addEvent(mom, [dad, kid]);
  const seen = await as(dad, 'select member_id from event_shares where event_id = $1', [secret]);
  assert.deepEqual(seen, [{ member_id: dad.id }]);
});

test('로그인하지 않으면 아무 표도 읽지 못하고 함수도 부르지 못한다', async () => {
  const tables = ['families', 'members', 'member_logins', 'invites', 'member_aliases', 'events', 'event_shares'];
  for (const t of tables) await denied(as(null, `select * from ${t}`));
  await denied(as(null, `select create_family('a', 'b')`));
  await denied(as(null, `select join_family('AAAAA-AAAAA', 'b')`));
});

test('모든 표에 RLS가 켜져 있다', async () => {
  const { rows } = await db.query(
    `select relname from pg_class where relnamespace = 'public'::regnamespace
     and relkind = 'r' and not relrowsecurity`,
  );
  assert.deepEqual(rows, []);
});

test('공유를 풀거나 지우면 상대에게 바로 사라진다', async () => {
  const id = await addEvent(mom, [dad, kid]);
  await as(mom, 'delete from event_shares where event_id = $1 and member_id = $2', [id, dad.id]);
  assert.deepEqual(await titles(dad), []);
  assert.deepEqual(await titles(kid), ['병원']);
  await as(mom, 'update events set deleted_at = now() where id = $1', [id]);
  assert.deepEqual(await titles(kid), []);
  // 만든 사람의 다른 휴대폰은 삭제 표시를 볼 수 있어야 한다.
  assert.ok((await one(mom, 'select deleted_at from events where id = $1', [id])).deleted_at);
});

test('공유받은 사람은 내용을 고칠 수 있지만 삭제와 공유 변경은 못 한다', async () => {
  const id = await addEvent(mom, [dad]);
  await as(dad, `update events set title = '치과', place = '2층', memo = '보험증' where id = $1`, [id]);
  const e = await one(mom, 'select title, updated_by from events where id = $1', [id]);
  assert.deepEqual(e, { title: '치과', updated_by: dad.id });

  await denied(as(dad, 'update events set deleted_at = now() where id = $1', [id]));
  // 조건이 없으면 조회 정책을 거치지 않으므로 트리거가 막아야 한다.
  await denied(as(dad, 'update events set deleted_at = now()'));
  await denied(as(dad, 'update events set owner_id = $2 where id = $1', [id, dad.id]));
  await denied(as(dad, 'update events set imported = true where id = $1', [id]));
  await denied(as(dad, 'delete from events where id = $1', [id]));
  await denied(as(dad, 'insert into event_shares (event_id, member_id) values ($1, $2)', [id, kid.id]));
  await as(dad, 'delete from event_shares where event_id = $1', [id]);
  assert.deepEqual(await titles(dad), ['치과']);
});

test('공유받지 않은 사람과 가져온 일정은 고칠 수 없다', async () => {
  const id = await addEvent(mom, [dad]);
  const imported = await addEvent(mom, [dad], { title: '회사 회의', imported: true });
  await as(kid, `update events set title = 'x' where id = $1`, [id]);
  await as(dad, `update events set title = 'x' where id = $1`, [imported]);
  assert.deepEqual(await titles(mom), ['병원', '회사 회의']);
});

test('남의 이름으로 일정을 만들거나 남의 일정을 덮어쓸 수 없다', async () => {
  await denied(addEvent({ ...dad, id: mom.id }));
  const id = await addEvent(mom);
  await denied(
    as(
      dad,
      `insert into events (id, owner_id, title, all_day, start_date, end_date)
       values ($1, $2, 'x', true, '2026-12-24', '2026-12-24')
       on conflict (id) do update set title = excluded.title`,
      [id, dad.id],
    ),
  );
  assert.deepEqual(await titles(mom), ['병원']);
});

test('지운 일정은 늦게 온 저장으로 되살아나지 않는다', async () => {
  const id = await addEvent(mom, [dad]);
  await as(mom, 'update events set deleted_at = now() where id = $1', [id]);
  await as(mom, 'update events set deleted_at = null where id = $1', [id]);
  assert.deepEqual(await titles(dad), []);
});

test('다른 가족이나 나 자신에게는 공유할 수 없다', async () => {
  await denied(addEvent(mom, [stranger]));
  await denied(addEvent(mom, [mom]));
});

test('다른 가족의 구성원과 이름은 보이지 않고, 내 이름만 바꾼다', async () => {
  const names = await as(dad, 'select display_name n from members order by color_index');
  assert.deepEqual(names.map((r) => r.n), ['엄마', '아빠', '지우']);
  assert.equal((await as(dad, 'select * from families')).length, 1);
  assert.equal((await as(dad, 'select * from member_logins')).length, 1);

  await as(dad, `update members set display_name = '아버지'`);
  const after = await as(mom, 'select display_name n from members order by color_index');
  assert.deepEqual(after.map((r) => r.n), ['엄마', '아버지', '지우']);
  await denied(as(dad, `update members set role = 'owner' where id = $1`, [dad.id]));
  await denied(as(dad, 'insert into member_logins values ($1, $2)', [stranger.login, mom.id]));
});

test('별칭은 붙인 사람에게만 보인다', async () => {
  const sql = 'insert into member_aliases values ($1, $2, $3)';
  await as(dad, sql, [dad.id, mom.id, '여보']);
  assert.equal((await as(dad, 'select * from member_aliases')).length, 1);
  assert.deepEqual(await as(mom, 'select * from member_aliases'), []);
  await denied(as(dad, sql, [mom.id, kid.id, 'x']));
  await denied(as(dad, sql, [dad.id, stranger.id, 'x']));
});

test('초대 코드는 한 번만, 만료 전까지만, 대소문자와 줄표에 상관없이 된다', async () => {
  const { code } = await one(mom, 'select create_invite() code');
  assert.match(code, /^[A-HJ-NP-Z2-9]{5}-[A-HJ-NP-Z2-9]{5}$/);
  await denied(as(mom, 'select * from invites'));

  const typed = ` ${code.toLowerCase().replace('-', ' ')} `;
  await as(await phone(), 'select join_family($1, $2)', [typed, '이모']);
  const again = await phone();
  await assert.rejects(as(again, 'select join_family($1, $2)', [code, 'x']), /invalid_code/);
  await assert.rejects(as(again, `select join_family('AAAAA-AAAAA', 'x')`), /invalid_code/);

  const { code: old } = await one(mom, 'select create_invite() code');
  await db.exec(`update invites set expires_at = now() - interval '1 second' where used_at is null`);
  await assert.rejects(as(again, 'select join_family($1, $2)', [old, 'x']), /invalid_code/);
  await assert.rejects(as(dad, 'select join_family($1, $2)', [old, 'x']), /already_joined/);
  await denied(as(dad, 'select create_invite()'));
});

test('이름 없이 초대 코드를 쓰면 실패하고 코드는 남는다', async () => {
  const { code } = await one(mom, 'select create_invite() code');
  const who = await phone();
  await assert.rejects(as(who, 'select join_family($1)', [code]));
  await assert.rejects(as(who, 'select join_family($1, $2)', [code, '  ']));
  await as(who, 'select join_family($1, $2)', [code, '이모']);
});

test('가족은 10명까지다', async () => {
  for (let i = 4; i <= 10; i++) await join(mom, `가족${i}`);
  await assert.rejects(join(mom, '열한째'), /family_full/);
  const { n } = await one(mom, 'select count(distinct color_index)::int n from members');
  assert.equal(n, 10);
});

test('재연결 코드로 새 휴대폰이 기존 구성원이 되고 비공개 일정도 보인다', async () => {
  await addEvent(dad, [], { title: '아빠 비밀' });
  const { code } = await one(dad, 'select create_reconnect_code($1) code', [dad.id]);
  const newPhone = await phone();
  const { id } = await one(newPhone, 'select join_family($1) id', [code]);
  assert.equal(id, dad.id);
  assert.deepEqual(await titles(newPhone), ['아빠 비밀']);
  assert.equal((await as(mom, 'select * from members')).length, 3);
});

test('다른 사람의 재연결 코드는 가족을 만든 사람만 만든다', async () => {
  await denied(as(dad, 'select create_reconnect_code($1)', [mom.id]));
  await denied(as(mom, 'select create_reconnect_code($1)', [stranger.id]));
  await as(mom, 'select create_reconnect_code($1)', [dad.id]);
});

test('확인 요청: 받은 본인만 확인하고, 만든 사람이 누가 했는지 본다', async () => {
  const id = await addEvent(mom, [dad, kid]);
  await as(mom, 'select request_confirmation($1, $2)', [id, [dad.id, kid.id]]);
  await as(dad, 'select answer_event($1, false)', [id]);
  const state = async () =>
    Object.fromEntries(
      (await as(mom, 'select member_id, confirm_requested_at r, confirmed_at c from event_shares')).map(
        (s) => [s.member_id, [!!s.r, !!s.c]],
      ),
    );
  assert.deepEqual(await state(), { [dad.id]: [true, true], [kid.id]: [true, false] });

  await denied(as(dad, 'select request_confirmation($1, $2)', [id, [kid.id]]));
  await denied(as(stranger, 'select answer_event($1, false)', [id]));
  await denied(as(dad, 'update event_shares set confirmed_at = now()'));
  await denied(
    as(mom, 'insert into event_shares (event_id, member_id, confirmed_at) values ($1, $2, now())', [
      await addEvent(mom),
      dad.id,
    ]),
  );

  // 제목만 바꾸면 그대로, 시각을 바꾸면 다시 확인받는다.
  await as(mom, `update events set title = '정기 검진' where id = $1`, [id]);
  assert.deepEqual((await state())[dad.id], [true, true]);
  await as(mom, `update events set end_at = '2026-12-24T12:00Z' where id = $1`, [id]);
  assert.deepEqual((await state())[dad.id], [true, false]);
});

test('종일 일정과 시각 일정을 섞어 저장할 수 없다', async () => {
  const insert = (cols, vals) =>
    as(mom, `insert into events (id, owner_id, title, ${cols}) values ($1, $2, 't', ${vals})`, [
      randomUUID(),
      mom.id,
    ]);
  await insert('all_day, start_date, end_date', `true, '2026-12-24', '2026-12-26'`);
  await assert.rejects(insert('all_day, start_date, end_date', `true, '2026-12-24', '2026-12-23'`));
  await assert.rejects(insert('all_day, start_date, end_date', `false, '2026-12-24', '2026-12-24'`));
  await assert.rejects(insert('all_day', 'true'));
});

// 동기화 ---------------------------------------------------------------------

const fixture = (name) =>
  readFileSync(new URL(`fixtures/${name}.json`, import.meta.url), 'utf8');
const sync = async (who, changes = []) =>
  (await one(who, 'select sync_events($1) r', [JSON.stringify(changes)])).r;
const change = (owner, sharedWith = [], more = {}) => ({
  id: randomUUID(),
  owner_id: owner.id,
  content_changed: true,
  shares_changed: true,
  deleted: false,
  title: '병원',
  place: '',
  memo: '',
  all_day: true,
  start_date: '2026-12-24',
  end_date: '2026-12-24',
  imported: false,
  shared_with: sharedWith.map((m) => m.id),
  ...more,
});
const statusOf = async (who, c) => (await sync(who, [c])).statuses[c.id];

test('앱이 보내는 모양을 저장하고, 앱이 읽는 모양으로 돌려준다', async () => {
  // 앱 쪽은 test/supabase_family_server_test.dart가 같은 파일로 확인한다.
  const real = (text) =>
    text
      .replaceAll('00000000-0000-4000-8000-000000000001', mom.id)
      .replaceAll('00000000-0000-4000-8000-000000000002', dad.id);
  const result = await sync(mom, JSON.parse(real(fixture('sync_request'))));
  assert.deepEqual(result, JSON.parse(real(fixture('sync_response'))));
});

test('동기화해도 나에게 공유된 일정만, 내 이름만 받는다', async () => {
  const both = change(mom, [dad, kid], { title: '함께' });
  await sync(mom, [both, change(mom, [kid], { title: '지우에게만' })]);
  const { member_id, events } = await sync(dad);
  assert.equal(member_id, dad.id);
  assert.deepEqual(events.map((e) => [e.title, e.shared_with]), [['함께', [dad.id]]]);
  assert.deepEqual((await sync(stranger)).events, []);
});

test('가족이 아닌 로그인은 빈 목록이 아니라 실패를 받는다', async () => {
  await denied(sync(await phone()));
  await denied(as(null, `select sync_events('[]')`));
});

test('받은 사람은 내용만 고치고, 삭제와 공유 변경은 무시된다', async () => {
  const c = change(mom, [dad]);
  await sync(mom, [c]);
  const edited = { ...c, title: '치과', shared_with: [dad.id, kid.id] };
  assert.equal(await statusOf(dad, edited), 'saved');
  assert.deepEqual((await sync(mom)).events.map((e) => [e.title, e.shared_with]), [
    ['치과', [dad.id]],
  ]);
  await sync(dad, [{ ...c, deleted: true }]);
  assert.equal((await sync(mom)).events.length, 1);
  // 만든 사람인 척해도 남의 일정은 지워지지 않는다.
  await sync(dad, [{ ...c, owner_id: dad.id, deleted: true }]);
  await sync(dad, [{ ...c, owner_id: dad.id, imported: true, shared_with: [] }]);
  assert.deepEqual((await sync(mom)).events.map((e) => e.shared_with), [[dad.id]]);
});

test('공유만 바꾸면 가족이 고친 내용을 되돌리지 않고 확인 기록도 남는다', async () => {
  const c = change(mom, [dad]);
  await sync(mom, [c]);
  await as(dad, 'select answer_event($1, false)', [c.id]);
  await sync(dad, [{ ...c, title: '치과' }]);
  await sync(mom, [{ ...c, content_changed: false, shared_with: [dad.id, kid.id] }]);
  assert.deepEqual((await sync(kid)).events.map((e) => e.title), ['치과']);
  const [row] = await as(dad, 'select confirmed_at c from event_shares');
  assert.ok(row.c);
});

test('공유를 풀거나 지우면 상대 목록에서 빠지고, 늦은 수정은 gone이 된다', async () => {
  const c = change(mom, [dad, kid]);
  await sync(mom, [c]);
  await sync(mom, [{ ...c, content_changed: false, shared_with: [kid.id] }]);
  assert.deepEqual((await sync(dad)).events, []);
  assert.equal(await statusOf(dad, { ...c, title: 'x' }), 'gone');
  assert.equal(await statusOf(mom, { ...c, deleted: true }), 'removed');
  assert.deepEqual((await sync(kid)).events, []);
  assert.equal(await statusOf(kid, { ...c, title: 'x' }), 'gone');
  assert.equal((await db.query('select * from events')).rows.length, 0);
});

test('가져온 일정은 가족이 고칠 수 없고, 공유를 풀면 서버에서 지워진다', async () => {
  const c = change(mom, [dad], { imported: true });
  await sync(mom, [c]);
  assert.equal(await statusOf(dad, { ...c, title: 'x' }), 'gone');
  assert.equal(await statusOf(mom, { ...c, shared_with: [] }), 'removed');
  assert.equal((await db.query('select * from events')).rows.length, 0);
});

test('하나가 잘못돼도 나머지는 저장하고, 가족이 아닌 id는 버린다', async () => {
  const bad = change(mom, [dad], { title: '' });
  const good = change(mom, [dad, stranger, mom], { title: '좋은 일정' });
  const { statuses, events } = await sync(mom, [bad, good]);
  assert.deepEqual(statuses, { [bad.id]: 'failed', [good.id]: 'saved' });
  assert.deepEqual(events.map((e) => [e.title, e.shared_with]), [['좋은 일정', [dad.id]]]);
  // 남의 일정 id를 새 일정인 것처럼 보내도 덮어쓰지 못한다.
  assert.equal(await statusOf(stranger, change(stranger, [], { id: good.id })), 'failed');
  assert.equal((await sync(mom)).events[0].title, '좋은 일정');
});

test('확인 요청과 확인을 동기화로 주고받고, 받은 사람은 자기 것만 본다', async () => {
  const c = change(mom, [dad, kid]);
  await sync(mom, [{ ...c, request_confirmation: [dad.id, kid.id] }]);
  const mine = async (who) => {
    const [e] = (await sync(who)).events;
    return [e.confirm_requested, e.confirmed];
  };
  assert.deepEqual(await mine(dad), [[dad.id], []]);
  const seen = { ...c, content_changed: false, shares_changed: false, answer: 'confirmed' };
  assert.equal(await statusOf(dad, seen), 'saved');
  assert.deepEqual(await mine(dad), [[dad.id], [dad.id]]);
  assert.deepEqual(await mine(kid), [[kid.id], []]);
  assert.deepEqual((await mine(mom))[1], [dad.id]);
  // 공유받지 않은 사람의 확인과, 받은 사람이 보낸 요청은 통하지 않는다.
  assert.equal(await statusOf(stranger, seen), 'gone');
  const other = change(mom, [dad, kid]);
  await sync(mom, [other]);
  await sync(dad, [{ ...other, content_changed: false, request_confirmation: [kid.id] }]);
  assert.deepEqual((await sync(kid)).events.find((e) => e.id === other.id).confirm_requested, []);
});

test('바뀌기 전 시각을 보고 누른 확인은 인정하지 않는다', async () => {
  const c = change(mom, [dad]);
  await sync(mom, [{ ...c, request_confirmation: [dad.id] }]);
  await sync(mom, [{ ...c, end_date: '2026-12-25' }]);
  const seen = { ...c, content_changed: false, answer: 'confirmed' };
  assert.equal(await statusOf(dad, seen), 'saved');
  assert.deepEqual((await sync(dad)).events[0].confirmed, []);
  await sync(dad, [{ ...seen, end_date: '2026-12-25' }]);
  assert.deepEqual((await sync(dad)).events[0].confirmed, [dad.id]);
});

test('가져온 일정도 고치지는 못하지만 확인은 할 수 있다', async () => {
  const c = change(mom, [dad], { imported: true });
  await sync(mom, [{ ...c, request_confirmation: [dad.id] }]);
  await sync(dad, [{ ...c, content_changed: false, answer: 'confirmed' }]);
  assert.deepEqual((await sync(mom)).events[0].confirmed, [dad.id]);
});

test('못 간다고 답하고 바꿀 수 있고, 시각이 바뀌면 답이 지워진다', async () => {
  const c = change(mom, [dad, kid]);
  await sync(mom, [{ ...c, request_confirmation: [dad.id, kid.id] }]);
  const answer = (who, answer, more) =>
    sync(who, [{ ...c, content_changed: false, answer, ...more }]);
  const state = async () => {
    const [e] = (await sync(mom)).events;
    return [e.confirmed, e.declined];
  };
  await answer(dad, 'declined');
  await answer(kid, 'confirmed');
  assert.deepEqual(await state(), [[kid.id], [dad.id]]);
  // 다른 가족의 답은 받은 사람끼리 보이지 않는다.
  assert.deepEqual((await sync(kid)).events[0].declined, []);

  await answer(dad, 'confirmed');
  await answer(kid, 'declined');
  assert.deepEqual(await state(), [[dad.id], [kid.id]]);
  await sync(mom, [{ ...c, end_date: '2026-12-25' }]);
  assert.deepEqual(await state(), [[], []]);
  await denied(as(stranger, 'select answer_event($1, true)', [c.id]));
  await denied(as(dad, 'update event_shares set declined = true'));
});

// 알림 ----------------------------------------------------------------------

/** 가족 모두의 휴대폰을 알림 받을 곳으로 등록한다. */
async function registerPhones() {
  for (const [name, who] of Object.entries({ mom, dad, kid })) {
    await as(who, 'select register_push_token($1)', [`${name}-phone`]);
  }
}
/** 지난 날짜면 알리지 않으므로 먼 미래를 쓴다. */
const later = (owner, sharedWith, more) =>
  change(owner, sharedWith, { start_date: '2099-01-01', end_date: '2099-01-01', ...more });
async function server(sql, params) {
  return db.transaction(async (tx) => {
    await tx.exec('set local role service_role');
    return (await tx.query(sql, params)).rows[0]?.r;
  });
}
const take = (who) => server('select take_notifications($1) r', [who.id]);
const finish = (batch, sent, dead = []) =>
  server('select finish_notifications($1, $2, $3) r', [batch, sent, dead]);
/** who가 남긴 알림을 보낸 것으로 하고, [받는 휴대폰, 종류]만 돌려준다. */
async function sentBy(who) {
  const { batch, items } = await take(who);
  await finish(batch, items.map((i) => i.id));
  return items.map((i) => [i.tokens.join(), i.kind]).sort();
}

test('공유, 확인 요청, 수정, 답, 삭제를 상대에게만 알린다', async () => {
  await registerPhones();
  const plain = later(mom, [dad]);
  const asked = later(mom, [dad, kid], { request_confirmation: [kid.id] });
  await sync(mom, [plain, asked, later(mom, [])]);
  assert.deepEqual(await sentBy(mom), [
    ['dad-phone', 'shared'],
    ['dad-phone', 'shared'],
    ['kid-phone', 'confirm'],
  ]);

  await sync(kid, [{ ...asked, answer: 'declined', content_changed: false }]);
  assert.deepEqual(await sentBy(kid), [['mom-phone', 'declined']]);
  await sync(dad, [{ ...asked, title: '병원 (수정)' }]);
  assert.deepEqual(await sentBy(dad), [['kid-phone', 'changed'], ['mom-phone', 'changed']]);

  // 같은 내용을 다시 보내거나 공유만 풀면 알리지 않는다.
  await sync(mom, [plain, { ...asked, title: '병원 (수정)', shared_with: [kid.id] }]);
  assert.deepEqual(await sentBy(mom), []);
  await sync(mom, [{ ...asked, deleted: true }]);
  assert.deepEqual(await sentBy(mom), [['kid-phone', 'cancelled']]);
});

test('답이 없는 사람에게 다시 요청하면 다시 알리고, 답한 사람에게는 알리지 않는다', async () => {
  await registerPhones();
  const c = later(mom, [dad, kid], { request_confirmation: [dad.id, kid.id] });
  await sync(mom, [c]);
  await sync(dad, [{ ...c, answer: 'confirmed', content_changed: false }]);
  await sentBy(mom);
  await sync(mom, [{ ...c, content_changed: false, shares_changed: false }]);
  assert.deepEqual(await sentBy(mom), [['kid-phone', 'confirm']]);
});

test('보내기 전에 여러 번 바꾸면 하나로 합치고, 바로 지우면 알리지 않는다', async () => {
  await registerPhones();
  const c = later(mom, [dad]);
  await sync(mom, [c]);
  await sync(mom, [{ ...c, title: '치과' }]);
  const { batch, items } = await take(mom);
  assert.deepEqual(items.map((i) => [i.kind, i.title, i.actor]), [['shared', '치과', '엄마']]);
  // 보내는 사이에 또 바뀌면 끝났다고 해도 남는다.
  await sync(mom, [{ ...c, title: '안과' }]);
  await finish(batch, [items[0].id]);
  assert.equal((await take(mom)).items[0].title, '안과');

  const gone = later(mom, [kid]);
  await sync(mom, [gone]);
  await sync(mom, [{ ...gone, deleted: true }]);
  assert.deepEqual((await take(mom)).items, []);
});

test('보내지 못한 알림은 2분 뒤에 다시 가져가고, 하루가 지나면 버린다', async () => {
  await registerPhones();
  await sync(mom, [later(mom, [dad])]);
  assert.equal((await take(mom)).items.length, 1);
  assert.equal((await take(mom)).items.length, 0);
  await db.exec(`update private.notifications set taken_at = now() - interval '3 minutes'`);
  assert.equal((await take(mom)).items.length, 1);
  await db.exec(`update private.notifications set taken_at = null, batch = null,
    created_at = now() - interval '25 hours'`);
  assert.equal((await take(mom)).items.length, 0);
});

test('그사이 공유를 푼 사람, 지난 일정, 등록하지 않은 휴대폰에는 알리지 않는다', async () => {
  await sync(mom, [later(mom, [dad])]);
  await registerPhones();
  const c = later(mom, [dad, kid]);
  await sync(mom, [c, later(mom, [dad], { start_date: '2020-01-01', end_date: '2020-01-01' })]);
  await sync(mom, [{ ...c, shared_with: [kid.id] }]);
  assert.deepEqual(await sentBy(mom), [['kid-phone', 'shared']]);
});

test('반복 일정은 한 번만, 다음 회차로 알리고 새로 생긴 회차는 알리지 않는다', async () => {
  await registerPhones();
  const series = { imported: true, series_id: randomUUID(), title: '주간 보고' };
  const on = (date) =>
    later(mom, [dad], { ...series, start_date: date, end_date: date, occurrence_start: `${date}T00:00Z` });
  const [past, next, last] = ['2020-01-01', '2099-01-08', '2099-01-15'].map(on);
  await sync(mom, [past, last, next]);
  const { batch, items } = await take(mom);
  assert.deepEqual(items.map((i) => [i.kind, i.event_id, i.recurring]), [['shared', next.id, true]]);
  await finish(batch, [items[0].id]);
  await sync(mom, [on('2099-01-22')]);
  assert.deepEqual(await sentBy(mom), []);
});

test('앱에서는 남의 휴대폰 토큰과 알림을 볼 수 없다', async () => {
  await registerPhones();
  await denied(as(mom, 'select * from private.push_tokens'));
  await denied(as(mom, 'select * from private.notifications'));
  await denied(as(mom, 'select take_notifications($1)', [mom.id]));
  await denied(as(mom, `select finish_notifications(gen_random_uuid(), '{}', '{}')`));
  await denied(as(await phone(), `select register_push_token('x')`));
  await denied(as(null, `select register_push_token('x')`));
});

test('같은 휴대폰이 다시 로그인하면 옮기고, 없어진 휴대폰은 지운다', async () => {
  await as(dad, `select register_push_token('shared-phone')`);
  await as(kid, `select register_push_token('shared-phone')`);
  await sync(mom, [later(mom, [dad, kid])]);
  const { batch, items } = await take(mom);
  assert.deepEqual(items.map((i) => i.tokens), [['shared-phone']]);
  await finish(batch, [items[0].id], ['shared-phone']);
  await sync(mom, [later(mom, [kid])]);
  assert.deepEqual((await take(mom)).items, []);
});

const count = async (table) => Number((await db.query(`select count(*) n from ${table}`)).rows[0].n);

test('가족에서 나가면 내 일정과 공유가 사라지고 고쳐 둔 가족 일정은 남는다', async () => {
  const fromMom = await addEvent(mom, [dad, kid]);
  await as(dad, `update events set title = '치과' where id = $1`, [fromMom]);
  await addEvent(dad, [mom, kid], { title: '등산' });
  await as(dad, 'select leave_family()');
  assert.deepEqual(await titles(dad), []);
  assert.deepEqual(await as(dad, 'select * from members'), []);
  assert.deepEqual(await titles(mom), ['치과']);
  assert.deepEqual(await titles(kid), ['치과']);
  assert.equal((await one(mom, 'select updated_by from events')).updated_by, null);
  assert.equal((await as(mom, 'select * from members')).length, 2);
  await denied(as(dad, `select sync_events('[]')`));
  // 답을 못 받아 다시 불러도 되고, 새 코드로 다시 들어올 수 있다.
  await as(dad, 'select leave_family()');
  const { code } = await one(mom, 'select create_invite() code');
  await as(dad, 'select join_family($1, $2)', [code, '아빠']);
  assert.deepEqual(await titles(dad), []);
});

test('나가면 내 다른 휴대폰도 함께 나가고 받아 둔 재연결 코드도 못 쓴다', async () => {
  const { code } = await one(dad, 'select create_reconnect_code($1) code', [dad.id]);
  const second = await phone();
  await as(second, 'select join_family($1)', [code]);
  const { code: unused } = await one(dad, 'select create_reconnect_code($1) code', [dad.id]);
  await as(second, 'select leave_family()');
  assert.deepEqual(await as(dad, 'select * from member_logins'), []);
  await denied(as(await phone(), 'select join_family($1)', [unused]), /invalid_code/);
});

test('만든 사람만 내보낼 수 있고 다른 가족은 건드리지 못한다', async () => {
  const id = await addEvent(mom, [dad]);
  await as(dad, `update events set title = '치과' where id = $1`, [id]);
  await addEvent(dad, [mom], { title: '등산' });
  await denied(as(dad, 'select remove_member($1)', [kid.id]));
  await denied(as(mom, 'select remove_member($1)', [mom.id]));
  await as(mom, 'select remove_member($1)', [stranger.id]);
  assert.equal(await count('members'), 4);
  await as(mom, 'select remove_member($1)', [dad.id]);
  await as(mom, 'select remove_member($1)', [dad.id]);
  assert.deepEqual(await titles(dad), []);
  assert.deepEqual(await titles(mom), ['치과']);
  assert.deepEqual(await as(mom, 'select * from event_shares'), []);
});

test('만든 사람은 나가는 대신 가족을 없애고, 다른 가족은 그대로다', async () => {
  const id = await addEvent(mom, [dad, kid]);
  await as(dad, `update events set title = '치과' where id = $1`, [id]);
  await as(mom, `update events set memo = 'x' where id = $1`, [id]);
  await addEvent(dad, [mom], { title: '등산' });
  await addEvent(stranger, [], { title: '남의 일정' });
  await as(mom, 'select create_invite()');
  await denied(as(mom, 'select leave_family()'));
  await denied(as(dad, 'select delete_family()'));
  await as(mom, 'select delete_family()');
  await as(mom, 'select delete_family()');
  for (const who of [mom, dad, kid]) assert.deepEqual(await as(who, 'select * from members'), []);
  assert.deepEqual(await titles(stranger), ['남의 일정']);
  for (const t of ['families', 'members', 'member_logins', 'events']) assert.equal(await count(t), 1, t);
  for (const t of ['invites', 'event_shares']) assert.equal(await count(t), 0, t);
  await as(mom, `select create_family('새집', '엄마')`);
});

test('로그인하지 않으면 나가기, 내보내기, 없애기를 부르지 못한다', async () => {
  await denied(as(null, 'select leave_family()'));
  await denied(as(null, 'select remove_member($1)', [dad.id]));
  await denied(as(null, 'select delete_family()'));
});
