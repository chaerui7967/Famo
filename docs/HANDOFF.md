# 가족 공유 달력 앱 개발 명세

이 문서는 함께 작업하는 AI(GPT, Claude 등)와 사람이 모두 보는 기준 문서다.
코드를 쓰기 전에 이 문서와 `screens/` 이미지를 먼저 본다.
표시: **[확정]** 사용자가 정함 / **[제안]** 아직 바꿀 수 있음 / **[미정]** 사용자에게 물어볼 것.

## 1. 요구사항 [확정]

- 갤럭시(Android)와 아이폰(iOS)에서 모두 쓴다.
- 휴대폰 기본 달력의 일정을 가져와 등록한다.
- 처음 화면에는 내 일정만 보인다.
- `가족 일정` 버튼이나 가족의 이름·별칭을 누르면 그 사람 일정도 보인다.
- 새 일정을 등록하고 공유할 수 있다.
- 앱 아이콘은 E2(달력 고리)다.
- 아이폰은 사용자 본인 것뿐이고(메인 아이폰 13, 시험용 아이폰 7), 가족은 모두 갤럭시다. 앱스토어에 배포하지 않는다.
- 앱 이름은 `famo`, 패키지 ID는 `com.chaerui.famo`다.
- 로그인은 초대 코드로 한다.
- 공유받은 가족도 일정을 수정할 수 있다.
- `링크로 보내기`는 웹 링크를 만들지 않고, 일정 내용을 글로 만들어 휴대폰 공유 창(카카오톡 등)으로 보낸다.
- 가족은 최대 10명이다.

## 2. 화면

| 이미지 | 화면 | 동작 |
|---|---|---|
| `1_home_my.png` | 홈 | 월 달력과 선택한 날의 목록. 처음엔 내 일정만 |
| `2_family_all.png` | 가족 일정 | 버튼은 전원 켜기/끄기, 이름은 그 사람만 켜기/끄기 |
| `3_new_event.png` | 새 일정 | 이름, 날짜, 시작 시간, 함께 볼 가족, 기본 달력에도 저장 |
| `4_import_phone_calendar.png` | 가져오기 | 휴대폰의 달력을 골라서 연결 |
| `5_event_detail_share.png` | 상세 | 공유 대상 변경, 수정, 글로 보내기, 삭제 |

목업에 없어서 새로 만들 것 [제안]

- 화면: 가족 만들기, 초대 코드 입력, 별칭 설정, 일정 수정
- 새 일정 항목: 종료 시간(기본은 시작 1시간 뒤), 종일 선택
- 공휴일 표시용 데이터(대체공휴일 포함)
- 10명 대응: 홈의 이름 줄은 가로로 밀어서 보고, `함께 볼 가족` 버튼은 여러 줄로 나눈다.
- `링크로 보내기` 버튼 문구는 실제 동작에 맞게 `글로 보내기`로 바꾼다.

화면 속 이름과 일정은 예시다. `mockup-source/Main.dc.html`은 문구, 색, 간격, 동작을 확인하는 참고용이며
전용 런타임이 필요해 브라우저로 직접 열면 동작하지 않는다. 앱 코드로 그대로 옮기지 말고 Flutter로 새로 만든다.

### 색

| 용도 | 값 |
|---|---|
| 기본 파랑 | `#2F3FC4` |
| 추가 버튼, 선택 테두리 | `#FFC93C` |
| 글자 / 보조 글자 | `#191C33` / `#565B78` |
| 목록 배경 / 구분선 | `#F1F2F8` / `#E6E8F2` |

| 구성원 | 진한 색 | 연한 배경 | 글자 |
|---|---|---|---|
| 1 (나) | `#2F3FC4` | `#DFE3FB` | `#2331A0` |
| 2 | `#B8285A` | `#FBDCE7` | `#8F1A43` |
| 3 | `#0B7068` | `#CFEEEA` | `#07544E` |
| 4 | `#A84A08` | `#FFE3C9` | `#823703` |
| 5 [제안] | `#7A35B0` | `#EEDDFA` | `#5B2189` |
| 6 [제안] | `#1F6FA8` | `#D3E9F8` | `#11507D` |
| 7 [제안] | `#4F7212` | `#E3F0C8` | `#3A560A` |
| 8 [제안] | `#7A5200` | `#F6E7B8` | `#5E3F00` |
| 9 [제안] | `#A3279B` | `#F9D9F6` | `#7B1875` |
| 10 [제안] | `#4A5568` | `#E1E5EC` | `#343D4C` |

