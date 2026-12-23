// 장소 자동완성. { query } 를 받아 { places: [{ name, address }] } 를 돌려준다.
// 결과를 일정에 저장해도 되는 행정안전부 공공데이터만 쓴다(docs/HANDOFF.md 13번).
// Supabase 화면에 파일 하나로 붙여 넣을 수 있게 다른 파일을 불러오지 않는다.

declare const Deno: { env: { get(name: string): string | undefined } };

type Place = { name: string; address: string };

const maxPlaces = 5;
const timeoutMs = 5000;

export default {
  async fetch(request: Request): Promise<Response> {
    if (request.method !== 'POST') return failure(405, 'method_not_allowed');
    if (!(await isFamilyMember(request))) return failure(401, 'not_allowed');

    const body = await request.json().catch(() => null);
    const query = cleanQuery(body?.query);
    if ([...query].length < 2) return Response.json({ places: [] });

    const results = await Promise.allSettled(searches(query));
    for (const r of results) {
      // 무엇을 찾았는지는 남기지 않는다.
      if (r.status === 'rejected') console.error(String(r.reason));
    }
    const found = results.flatMap((r) => (r.status === 'fulfilled' ? [r.value] : []));
    if (found.length === 0) return failure(502, 'search_failed');
    return Response.json({ places: rank(query, found.flat()) });
  },
};

const failure = (status: number, error: string) => Response.json({ error }, { status });

/** 부른 사람의 권한으로 자기 로그인을 읽어 본다. 우리 서버의 가족이 아니면 아무것도 나오지 않는다. */
async function isFamilyMember(request: Request): Promise<boolean> {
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
  if (!response?.ok) return false;
  const rows = await response.json().catch(() => null);
  return Array.isArray(rows) && rows.length > 0;
}

/** 주소 API가 거절하는 기호와 검색 와일드카드를 뺀다. */
function cleanQuery(value: unknown): string {
  if (typeof value !== 'string') return '';
  return [...value.replace(/[%_=<>\[\]\\]/g, ' ').replace(/\s+/g, ' ').trim()]
    .slice(0, 50)
    .join('')
    .trim();
}

function searches(query: string): Promise<Place[]>[] {
  const words = query.split(' ');
  // '강남 스타벅스'와 '스타벅스 강남'은 이름과 지역을 나눠서도 찾는다.
  const conditions = [{ name: query, area: '' }];
  if (words.length > 1) {
    conditions.push(
      { name: words.slice(1).join(' '), area: words[0] },
      { name: words.slice(0, -1).join(' '), area: words[words.length - 1] },
    );
  }
  return [
    searchAddresses(query),
    ...['general_restaurants_v2', 'rest_cafes_v2'].flatMap((dataset) =>
      conditions.map((c) => searchShops(dataset, c.name, c.area)),
    ),
  ];
}

/** 도로명주소와 건물 이름. */
async function searchAddresses(keyword: string): Promise<Place[]> {
  const data = await getJson('juso', 'https://business.juso.go.kr/addrlink/addrLinkApi.do', {
    confmKey: secret('JUSO_KEY'),
    currentPage: '1',
    countPerPage: '10',
    keyword,
    resultType: 'json',
  });
  const { errorCode } = data.results.common;
  if (errorCode !== '0') throw new Error(`juso: ${errorCode}`);
  return (data.results.juso ?? []).map((j: Record<string, string>) =>
    j.bdNm ? { name: j.bdNm, address: j.roadAddrPart1 } : { name: j.roadAddrPart1, address: '' },
  );
}

/** 영업 중인 식당과 카페. */
async function searchShops(dataset: string, name: string, area: string): Promise<Place[]> {
  const data = await getJson(dataset, `https://apis.data.go.kr/1741000/${dataset}/info_v2`, {
    serviceKey: secret('DATA_GO_KR_KEY'),
    pageNo: '1',
    numOfRows: '50',
    returnType: 'JSON',
    'cond[SALS_STTS_CD::EQ]': '01',
    'cond[BPLC_NM::LIKE]': name,
    ...(area && { 'cond[ROAD_NM_ADDR::LIKE]': area }),
  });
  if (!data.response?.body) throw new Error(`${dataset}: ${data.response?.header?.resultCode}`);
  // 결과가 없으면 items가 비어 있거나 빈 글자로 온다.
  const items = [data.response.body.items?.item ?? []].flat();
  return items.map((i: Record<string, string>) => ({
    name: i.BPLC_NM,
    address: i.ROAD_NM_ADDR || i.LOTNO_ADDR || '',
  }));
}

function secret(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} 없음`);
  return value;
}

async function getJson(source: string, url: string, params: Record<string, string>) {
  let response: Response;
  try {
    response = await fetch(`${url}?${new URLSearchParams(params)}`, {
      signal: AbortSignal.timeout(timeoutMs),
    });
  } catch (error) {
    // 오류 문구에 키가 든 주소가 섞일 수 있어 종류만 남긴다.
    throw new Error(`${source}: ${(error as Error).name}`);
  }
  if (!response.ok) throw new Error(`${source}: HTTP ${response.status}`);
  return response.json().catch(() => {
    throw new Error(`${source}: JSON이 아님`);
  });
}

/** 이름이 검색어와 같은 것, 검색어로 시작하는 것 순서로 앞에 둔다. 나머지는 받은 순서다. */
function rank(query: string, places: Place[]): Place[] {
  const plain = (s: string) => s.replace(/\s/g, '').toLowerCase();
  const q = plain(query);
  const score = (p: Place) => {
    const name = plain(p.name);
    return name === q ? 0 : name.startsWith(q) ? 1 : 2;
  };
  const unique = new Map<string, Place>();
  for (const p of places) {
    const place = { name: p.name?.trim() ?? '', address: p.address?.trim() ?? '' };
    const key = plain(place.name + place.address);
    if (place.name && !unique.has(key)) unique.set(key, place);
  }
  return [...unique.values()].sort((a, b) => score(a) - score(b)).slice(0, maxPlaces);
}
