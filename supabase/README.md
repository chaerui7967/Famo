# famo 서버

가족끼리 일정을 주고받는 서버다. Supabase(Postgres)를 쓴다.
규칙의 기준은 [docs/HANDOFF.md](../docs/HANDOFF.md) 3번과 5번이다.

- `migrations/`: 표, 권한, 함수. **이미 서버에 적용한 파일은 고치지 말고 새 파일을 더한다.**
- `functions/search-places/`: 장소 자동완성. 공공데이터에서 주소, 식당, 카페를 찾는다.
- `functions/send-notifications/`: 가족 소식을 갤럭시 알림으로 보낸다.
- `tests/`: 권한, 장소 검색, 알림 테스트. 공유하지 않은 일정이 보이지 않는지 등을 확인한다.

## 처음 만들기

1. [supabase.com](https://supabase.com)에 가입하고 새 프로젝트를 만든다. 지역은 서울(Northeast Asia)이 있으면 고른다. 데이터베이스 비밀번호는 비밀번호 관리자에 저장한다.
2. SQL Editor를 열고 `migrations/`의 파일을 이름 순서대로 붙여 넣어 실행한다. 파일마다 한 번만 실행한다.
3. Authentication의 로그인 설정에서 **익명 로그인(Anonymous sign-ins)** 을 켠다.
4. 프로젝트 설정의 API 화면에서 **Project URL**과 **Publishable key**를 확인한다. 앱에는 이 두 값만 넣는다.

**Secret key(service_role)와 데이터베이스 비밀번호는 앱, 저장소, AI 대화에 넣지 않는다.** 이 값이 있으면 모든 가족의 비공개 일정을 볼 수 있다.

무료 프로젝트는 일주일 정도 거의 쓰지 않으면 멈출 수 있다. 멈추면 Supabase 화면에서 다시 켠다.

## 장소 자동완성 켜기

하지 않아도 앱은 그대로 쓸 수 있고 추천만 나오지 않는다. 모두 무료다.

1. [주소기반산업지원서비스](https://business.juso.go.kr)에서 **도로명주소 검색 API**의 승인키를 신청한다. 개발용 키는 사용 기간이 정해져 있을 수 있으니 신청 화면에서 확인한다.
2. [공공데이터포털](https://www.data.go.kr)에 가입하고 두 데이터에서 **활용신청**을 누른다. 인증키 하나를 같이 쓴다.
   - [행정안전부_식품_일반음식점 조회서비스](https://www.data.go.kr/data/15154916/openapi.do) (하루 3,000건)
   - [행정안전부_식품_휴게음식점 조회서비스](https://www.data.go.kr/data/15154921/openapi.do) (하루 1,000건)
3. Supabase 화면의 **Edge Functions > Secrets**에 두 값을 넣는다.
   - `JUSO_KEY`: 1번의 승인키
   - `DATA_GO_KR_KEY`: 2번의 인증키. Encoding과 Decoding 두 가지로 나오면 **Decoding** 키를 넣는다.
4. **Edge Functions > Deploy a new function > Via Editor**를 누르고, 이름을 `search-places`로 정한 뒤 `functions/search-places/index.ts`의 내용을 모두 붙여 넣고 배포한다. JWT 확인(Verify JWT)은 켜 둔다.

키는 Supabase에만 넣고 앱, 저장소, AI 대화에 넣지 않는다. 추천이 나오지 않으면 함수의 Logs에서 `juso: E0001`(승인키 오류), `HTTP 403`(인증키나 활용신청 문제) 등을 확인한다.

## 가족 소식 알림 켜기

하지 않아도 앱은 그대로 쓸 수 있고, 앱이 꺼져 있을 때 오는 알림만 빠진다. 일정 시각 알림은 이것과 상관없이 된다. 아이폰에는 오지 않는다.

1. [Firebase 콘솔](https://console.firebase.google.com)에서 프로젝트를 만든다. Google 애널리틱스는 꺼도 된다.
2. Android 앱을 추가하고 패키지 이름에 `android/app/build.gradle.kts`의 `applicationId`를 적는다. 바꾸지 않았다면 `com.chaerui.famo`다. `google-services.json`을 받아 `android/app/`에 넣는다. git에 올라가지 않으므로 앱을 빌드하는 PC마다 넣는다.
3. 프로젝트 설정의 **서비스 계정**에서 새 비공개 키를 만들어 JSON 파일을 받는다. **이 파일이 있으면 누구나 우리 앱 이름으로 알림을 보낼 수 있다.** 저장소와 AI 대화에 넣지 않는다.
4. Supabase의 **Edge Functions > Secrets**에 `FCM_SERVICE_ACCOUNT`라는 이름으로 그 파일의 내용을 통째로 붙여 넣는다. 넣은 뒤 받은 파일은 지운다.
5. **Edge Functions > Deploy a new function > Via Editor**에서 이름을 `send-notifications`로 정하고 `functions/send-notifications/index.ts`의 내용을 붙여 넣어 배포한다. JWT 확인(Verify JWT)은 켜 둔다.
6. 앱을 다시 빌드해 갤럭시에 설치하고, 가족에 들어간 뒤 알림을 허용한다.

알림이 오지 않으면 함수의 Logs를 본다. `FCM_SERVICE_ACCOUNT 없음`은 4번, `구글 로그인: HTTP 400`은 붙여 넣은 내용, `FCM: HTTP 403`은 Firebase 프로젝트의 Cloud Messaging API 설정을 확인한다.

## 테스트

Node.js만 있으면 된다. 이 PC 안에서 작은 Postgres를 띄워 시험하므로 서버나 Docker가 필요 없다.

```sh
cd supabase/tests
npm install
npm test
```

## 앱이 부르는 함수

| 함수 | 하는 일 | 부를 수 있는 사람 |
|---|---|---|
| `create_family(family_name, display_name)` | 가족을 만들고 첫 구성원이 된다 | 아직 가족이 없는 로그인 |
| `create_invite()` | 초대 코드. 7일 동안 한 번 | 가족을 만든 사람 |
| `join_family(code, display_name)` | 초대 코드나 재연결 코드로 들어간다 | 아직 가족이 없는 로그인 |
| `create_reconnect_code(member)` | 휴대폰을 바꿀 때 쓰는 코드. 하루 동안 한 번 | 본인, 가족을 만든 사람 |
| `leave_family()` | 가족에서 나간다. 서버에 있던 내 일정도 지운다 | 가족을 만든 사람을 뺀 구성원 |
| `remove_member(member)` | 구성원을 내보낸다 | 가족을 만든 사람 |
| `delete_family()` | 가족과 그 일정을 모두 지운다 | 가족을 만든 사람 |
| `sync_events(changes)` | 바뀐 일정, 확인 요청, 답을 저장하고, 볼 수 있는 일정 전체를 돌려준다 | 가족 구성원 |
| `request_confirmation(event, member_ids)` | 공유한 가족에게 확인을 요청한다 | 일정을 만든 사람 |
| `answer_event(event, declined)` | 확인했다고, `declined`가 true면 못 간다고 답한다 | 공유받은 사람 |
| `register_push_token(token)` | 이 휴대폰으로 가족 소식을 받는다 | 가족 구성원 |
| `take_notifications(actor)`, `finish_notifications(batch, sent, dead_tokens)` | 보낼 알림을 가져가고, 보낸 것을 지운다 | 서버 함수만 |

`sync_events`가 주고받는 모양은 `tests/fixtures/`에 있다. 서버 테스트와 앱 테스트(`test/supabase_family_server_test.dart`)가 같은 파일로 확인하므로 모양을 바꾸면 함께 고친다.

실패하면 메시지가 `not_signed_in`, `already_joined`, `invalid_code`, `family_full`, `not_allowed` 중 하나로 온다.

가족을 만든 사람의 휴대폰을 잃어버렸고 재연결 코드도 없으면, SQL Editor에서 `member_logins`의 `auth_user_id`를 새 로그인으로 바꿔 복구한다.