5~10번은 글자 대비 4.5:1 이상을 계산으로 확인했다. 색만으로 구분하지 않고 이름을 함께 보여준다.

글꼴은 IBM Plex Sans KR. 터치 영역은 최소 44px.

## 3. 공개 범위 규칙 [제안]

목업에는 다 드러나지 않는 부분이라 구현할 때 꼭 지킨다.

1. 가져온 일정과 새 일정은 기본이 **나만 보기**다.
2. 가족 이름을 켜도 **그 사람이 나에게 공유한 일정만** 보인다. 공유하지 않은 일정은 제목도, 있다는 사실도 보내지 않는다. 목업에는 공유 표시가 없는 가족 일정(장보기 등)도 보이지만 이 규칙을 따른다.
3. 이 검사는 앱이 아니라 **서버**에서 한다. 앱에서 숨기기만 하면 안 된다.
4. 공유받은 사람은 제목, 날짜, 시간을 수정할 수 있다 [확정]. 삭제와 공유 대상 변경은 만든 사람만 한다 [제안].
   휴대폰 달력에서 가져온 일정은 첫 버전에서 공유받은 사람이 수정할 수 없다 [제안]. 원본이 만든 사람의 휴대폰이나 회사 계정에 있기 때문이다.
5. 가족이 나를 골라 공유한 일정(목업의 공연, 해돋이 출발)은 가족 일정을 끈 홈에도 보인다.
6. 공유를 풀면 상대 휴대폰에 저장된 복사본도 지운다.

## 4. 기술 구성 [제안]

- 앱: Flutter. 한 코드로 Android와 iOS를 만든다.
- 기본 달력: `device_calendar_plus`. 기존 `device_calendar`는 관리가 중단되어 쓰지 않는다. 최신 버전은 설치할 때 pub.dev에서 확인한다.
- 서버: Supabase(Postgres + RLS). 3번 규칙을 DB 권한 정책으로 강제한다.
- 휴대폰 저장소: SQLite(drift). 인터넷이 없어도 달력이 보이게 한다.
- 로그인: 초대 코드(Supabase 익명 로그인 + 가족 초대 코드). 휴대폰을 바꾸거나 앱을 다시 깔면 재연결 코드로 새 로그인을 **기존 구성원에** 붙인다. 코드는 한 번만 쓸 수 있고 만료된다.
- 알림
  - 갤럭시: Firebase Cloud Messaging. 앱이 꺼져 있어도 공유 알림이 온다.
  - 아이폰: 무료 Apple 계정이라 서버 푸시를 쓸 수 없다. 일정 시각 알림은 로컬 알림으로 예약하고, 새로 공유된 일정은 앱을 열 때 가져와 보여준다. iOS 빌드에는 Push Notifications 기능을 넣지 않는다(서명이 실패한다).

권한 설정

- iOS `Info.plist`: `NSCalendarsFullAccessUsageDescription`(iOS 17 이상), `NSCalendarsUsageDescription`(그 이전)
- Android `AndroidManifest.xml`: `READ_CALENDAR`, `WRITE_CALENDAR`
- 권한은 앱을 켜자마자 묻지 않고, 4번 화면에서 가져오기를 누를 때 묻는다. 거절해도 나머지 기능은 쓸 수 있어야 한다.

## 5. 데이터 구조 [제안]

```text
families       id, name
members        id, family_id, display_name, role, color_index
member_logins  auth_user_id, member_id             -- 휴대폰을 바꾸면 여기만 바뀐다. 한 사람이 여러 대를 쓸 수 있다
invites        code_hash, family_id, member_id(재연결일 때), expires_at, used_at
member_aliases owner_id, target_id, alias         -- 별칭은 부르는 사람마다 다르다
calendars      id, owner_id, name, source(app|device), device_id, device_calendar_id
events         id, owner_id, calendar_id, title, start_at, end_at, start_date, end_date,
               all_day, timezone, series_id, occurrence_start, device_event_id,
               updated_at, updated_by, deleted_at
event_shares   event_id, member_id
```

