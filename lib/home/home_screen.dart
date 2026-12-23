import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/event_store.dart';
import '../dates.dart';
import '../event/event_detail_sheet.dart';
import '../event/event_form_sheet.dart';
import '../models.dart';
import '../theme.dart';
import 'home_header.dart';
import 'month_grid.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.myId,
    required this.members,
    required this.store,
    this.today,
  });

  final String myId;
  final List<Member> members;
  final EventStore store;

  /// 테스트에서 날짜를 고정할 때만 넣는다.
  final DateTime? today;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime _selected = _today;
  late Set<String> _shown = {widget.myId};

  late final StreamSubscription<List<CalendarEvent>> _subscription;

  /// 아직 읽는 중이면 null.
  List<CalendarEvent>? _events;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _subscription = widget.store.watchEvents().listen(
      (events) => setState(() {
        _events = events;
        _loadFailed = false;
      }),
      onError: (Object error, StackTrace stack) {
        debugPrint('일정 읽기 실패: $error\n$stack');
        setState(() => _loadFailed = true);
      },
    );
  }

  @override
  void dispose() {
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
  bool get _allOn => widget.members.every((m) => _shown.contains(m.id));

  void _moveMonth(int delta) => setState(
    () => _selected = DateTime(_selected.year, _selected.month + delta),
  );

  void _toggleMember(String id) => setState(() {
    _shown = _shown.contains(id) ? _shown.difference({id}) : {..._shown, id};
  });

  void _toggleAll() => setState(() {
    _shown = _allOn ? {widget.myId} : {for (final m in widget.members) m.id};
  });

  String get _viewingLabel {
    if (_shown.length == 1 && _shown.contains(widget.myId)) return '내 일정만';
    if (_allOn) return '가족 모두';
    final names = aliasesOf(widget.members, _shown);
    return names.isEmpty ? '선택 없음' : names;
  }

  Future<void> _addEvent() async {
    final event = await showNewEventSheet(
      context,
      date: _selected,
      myId: widget.myId,
      members: widget.members,
    );
    if (event == null) return;
    if (!await _write(() => widget.store.saveEvent(event)) || !mounted) return;
    // 방금 만든 일정이 바로 보이게 그 날짜로 옮기고 내 일정을 켠다.
    setState(() {
      _selected = dateOnly(event.start);
      _shown = {..._shown, widget.myId};
    });
    final names = aliasesOf(widget.members, event.sharedWith);
    _say(names.isEmpty ? '일정을 저장했어요' : '$names에게 공유했어요');
  }

  Future<void> _openEvent(CalendarEvent opened) async {
    var event = opened;
    final action = await showEventDetailSheet(
      context,
      event: event,
      myId: widget.myId,
      members: widget.members,
      onChanged: (e) {
        event = e;
        unawaited(_write(() => widget.store.saveEvent(e)));
      },
    );
    if (action == null || !mounted) return;
    switch (action) {
      case EventAction.edit:
        final edited = await showEditEventSheet(context, event);
        if (edited == null) return;
        if (!await _write(() => widget.store.saveEvent(edited)) || !mounted) {
          return;
        }
        setState(() => _selected = dateOnly(edited.start));
        _say('일정을 수정했어요');
      case EventAction.delete:
        if (!await _write(() => widget.store.deleteEvent(event.id)) ||
            !mounted) {
          return;
        }
        _say('일정을 삭제했어요');
      case EventAction.send:
        final box = context.findRenderObject()! as RenderBox;
        await SharePlus.instance.share(
          ShareParams(
            text: event.shareText,
            // iOS는 공유 창이 나올 위치가 없으면 실패할 수 있다.
            sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          ),
        );
    }
  }

  // TODO: 가져오기 화면을 만들면 그 화면으로 연결한다.
  void _notReady(String name) => _say('$name 화면은 아직 준비 중이에요.');

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final membersById = {for (final m in widget.members) m.id: m};
    final byDay = <DateTime, List<CalendarEvent>>{};
    for (final e in visibleEvents(
      _events ?? const [],
      myId: widget.myId,
      shownMemberIds: _shown,
    )) {
      byDay.putIfAbsent(dateOnly(e.start), () => []).add(e);
    }
    final agenda = byDay[_selected] ?? const <CalendarEvent>[];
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
              members: widget.members,
              shownMemberIds: _shown,
              allOn: _allOn,
              onMoveMonth: _moveMonth,
              onToggleMember: _toggleMember,
              onToggleAll: _toggleAll,
              onImport: () => _notReady('가져오기'),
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
                                owner: membersById[agenda[i].ownerId]!,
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

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({
    required this.event,
    required this.owner,
    required this.onTap,
  });

  final CalendarEvent event;
  final Member owner;
  final VoidCallback onTap;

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
                      '${event.timeLabel} · ${owner.alias}',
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
                    color: FamoColors.sharedBadge,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '공유됨',
                    style: TextStyle(
                      fontSize: 12,
                      height: 2,
                      fontWeight: FontWeight.w600,
                      color: FamoColors.primary,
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
