import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../data/calendar_sync.dart';
import '../data/event_store.dart';
import '../data/event_sync.dart';
import '../data/family_server.dart';
import '../data/phone_calendar.dart';
import '../dates.dart';
import '../event/event_detail_sheet.dart';
import '../event/event_form_sheet.dart';
import '../event/import_sheet.dart';
import '../event/place_field.dart';
import '../family/family_manage_sheet.dart';
import '../family/family_start_sheet.dart';
import '../models.dart';
import '../notifications/notifications.dart';
import '../notifications/reminders.dart';
import '../share.dart';
import '../theme.dart';
import 'home_header.dart';
import 'month_grid.dart';
import 'month_picker.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.family,
    required this.store,
    required this.phone,
    this.server,
    this.notifications,
    this.today,
  });

  /// 처음 보여줄 가족. 그 뒤로는 화면이 직접 갱신한다.
  final Family family;
  final EventStore store;
  final PhoneCalendar phone;

  /// 서버를 연결하지 않은 앱이면 null.
  final FamilyServer? server;

  /// 알림을 쓸 수 없는 곳이면 null.
  final Notifications? notifications;

  /// 테스트에서 날짜를 고정할 때만 넣는다.
  final DateTime? today;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime _selected = _today;
  late Family _family = widget.family;
  late Set<String> _shown = {_family.myId};

  late final StreamSubscription<List<CalendarEvent>> _subscription;
  late final AppLifecycleListener _lifecycle;

  /// 서버를 연결하지 않은 앱이면 null.
  late final EventSync? _eventSync = switch (widget.server) {
    final server? => EventSync(store: widget.store, server: server),
    null => null,
  };

  /// 마지막으로 가족과 일정을 주고받는 데 실패했는지.
  bool _syncFailed = false;
  Timer? _polling;

  late final StreamSubscription<String>? _opened;
  late final StreamSubscription<void>? _received;

  /// 마지막으로 휴대폰에 예약한 알림.
  List<Reminder>? _reminders;
  Future<void> _scheduling = Future.value();

  /// 이번에 앱을 켠 뒤 서버에 이 휴대폰을 등록했는지.
  bool _phoneRegistered = false;

  CalendarSync get _sync => CalendarSync(
    phone: widget.phone,
    store: widget.store,
    myId: _family.myId,
  );

  /// 아직 읽는 중이면 null.
  List<CalendarEvent>? _events;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _subscription = widget.store.watchEvents().listen(
      (events) {
        setState(() {
          _events = events;
          _loadFailed = false;
        });
        _scheduleReminders();
      },
      onError: (Object error, StackTrace stack) {
        debugPrint('일정 읽기 실패: $error\n$stack');
        setState(() => _loadFailed = true);
      },
    );
    // 앱을 열 때와 다시 앞으로 가져올 때 가족과 휴대폰 달력을 읽는다.
    _lifecycle = AppLifecycleListener(
      onResume: _refresh,
      onHide: () => _polling?.cancel(),
    );
    _opened = widget.notifications?.opened.listen(_openFromNotification);
    _received = widget.notifications?.received.listen((_) => _receive());
    _refresh();
  }

  Future<void> _refresh() async {
    _startPolling();
    // 지난 알림이 빠진 만큼 뒤의 알림을 채운다.
    _scheduleReminders();
    // 휴대폰 달력은 바로 읽히므로 인터넷을 기다리지 않게 먼저 읽는다.
    await _refreshPhone();
    if (mounted) await _receive();
  }

  /// 앱을 보고 있는 동안 가족이 바꾼 일정을 1분마다 받는다.
  void _startPolling() {
    if (widget.server == null) return;
    _polling?.cancel();
    _polling = Timer.periodic(const Duration(minutes: 1), (_) => _receive());
  }

  Future<void> _receive() async {
    await _refreshFamily();
    await _syncEvents();
    await _registerPhone();
  }

  /// 앱이 꺼져 있어도 가족 소식을 받게 서버에 알린다. 실패하면 다음에 다시 한다.
  Future<void> _registerPhone() async {
    final server = widget.server;
    if (_phoneRegistered || server == null || _family.isSolo) return;
    try {
      final token = await widget.notifications?.pushToken();
      if (token != null) await server.registerPushToken(token);
      _phoneRegistered = true;
    } catch (error) {
      debugPrint('알림 받을 휴대폰 등록 실패: $error');
    }
  }

  void _scheduleReminders() {
    final notifications = widget.notifications;
    final events = _events;
    if (notifications == null || events == null) return;
    final reminders = upcomingReminders(events, DateTime.now());
    if (listEquals(reminders, _reminders)) return;
    _reminders = reminders;
    // 지우고 다시 거는 일이 겹치지 않게 차례로 한다.
    _scheduling = _scheduling.then((_) async {
      try {
        await notifications.schedule(reminders);
      } catch (error, stack) {
        debugPrint('알림 예약 실패: $error\n$stack');
        _reminders = null;
      }
    });
  }

  /// 알림을 처음 쓸 때 권한을 묻는다.
  Future<void> _askNotifications() async {
    final allowed = await widget.notifications?.requestPermission();
    if (allowed == false && mounted) {
      _say('휴대폰 설정에서 famo 알림을 켜면 알려 드릴 수 있어요');
    }
  }

  Future<void> _openFromNotification(String eventId) async {
    // 가족이 방금 바꾼 내용을 받아서 연다. 인터넷이 느리면 있는 것으로 연다.
    await _receive().timeout(const Duration(seconds: 5), onTimeout: () {});
    final events = await widget.store.watchEvents().first;
    // 적던 일정이 사라지지 않게 다른 창이 열려 있으면 그대로 둔다.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final event = events.where((e) => e.id == eventId).firstOrNull;
    if (event == null || !_family.members.any((m) => m.id == event.ownerId)) {
      _say('지워졌거나 더는 공유되지 않는 일정이에요');
      return;
    }
    await _openOnItsDay(event);
  }

  /// 가족과 일정을 주고받는다. 혼자 쓰는 중이면 아무 일도 하지 않는다.
  Future<void> _syncEvents() async {
    final sync = _eventSync;
    if (sync == null || _family.isSolo || !mounted) return;
    var failed = false;
    try {
      await sync.run(_family.myId);
    } catch (error, stack) {
      debugPrint('일정 동기화 실패: $error\n$stack');
      failed = true;
    }
    if (mounted && failed != _syncFailed) setState(() => _syncFailed = failed);
  }

  Future<void> _retrySync() async {
    await _receive();
    if (!mounted) return;
    _say(
      _syncFailed ? '아직 연결하지 못했어요. 인터넷이 되면 자동으로 다시 보낼게요.' : '가족 일정을 새로 받았어요',
    );
  }

  /// 새로 들어온 가족이나 바뀐 이름을 받아 온다.
  Future<void> _refreshFamily() async {
    final server = widget.server;
    if (server == null) return;
    final before = _family.id;
    try {
      final family = await server.fetch();
      // 기다리는 사이에 가족에 들어갔거나 나갔으면 이미 지난 답이다.
      if (!mounted || _family.id != before) return;
      if (family != null) {
        await _useFamily(family);
      } else if (!_family.isSolo &&
          (ModalRoute.of(context)?.isCurrent ?? true)) {
        // 다른 창이 열려 있으면 보던 가족이 갑자기 없어지지 않게 다음에 한다.
        await _leaveFamily('가족 연결이 끊겼어요. 내 일정은 그대로 있어요');
      }
    } catch (error) {
      // 인터넷이 없으면 저장해 둔 가족을 그대로 쓴다.
      debugPrint('가족 새로고침 실패: $error');
    }
  }

  Future<void> _useFamily(Family family) async {
    await widget.store.saveFamily(family);
    if (!mounted) return;
    setState(() {
      final sameMe = family.myId == _family.myId;
      _family = family;
      // 가족에 처음 들어가면 내 일정만 켠 상태로 시작한다.
      _shown = sameMe
          ? _shown.intersection({for (final m in family.members) m.id})
          : {family.myId};
    });
  }

  /// 서버에서 가족과 끊긴 뒤 이 휴대폰도 혼자 쓰는 상태로 되돌린다.
  Future<void> _leaveFamily(String message) async {
    final before = _family.id;
    // 끊기기 전에 받던 가족 일정이 뒤늦게 저장되지 않게 한다.
    await _eventSync?.idle();
    if (!mounted || _family.id != before) return;
    if (!await _write(widget.store.leaveFamily) || !mounted) return;
    setState(() {
      _family = Family.solo;
      _shown = {Family.soloId};
      _syncFailed = false;
      _phoneRegistered = false;
    });
    _say(message);
  }

  Future<void> _openFamily() async {
    if (_family.isSolo) {
      final joined = await showFamilyStartSheet(context, widget.server);
      if (joined == null) return;
      if (!await _write(() => _useFamily(joined)) || !mounted) return;
      _say('${joined.name} 가족이 됐어요');
      unawaited(_syncEvents());
      unawaited(_registerPhone());
      await _askNotifications();
      if (!mounted) return;
      // 가족을 만든 직후에는 바로 초대할 수 있게 이어서 연다.
      if (joined.members.length > 1) return;
    }
    final deletes = _family.members.first.isOwner;
    final left = await showFamilyManageSheet(
      context,
      family: _family,
      server: widget.server,
      refresh: () async {
        await _refreshFamily();
        return _family;
      },
    );
    if (!mounted) return;
    if (left == true) {
      await _leaveFamily(deletes ? '가족을 없앴어요' : '가족에서 나왔어요');
    } else {
      // 내보낸 사람의 일정을 바로 지운다.
      unawaited(_receive());
    }
  }

  Future<void> _refreshPhone() async {
    try {
      await _sync.refresh();
    } catch (error, stack) {
      // 사용자가 시킨 일이 아니라 조용히 넘긴다. 다음에 다시 읽는다.
      debugPrint('휴대폰 달력 읽기 실패: $error\n$stack');
    }
  }

  @override
  void dispose() {
    _polling?.cancel();
    _lifecycle.dispose();
    _opened?.cancel();
    _received?.cancel();
    _subscription.cancel();
    super.dispose();
  }

  /// 저장소에 쓰고 성공했는지 돌려준다. 실패하면 사용자에게 알린다.
  Future<bool> _write(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (error, stack) {
      debugPrint('일정 저장 실패: $error\n$stack');
      if (mounted) _say('저장하지 못했어요. 다시 시도해 주세요.');
      return false;
    }
  }

  DateTime get _today => dateOnly(widget.today ?? DateTime.now());
  bool get _allOn => _family.members.every((m) => _shown.contains(m.id));

  void _moveMonth(int delta) => setState(
    () => _selected = DateTime(_selected.year, _selected.month + delta),
  );

  Future<void> _pickMonth() async {
    final picked = await showMonthPicker(
      context,
      month: _selected,
      today: _today,
    );
    if (picked != null && mounted) setState(() => _selected = picked);
  }

  void _toggleMember(String id) => setState(() {
    _shown = _shown.contains(id) ? _shown.difference({id}) : {..._shown, id};
  });

  void _toggleAll() => setState(() {
    _shown = _allOn ? {_family.myId} : {for (final m in _family.members) m.id};
  });

  String get _viewingLabel {
    if (_shown.length == 1 && _shown.contains(_family.myId)) return '내 일정만';
    if (_allOn) return '가족 모두';
    final names = aliasesOf(_family.members, _shown);
    return names.isEmpty ? '선택 없음' : names;
  }

  /// 장소 검색은 가족 서버를 거친다. 혼자 쓰면 서버를 부르지 않는다.
  PlaceSearch? get _searchPlaces =>
      _family.isSolo ? null : widget.server?.searchPlaces;

  Future<void> _addEvent() async {
    final event = await showNewEventSheet(
      context,
      date: _selected,
      myId: _family.myId,
      members: _family.members,
      searchPlaces: _searchPlaces,
      canRemind: widget.notifications != null,
    );
    if (event == null) return;
    if (!await _write(() => widget.store.saveEvent(event)) || !mounted) return;
    // 방금 만든 일정이 바로 보이게 그 날짜로 옮기고 내 일정을 켠다.
    setState(() {
      _selected = dateOnly(event.start);
      _shown = {..._shown, _family.myId};
    });
    unawaited(_syncEvents());
    final names = aliasesOf(_family.members, event.sharedWith);
    _say(
      names.isEmpty
          ? '일정을 저장했어요'
          : event.confirmRequested.isEmpty
          ? '$names에게 공유했어요'
          : '$names에게 공유하고 확인을 요청했어요',
    );
    if (event.reminder != null) await _askNotifications();
  }

  Future<void> _openEvent(CalendarEvent opened) async {
    var event = opened;
    final action = await showEventDetailSheet(
      context,
      event: event,
      myId: _family.myId,
      members: _family.members,
      onChanged: (e) {
        event = e.copyWith(reminder: () => event.reminder);
        unawaited(_write(() => widget.store.setShares(e.id, e.sharedWith)));
      },
      onReminder: widget.notifications == null
          ? null
          : (minutes) async {
              event = event.copyWith(reminder: () => minutes);
              final saved = await _write(
                () => widget.store.setReminder(event.id, minutes),
              );
              if (saved && minutes != null) await _askNotifications();
            },
    );
    // 공유 대상을 잘못 눌렀다가 되돌릴 수 있게 창을 닫은 뒤에 보낸다.
    if (action == null || action == EventAction.send) {
      unawaited(_syncEvents());
    }
    if (action == null || !mounted) return;
    switch (action) {
      case EventAction.edit:
        final edited = await showEditEventSheet(
          context,
          event,
          searchPlaces: _searchPlaces,
        );
        if (edited == null) {
          unawaited(_syncEvents());
          return;
        }
        if (!await _write(() => widget.store.saveEvent(edited)) || !mounted) {
          return;
        }
        unawaited(_syncEvents());
        setState(() => _selected = dateOnly(edited.start));
        final asksAgain =
            edited.ownerId == _family.myId &&
            edited.confirmRequested.isNotEmpty &&
            !edited.samePeriodAs(event);
        _say(asksAgain ? '일정을 수정했어요. 가족에게 다시 확인받을게요' : '일정을 수정했어요');
      case EventAction.delete:
        if (!await _write(() => widget.store.deleteEvent(event.id)) ||
            !mounted) {
          return;
        }
        unawaited(_syncEvents());
        _say('일정을 삭제했어요');
      case EventAction.confirm || EventAction.decline:
        final declined = action == EventAction.decline;
        if (!await _write(
              () => widget.store.answerEvent(
                event.id,
                _family.myId,
                declined: declined,
              ),
            ) ||
            !mounted) {
          return;
        }
        unawaited(_syncEvents());
        _say(declined ? '가족에게 못 간다고 알려 줄게요' : '가족에게 확인했다고 알려 줄게요');
      case EventAction.requestConfirm:
        final ids = event.sharedWith.difference(event.confirmRequested);
        if (!await _write(
              () => widget.store.requestConfirmation(event.id, ids),
            ) ||
            !mounted) {
          return;
        }
        unawaited(_syncEvents());
        _say('${aliasesOf(_family.members, ids)}에게 확인을 요청했어요');
      case EventAction.remind:
        final ids = event.unanswered;
        if (!await _write(
              () => widget.store.requestConfirmation(event.id, ids),
            ) ||
            !mounted) {
          return;
        }
        unawaited(_syncEvents());
        _say('${aliasesOf(_family.members, ids)}에게 다시 요청했어요');
      case EventAction.send:
        await shareText(context, event.shareText);
    }
  }

  /// 내가 아직 답하지 않은 확인 요청. 지난 것은 빼고 가까운 순서로 둔다.
  /// 놓치지 않게 이름을 꺼 둔 가족의 일정도 넣는다.
  List<CalendarEvent> get _toConfirm {
    final memberIds = {for (final m in _family.members) m.id};
    return [
      for (final e in _events ?? const <CalendarEvent>[])
        if (e.waitsFor(_family.myId) &&
            memberIds.contains(e.ownerId) &&
            !e.lastDay.isBefore(_today))
          e,
    ]..sort((a, b) => a.start.compareTo(b.start));
  }

  Future<void> _openOnItsDay(CalendarEvent event) {
    setState(() {
      _selected = dateOnly(event.start);
      _shown = {..._shown, event.ownerId};
    });
    return _openEvent(event);
  }

  Future<void> _openImport() async {
    final count = await showImportSheet(context, _sync);
    if (count == null || !mounted) return;
    unawaited(_syncEvents());
    _say(count == 0 ? '연결한 달력이 없어요' : '달력 $count개를 연결했어요');
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final membersById = {for (final m in _family.members) m.id: m};
    final cells = monthCells(_selected);
    final byDay = <DateTime, List<CalendarEvent>>{};
    for (final e in visibleEvents(
      _events ?? const [],
      myId: _family.myId,
      shownMemberIds: _shown,
    )) {
      // 여러 날에 걸친 일정은 화면에 보이는 날마다 넣는다.
      final start = dateOnly(e.start);
      final last = e.lastDay;
      for (final day in cells) {
        if (!day.isBefore(start) && !day.isAfter(last)) {
          byDay.putIfAbsent(day, () => []).add(e);
        }
      }
    }
    final agenda = byDay[_selected] ?? const <CalendarEvent>[];
    final toConfirm = _toConfirm;
    final emptyMessage = _loadFailed
        ? '일정을 불러오지 못했어요. 앱을 다시 열어 주세요.'
        : _events == null
        ? ''
        : '일정이 없어요. + 버튼으로 추가해 보세요.';

    return Scaffold(
      floatingActionButton: SizedBox.square(
        dimension: 60,
        child: FloatingActionButton(
          tooltip: '새 일정',
          backgroundColor: FamoColors.accent,
          foregroundColor: FamoColors.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onPressed: _addEvent,
          child: const Icon(Icons.add, size: 30),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeHeader(
              month: _selected,
              members: _family.members,
              shownMemberIds: _shown,
              allOn: _allOn,
              onMoveMonth: _moveMonth,
              onPickMonth: _pickMonth,
              onToggleMember: _toggleMember,
              onToggleAll: _toggleAll,
              onImport: _openImport,
              isSolo: _family.isSolo,
              onFamily: _openFamily,
            ),
            MonthGrid(
              month: _selected,
              selected: _selected,
              today: _today,
              eventsByDay: byDay,
              membersById: membersById,
              // 작은 휴대폰에서도 아래 목록이 보이게 달력 높이를 제한한다.
              maxHeight: math.max(264, constraints.maxHeight * 0.45),
              onSelect: (d) => setState(() => _selected = d),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          dayLabel(_selected),
                          style: const TextStyle(
                            fontSize: 18,
                            height: 24 / 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _viewingLabel,
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: FamoColors.subText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_syncFailed) _SyncFailedNote(onRetry: _retrySync),
                    if (toConfirm.isNotEmpty)
                      _ToConfirmCard(
                        event: toConfirm.first,
                        count: toConfirm.length,
                        from: membersById[toConfirm.first.ownerId]!,
                        onTap: () => _openOnItsDay(toConfirm.first),
                      ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        // 마지막 일정이 + 버튼에 가리지 않게 한다.
                        padding: EdgeInsets.only(
                          bottom: 84 + MediaQuery.paddingOf(context).bottom,
                        ),
                        itemCount: math.max(1, agenda.length),
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => agenda.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                child: Text(
                                  emptyMessage,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: FamoColors.subText,
                                  ),
                                ),
                              )
                            : _AgendaTile(
                                event: agenda[i],
                                day: _selected,
                                owner: membersById[agenda[i].ownerId]!,
                                myId: _family.myId,
                                onTap: () => _openEvent(agenda[i]),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncFailedNote extends StatelessWidget {
  const _SyncFailedNote({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onRetry,
    borderRadius: BorderRadius.circular(8),
    child: const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 18, color: FamoColors.deleteText),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              '가족과 연결이 안 돼요. 눌러서 다시 시도',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, color: FamoColors.deleteText),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ToConfirmCard extends StatelessWidget {
  const _ToConfirmCard({
    required this.event,
    required this.count,
    required this.from,
    required this.onTap,
  });

  /// 가장 가까운 일정.
  final CalendarEvent event;
  final int count;
  final Member from;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Material(
      color: FamoColors.accent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.how_to_reg_outlined, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '확인할 일정 $count개 · ${from.alias} · ${event.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, size: 22),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({
    required this.event,
    required this.day,
    required this.owner,
    required this.myId,
    required this.onTap,
  });

  final String myId;
  final CalendarEvent event;
  final DateTime day;
  final Member owner;
  final VoidCallback onTap;

  String get _badge {
    if (event.waitsFor(myId)) return '확인 필요';
    final asked = event.confirmRequested.length;
    if (event.ownerId != myId) {
      return event.declined.contains(myId) ? '못 가요' : '공유됨';
    }
    if (asked == 0) return '공유됨';
    // 자리가 좁아 못 오는 사람이 있다는 것을 먼저 알린다. 나머지는 상세에 있다.
    final declined = event.declined.length;
    return declined > 0
        ? '못 가요 $declined'
        : '확인 ${event.confirmed.length}/$asked';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: owner.color.solid,
                  child: Text(
                    owner.initial,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 22 / 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${event.timeLabelOn(day)} · ${owner.alias}'
                      '${event.place.isEmpty ? '' : ' · ${event.place}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        color: FamoColors.subText,
                      ),
                    ),
                  ],
                ),
              ),
              if (event.sharedWith.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  decoration: BoxDecoration(
                    color: event.waitsFor(myId)
                        ? FamoColors.accent
                        : FamoColors.sharedBadge,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _badge,
                    style: TextStyle(
                      fontSize: 12,
                      height: 2,
                      fontWeight: FontWeight.w600,
                      color: event.waitsFor(myId)
                          ? FamoColors.text
                          : event.declined.isNotEmpty
                          ? FamoColors.deleteText
                          : FamoColors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