- `owner_id`, `target_id`, `updated_by`는 로그인 계정이 아니라 `members.id`다. 익명 로그인은 앱을 다시 깔면 새 계정이 되기 때문이다.
- 종일 일정은 `start_date`, `end_date`를 쓴다.
- 시각은 UTC로 저장하고 `timezone`을 함께 둔다. 종일 일정은 날짜로만 다룬다.
- 삭제는 `deleted_at`으로 표시한다. 바로 지우면 다른 휴대폰이 삭제를 알 수 없다.

## 6. 동기화 규칙 [제안]

1. 앱을 열거나 다시 앞으로 가져올 때 기본 달력을 읽는다. 꺼져 있을 때의 즉시 동기화는 보장하지 않는다.
2. 범위는 과거 3개월부터 앞으로 12개월까지로 시작한다.
3. 중복은 `device_id + device_calendar_id + device_event_id`로 막는다. 반복 일정은 회차 시작 시각도 함께 본다.
4. 앱에서 만들어 기본 달력에 저장한 일정은 `device_event_id`를 기록해, 다음에 읽을 때 다시 가져오지 않는다.
5. 공유하지 않은 가져온 일정은 서버에 올리지 않고 휴대폰에만 둔다.
6. 동기화할 때마다 나에게 공유된 일정 목록 전체를 받아, 목록에 없는 복사본을 휴대폰에서 지운다. 공유가 풀린 것은 이 방법으로 안다.
7. 가져온 반복 일정을 공유하면 2번 범위의 회차를 펼쳐 올리고 `series_id`로 묶는다. 공유는 묶음 단위로 켜고 끈다.
8. 가족이 수정한 일정이 만든 사람의 기본 달력에도 저장돼 있으면, 만든 사람이 앱을 열 때 기본 달력에 반영한다.
9. 동시에 수정하면 서버에 나중에 저장된 것을 남긴다.

## 7. 아이콘 파일

`icon/icon_e2.svg`가 원본이다. `icon/`의 PNG를 Flutter 프로젝트의 `assets/icon/`에 복사하고
`pubspec.yaml`에 아래를 넣은 뒤 `dart run flutter_launcher_icons`를 실행하면 크기별 파일이 만들어진다.

```yaml
flutter_launcher_icons:
  android: true
  ios: true
  remove_alpha_ios: true
  image_path: assets/icon/icon_e2_1024.png
  adaptive_icon_background: assets/icon/android_background_1024.png
  adaptive_icon_foreground: assets/icon/android_foreground_1024.png
  adaptive_icon_foreground_inset: 0   # 여백이 이미 들어 있음
  adaptive_icon_monochrome: assets/icon/android_monochrome_1024.png
```

- `notification/drawable-*`는 `android/app/src/main/res/`에 그대로 복사한다. 단색이고, 작은 크기라 고리를 뺐다.
- `icon/play_store_512.png`는 Play 스토어 등록용이다.

## 8. 설치 방법 [제안]

- 아이폰(본인): 맥미니의 Xcode 무료 계정(Personal Team)으로 설치한다. 7일마다 만료되므로 맥미니가 5일마다 자동으로 다시 설치한다. 불편하면 유료 계정(연 99달러)으로 바꾼다.
- 갤럭시(가족): `flutter build apk --release`로 만든 APK를 보내 설치한다.
  - 2027년 1월부터 전 세계에 차례로 적용되는 Android 개발자 확인에 대비해, Android Developer Console의 무료 제한 배포 계정에 패키지 이름을 등록한다.
  - 릴리스 서명 키(`.jks`)를 만들어 저장소 밖 두 곳에 백업한다. 키를 잃으면 업데이트할 수 없고 앱을 지웠다 다시 깔아야 한다.
  - 업데이트마다 `pubspec.yaml`의 빌드 번호(`+` 뒤 숫자)를 올린다.

## 9. 개발 순서

