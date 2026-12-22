# famo

가족 공유 달력 앱. 기준 문서는 [docs/HANDOFF.md](docs/HANDOFF.md)다.

## 실행

```sh
flutter pub get
flutter emulators --launch famo_api36
flutter run
```

## 다른 디스크(DAS)나 다른 맥으로 옮길 때

- 대상 디스크는 APFS로 포맷한다. exFAT에서는 실행 권한과 심볼릭 링크가 깨져 빌드가 실패할 수 있다.
- 폴더째 옮긴 뒤 `flutter clean && flutter pub get`을 한 번 실행한다. 기기별 경로 파일(`android/local.properties` 등)이 다시 만들어진다.
- Flutter, Android SDK, Xcode는 맥 내장 디스크에 둔다. 다른 맥이라면 새로 설치한다.
- 코드, 스크립트, 설정에는 `/Users/...`, `/Volumes/...` 같은 절대 경로를 쓰지 않는다.
- git에 없는 비밀 파일(`.env`, 서명 키)은 따로 옮긴다.
