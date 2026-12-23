# famo 서버

가족끼리 일정을 주고받는 서버다. Supabase(Postgres)를 쓴다.
규칙의 기준은 [docs/HANDOFF.md](../docs/HANDOFF.md) 3번과 5번이다.

- `migrations/`: 표, 권한, 함수. **이미 서버에 적용한 파일은 고치지 말고 새 파일을 더한다.**
- `tests/`: 권한 테스트. 공유하지 않은 일정이 보이지 않는지 등을 확인한다.

## 처음 만들기

1. [supabase.com](https://supabase.com)에 가입하고 새 프로젝트를 만든다. 지역은 서울(Northeast Asia)이 있으면 고른다. 데이터베이스 비밀번호는 비밀번호 관리자에 저장한다.
2. SQL Editor를 열고 `migrations/`의 파일을 이름 순서대로 붙여 넣어 실행한다. 파일마다 한 번만 실행한다.
3. Authentication의 로그인 설정에서 **익명 로그인(Anonymous sign-ins)** 을 켠다.
4. 프로젝트 설정의 API 화면에서 **Project URL**과 **Publishable key**를 확인한다. 앱에는 이 두 값만 넣는다.

**Secret key(service_role)와 데이터베이스 비밀번호는 앱, 저장소, AI 대화에 넣지 않는다.** 이 값이 있으면 모든 가족의 비공개 일정을 볼 수 있다.

무료 프로젝트는 일주일 정도 거의 쓰지 않으면 멈출 수 있다. 멈추면 Supabase 화면에서 다시 켠다.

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
| `sync_events(changes)` | 바뀐 일정, 확인 요청, 답을 저장하고, 볼 수 있는 일정 전체를 돌려준다 | 가족 구성원 |
| `request_confirmation(event, member_ids)` | 공유한 가족에게 확인을 요청한다 | 일정을 만든 사람 |
| `answer_event(event, declined)` | 확인했다고, `declined`가 true면 못 간다고 답한다 | 공유받은 사람 |

`sync_events`가 주고받는 모양은 `tests/fixtures/`에 있다. 서버 테스트와 앱 테스트(`test/supabase_family_server_test.dart`)가 같은 파일로 확인하므로 모양을 바꾸면 함께 고친다.

실패하면 메시지가 `not_signed_in`, `already_joined`, `invalid_code`, `family_full`, `not_allowed` 중 하나로 온다.

가족을 만든 사람의 휴대폰을 잃어버렸고 재연결 코드도 없으면, SQL Editor에서 `member_logins`의 `auth_user_id`를 새 로그인으로 바꿔 복구한다.
