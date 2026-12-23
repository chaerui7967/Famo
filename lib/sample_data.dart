import 'models.dart';

// 미리보기와 테스트에서만 쓰는 예시(목업과 같은 내용). 실제 앱에는 들어가지 않는다.

const sampleFamily = Family(
  id: 'sample',
  name: '우리집',
  myId: 'me',
  members: [
    Member(id: 'me', alias: '나', name: '채리', colorIndex: 0, isOwner: true),
    Member(id: 'mom', alias: '엄마', colorIndex: 1),
    Member(id: 'dad', alias: '아빠', colorIndex: 2),
    Member(id: 'jiwoo', alias: '지우', colorIndex: 3),
  ],
);

final sampleEvents = [
  _event('me', 3, '헬스 PT', 19),
  _event('me', 8, '팀 회의', 10),
  _event('me', 11, '송년회', 18, 30, {'mom'}),
  _event('me', 15, '팀 회의', 10),
  _event('me', 18, '친구 생일'),
  _event('me', 22, '팀 회의', 10),
  _event('me', 22, '치과 예약', 19, 30),
  _event('me', 25, '가족 저녁', 18, 0, {'mom', 'dad', 'jiwoo'}),
  _event('mom', 4, '요가', 11, 0, {'me'}),
  _event('mom', 14, '병원 검진', 9, 30, {'me'}),
  _event('mom', 22, '장보기', 14, 0, {'me'}),
  _event('mom', 28, '동창 모임', 12, 0, {'me'}),
  _event('dad', 6, '등산', 7, 0, {'me'}),
  _event('dad', 17, '부산 출장', null, 0, {'me'}),
  _event('dad', 22, '차 정비 찾기', 20, 0, {'me'}),
  _event('dad', 31, '해돋이 출발', 23, 0, {'me', 'mom', 'jiwoo'}),
  _event('jiwoo', 9, '기말시험', 9, 0, {'me'}),
  _event('jiwoo', 19, '공연 연습', 13, 0, {'me'}),
  _event('jiwoo', 23, '공연', 18, 0, {'me', 'mom', 'dad'}),
];

CalendarEvent _event(
  String ownerId,
  int day,
  String title, [
  int? hour,
  int minute = 0,
  Set<String> sharedWith = const {},
]) => CalendarEvent(
  id: 'sample-$ownerId-$day-$title',
  ownerId: ownerId,
  title: title,
  start: DateTime(2026, 12, day, hour ?? 0, minute),
  end: DateTime(2026, 12, day, hour == null ? 0 : hour + 1, minute),
  allDay: hour == null,
  sharedWith: sharedWith,
);
