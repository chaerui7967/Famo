// 장소 검색 함수를 가짜 응답으로 시험한다. 응답 모양은 각 API의 공식 명세를 따른다.
import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';

const secrets = { SUPABASE_URL: 'http://famo.test', JUSO_KEY: 'juso-key', DATA_GO_KR_KEY: 'data+key/=' };
globalThis.Deno = { env: { get: (name) => secrets[name] } };
const { default: app } = await import('../functions/search-places/index.ts');

let calls; // 밖으로 나간 요청
let logs;
let member, juso, shops;

const jusoOk = (...rows) => ({ results: { common: { errorCode: '0' }, juso: rows } });
const shopsOk = (...rows) => ({
  response: { header: { resultCode: '0' }, body: { items: rows.length ? { item: rows } : '' } },
});
const shop = (BPLC_NM, ROAD_NM_ADDR, LOTNO_ADDR = '') => ({ BPLC_NM, ROAD_NM_ADDR, LOTNO_ADDR });

beforeEach(() => {
  calls = [];
  logs = [];
  console.error = (line) => logs.push(line);
  member = () => Response.json([{ member_id: 'm1' }]);
  juso = () => Response.json(jusoOk());
  shops = () => Response.json(shopsOk());
  globalThis.fetch = async (input, init) => {
    const url = new URL(input);
    calls.push({ url, init });
    if (url.host === 'famo.test') return member(url);
    if (url.host === 'business.juso.go.kr') return juso(url);
    if (url.host === 'apis.data.go.kr') return shops(url);
    throw new Error(`unexpected ${url}`);
  };
});

async function search(query) {
  const response = await app.fetch(
    new Request('http://famo.test/functions/v1/search-places', {
      method: 'POST',
      headers: { apikey: 'public', authorization: 'Bearer mom' },
      body: JSON.stringify({ query }),
    }),
  );
  return { status: response.status, ...(await response.json()) };
}
const outside = () => calls.filter((c) => c.url.host !== 'famo.test');

test('건물, 식당, 카페를 함께 찾아 이름과 주소만 돌려준다', async () => {
  juso = () =>
    Response.json(
      jusoOk(
        { bdNm: '한정빌딩', roadAddr: '서울 강남대로 1 (역삼동)', roadAddrPart1: '서울 강남대로 1' },
        { bdNm: '', roadAddrPart1: '서울 한정로 2' },
      ),
    );
  shops = (url) =>
    Response.json(
      url.pathname.includes('rest_cafes')
        ? shopsOk(shop('카페 한정', '', '서울 역삼동 3'))
        : shopsOk(shop('한정', '서울 테헤란로 4'), shop('한정식집', '서울 테헤란로 5')),
    );
  assert.deepEqual(await search(' 한정 '), {
    status: 200,
    places: [
      { name: '한정', address: '서울 테헤란로 4' },
      { name: '한정빌딩', address: '서울 강남대로 1' },
      { name: '한정식집', address: '서울 테헤란로 5' },
      { name: '서울 한정로 2', address: '' },
      { name: '카페 한정', address: '서울 역삼동 3' },
    ],
  });
});

test('부른 사람의 로그인으로 가족인지 확인하고, 영업 중인 곳만 묻는다', async () => {
  await search('한정식');
  assert.deepEqual(calls[0].init.headers, { apikey: 'public', authorization: 'Bearer mom' });
  const [address, restaurant] = outside().map((c) => c.url.searchParams);
  assert.equal(address.get('confmKey'), 'juso-key');
  assert.equal(restaurant.get('serviceKey'), 'data+key/=');
  assert.equal(restaurant.get('cond[BPLC_NM::LIKE]'), '한정식');
  assert.equal(restaurant.get('cond[SALS_STTS_CD::EQ]'), '01');
  assert.equal(restaurant.has('cond[ROAD_NM_ADDR::LIKE]'), false);
});

test('가족이 아니면 밖으로 묻지 않는다', async () => {
  for (const answer of [
    () => Response.json([]),
    () => Response.json({ message: 'JWT expired' }, { status: 401 }),
    () => {
      throw new TypeError('no network');
    },
  ]) {
    member = answer;
    assert.equal((await search('한정식')).status, 401);
  }
  assert.equal(outside().length, 0);
});

test('두 글자가 안 되거나 글자가 아니면 찾지 않는다', async () => {
  for (const query of ['', '한', ' 한 ', '%%%', null, 12, { a: 1 }]) {
    assert.deepEqual(await search(query), { status: 200, places: [] });
  }
  assert.equal(outside().length, 0);
});

test('검색 기호를 빼고 길이를 자른다', async () => {
  await search('한%정<식>');
  assert.equal(outside()[0].url.searchParams.get('keyword'), '한 정 식');
  calls = [];
  await search('가'.repeat(80));
  assert.equal(outside()[0].url.searchParams.get('keyword').length, 50);
});

test('지역과 이름을 어느 순서로 적어도 찾는다', async () => {
  shops = (url) => {
    const p = url.searchParams;
    const hit =
      p.get('cond[BPLC_NM::LIKE]') === '스타벅스' && p.get('cond[ROAD_NM_ADDR::LIKE]') === '강남';
    return Response.json(hit ? shopsOk(shop('스타벅스 역삼점', '서울 강남구 1')) : shopsOk());
  };
  for (const query of ['강남 스타벅스', '스타벅스 강남']) {
    assert.deepEqual((await search(query)).places, [
      { name: '스타벅스 역삼점', address: '서울 강남구 1' },
    ]);
  }
});

test('같은 곳은 한 번만, 다섯 곳까지만 준다', async () => {
  shops = () =>
    Response.json(shopsOk(...[1, 1, 2, 3, 4, 5, 6].map((n) => shop(`한정식${n}`, `서울 ${n}`))));
  const { places } = await search('한정식');
  assert.deepEqual(places.map((p) => p.name), [1, 2, 3, 4, 5].map((n) => `한정식${n}`));
});

test('한 곳이 실패해도 나머지 결과를 주고, 모두 실패하면 502', async () => {
  juso = () => Response.json({ results: { common: { errorCode: 'E0001' }, juso: null } });
  shops = (url) => {
    if (url.pathname.includes('rest_cafes')) throw new TypeError(`fetch failed ${url}`);
    return Response.json(shopsOk(shop('한정식', '서울 1')));
  };
  assert.equal((await search('한정식')).places.length, 1);

  shops = () => Response.json({ OpenAPI_ServiceResponse: {} }, { status: 403 });
  assert.deepEqual(await search('한정식'), { status: 502, error: 'search_failed' });
  shops = () => new Response('<xml/>');
  assert.equal((await search('한정식')).status, 502);
  shops = () => Response.json({ response: { header: { resultCode: '22' } } });
  assert.equal((await search('한정식')).status, 502);

  // 기록에 검색어와 키가 남지 않는다.
  assert.match(logs.join(), /juso: E0001/);
  assert.doesNotMatch(logs.join(), /한정식|juso-key|data\+key|data%2Bkey/);
});

test('키를 넣지 않으면 502', async () => {
  const saved = { ...secrets };
  delete secrets.JUSO_KEY;
  delete secrets.DATA_GO_KR_KEY;
  assert.equal((await search('한정식')).status, 502);
  Object.assign(secrets, saved);
});
