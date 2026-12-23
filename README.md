# famo

가족 공유 달력 앱. 기준 문서는 [docs/HANDOFF.md](docs/HANDOFF.md)다. 지금 상태와 다음 할 일은 그 문서의 0번에 있다.

## 화면

| 홈 | 가족 일정 | 새 일정 |
|---|---|---|
| <img src="docs/preview/home.png" width="240" alt="내 일정만 보이는 월 달력"> | <img src="docs/preview/family.png" width="240" alt="가족 일정을 모두 켠 월 달력"> | <img src="docs/preview/new_event.png" width="240" alt="이름, 날짜, 장소, 메모, 함께 볼 가족을 적는 창"> |

| 일정 상세 | 휴대폰 달력 가져오기 | 달 고르기 |
|---|---|---|
| <img src="docs/preview/detail.png" width="240" alt="시간, 장소, 메모와 삭제, 수정, 글로 보내기 버튼"> | <img src="docs/preview/import.png" width="240" alt="가져올 휴대폰 달력을 고르는 창"> | <img src="docs/preview/month_picker.png" width="240" alt="연도와 1~12월을 고르는 창"> |

| 가족 추가 | 가족 만들기 | 초대 코드 |
|---|---|---|
| <img src="docs/preview/family_start.png" width="240" alt="가족 만들기, 초대 코드로 들어가기, 휴대폰 다시 연결하기 중에서 고르는 창"> | <img src="docs/preview/family_create.png" width="240" alt="가족 이름과 내 이름을 적는 창"> | <img src="docs/preview/family_invite.png" width="240" alt="구성원 목록과 초대 코드, 복사와 보내기 버튼"> |

| 확인 요청이 왔을 때 | 확인하기 | 누가 확인했는지 보기 |
|---|---|---|
| <img src="docs/preview/confirm_home.png" width="240" alt="홈의 확인할 일정 표시"> | <img src="docs/preview/confirm_received.png" width="240" alt="받은 일정 상세의 확인했어요와 못 가요 버튼"> | <img src="docs/preview/confirm_status.png" width="240" alt="내 일정 상세의 가족별 답"> |

| 장소 자동완성 | 일정 알림 | |
|---|---|---|
| <img src="docs/preview/place_search.png" width="240" alt="장소 칸 아래에 뜬 추천 장소 두 곳"> | <img src="docs/preview/reminder.png" width="240" alt="시작할 때부터 하루 전까지 알림을 고르는 창"> | |

이미지 속 이름, 일정, 장소, 코드는 모두 예시다.

## 브라우저로 미리보기

휴대폰이나 에뮬레이터 없이 화면을 눌러볼 수 있다. Flutter 3.50 이상이 필요하다.

1. 미리보기 서버를 켠다.

   ```sh
   cd preview
   flutter pub get
   flutter run -d web-server --web-hostname 127.0.0.1 --web-port 47831
   ```

2. `is being served at` 문구가 나오면 크롬에서 <http://127.0.0.1:47831/phone.html>을 연다. 처음에는 화면이 뜰 때까지 조금 걸린다.
3. 코드를 고친 뒤에는 터미널에서 `R`을 누르고 브라우저를 새로고침한다.
4. 끌 때는 터미널에서 `q`를 누른다.

- 저장한 일정은 브라우저에 남는다. 처음 상태로 되돌리려면 브라우저에서 이 주소의 사이트 데이터를 지운다.
- 처음에는 혼자 쓰는 상태로 열린다. 예시 가족과 일정을 보려면 `가족 추가` → `초대 코드로 들어가기`에서 아무 글자나 10자리를 적는다. `AAAAA-AAAAA`는 틀린 코드로 처리한다.
- 예시 가족에 들어가 1분쯤 두면 엄마가 보낸 확인 요청(12월 26일 `김장 도와주기`)이 온다. 내가 확인을 요청하면 1분마다 가족이 한 명씩 답한 것처럼 바뀐다. 지우는 못 간다고 답한다.
- 장소 추천은 예시 가족에 들어간 뒤 새 일정의 장소 칸에 `한정`이나 `서울`을 적으면 나온다. 지어낸 장소 네 곳에서만 찾는다.
- 알림은 고르는 화면만 보이고 실제로 울리지는 않는다.
- 가족 서버와 휴대폰 달력은 가짜 데이터다. 실제 달력 연동과 공유 창은 휴대폰에서 확인한다.
- `--web-hostname 127.0.0.1`을 빼면 같은 네트워크의 다른 기기에서도 접속할 수 있게 열린다.
- 포트를 이미 쓰고 있다는 오류가 나면 `47831`을 다른 번호로 바꾼다.

## 휴대폰이나 에뮬레이터에서 실행

```sh
flutter pub get
flutter emulators --launch famo_api36   # 에뮬레이터 이름은 PC마다 다르다. flutter emulators로 확인한다
flutter run
```

가족 기능을 쓰려면 서버 주소가 필요하다. 서버를 만드는 방법은 [supabase/README.md](supabase/README.md)에 있다.
프로젝트 폴더에 `.env.json`을 만들고 실행하거나 빌드할 때 함께 넣는다. 이 파일은 git에 올라가지 않는다.

```json
{
  "SUPABASE_URL": "https://<프로젝트>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "<Publishable key>"
}
```

```sh
flutter run --dart-define-from-file=.env.json
```

앱이 꺼져 있을 때 오는 가족 알림에는 `android/app/google-services.json`도 필요하다. 이 파일도 git에 올라가지 않는다.

넣지 않아도 혼자 쓰는 기능은 모두 되고, `가족 추가`를 누르면 서버를 연결하지 않았다고 나온다.

갤럭시에 설치할 파일만 만들 때는 `flutter build apk --debug`를 실행한다.
결과는 `build/app/outputs/flutter-apk/app-debug.apk`에 생긴다.

## 코드를 고친 뒤

```sh
flutter analyze
flutter test
```

`lib/data/database.dart`의 표를 바꿨다면 `dart run build_runner build`로 `database.g.dart`를 다시 만든다.

## 다른 디스크(DAS)나 다른 맥으로 옮길 때

- 대상 디스크는 APFS로 포맷한다. exFAT에서는 실행 권한과 심볼릭 링크가 깨져 빌드가 실패할 수 있다.
- 폴더째 옮긴 뒤 `flutter clean && flutter pub get`을 한 번 실행한다. 기기별 경로 파일(`android/local.properties` 등)이 다시 만들어진다.
- Flutter, Android SDK, Xcode는 맥 내장 디스크에 둔다. 다른 맥이라면 새로 설치한다.
- 코드, 스크립트, 설정에는 `/Users/...`, `/Volumes/...` 같은 절대 경로를 쓰지 않는다.
- git에 없는 파일(`.env.json`, `android/app/google-services.json`, 서명 키)은 따로 옮긴다.