- [x] 0단계: 개발 환경, git, 빈 앱을 아이폰과 Android 에뮬레이터에 설치
- [ ] 1단계: 기본 달력 읽기·쓰기 실험. 반복·종일 일정과 중복 확인
- [ ] 2단계: 홈 화면, 가져오기, 휴대폰 저장
- [ ] 3단계: 새 일정, 수정, 삭제
- [ ] 4단계: 가족 초대, 별칭, 공유, 서버 권한. 다른 계정으로 비공개 일정이 안 보이는지 테스트
- [ ] 5단계: 알림, 글로 보내기, 배포

기본 달력 연동이 가장 불확실하므로 화면과 서버보다 먼저 확인한다.

시험용 갤럭시가 없어 평소에는 Android 에뮬레이터로 확인한다. 에뮬레이터로는 삼성 달력, 삼성의 앱 설치 차단,
절전 중 알림을 확인할 수 없으므로 **1단계 끝과 5단계 배포 전에 가족의 갤럭시를 빌려 확인한다.**

iOS 확인은 먼저 시험용 아이폰 7(iOS 15.8.7)로 하고, 메인 아이폰 13은 나중에 설치한다. 달력 권한 방식이 iOS 17부터 다르므로 배포 전에 13에서도 꼭 확인한다.

아이폰 7 설치 방법: Xcode 27은 iOS 17 미만 실기기를 지원하지 않으므로 Xcode 26.6(`/Applications/Xcode-26.6.app`)을 함께 쓴다. `flutter install`이 실패하면 Homebrew의 `ios-deploy`로 넣는다.

```sh
export DEVELOPER_DIR=/Applications/Xcode-26.6.app/Contents/Developer
flutter build ios --release
ios-deploy --bundle build/ios/iphoneos/Runner.app --no-wifi --id <아이폰 UDID>
```

## 10. 여러 AI가 같이 작업하는 규칙

1. 한 번에 한 AI만 같은 파일을 고친다. 작업마다 git 브랜치를 나눈다.
2. 시작 전에 이 문서와 `git log`를 읽고, 끝나면 9번 체크와 아래 기록을 고친다.
3. [확정]은 사용자 허락 없이 바꾸지 않는다. [제안]을 바꾸면 이유를 기록한다.
4. 합치기 전에 `flutter analyze`와 `flutter test`를 통과시키고, 다른 AI가 검토한다.
5. 비밀키, `.env`, 실제 가족 일정은 저장소와 AI 대화에 넣지 않는다.

## 11. 사용자에게 물어볼 것 [미정]

- 휴대폰 달력에서 가져온 일정도 가족이 수정할 수 있게 할지 (지금은 불가로 제안)
- 나에게 공유된 가족 일정을 가족 이름을 끈 홈에도 보일지. 3번의 2항과 5항을 함께 지키면 이름을 켜도 새로 보이는 일정이 없다. 지금 홈 화면은 1번 [확정](처음엔 내 일정만)에 맞춰 이름을 켰을 때만 보인다.

## 작업 기록

| 날짜 | 작업자 | 내용 |
|---|---|---|
| 2026-12-22 | Claude | 목업, E2 아이콘, 명세 작성 |
| 2026-12-22 | Claude | 아이폰 1대와 가족 갤럭시 기준으로 로그인, 알림, 설치 방법 반영 |
| 2026-12-22 | Claude | 사용자 답변 반영(앱 이름, 초대 코드, 가족 수정 허용, 글로 보내기, 최대 10명). 주인을 구성원 ID로 변경, 공유 해제 감지와 반복 일정 규칙 추가, 달력 실험을 1단계로 이동 |
| 2026-12-22 | Claude | 0단계: Flutter 프로젝트와 아이콘 생성, Android 에뮬레이터 실행과 iOS 서명 없는 빌드 확인. 아이폰 7에 설치하고 사용자가 실행 확인 |
| 2026-12-23 | Claude | 2단계 중 홈 화면만 예시 데이터(`lib/sample_data.dart`)로 먼저 만듦. 회사 PC에 에뮬레이터가 없어 1단계 달력 실험은 뒤로 미룸. 가져오기·새 일정·상세 화면과 휴대폰 저장은 아직 없음. 공휴일은 날짜가 고정된 것만 표시 |
