import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';
import 'sheet.dart';

enum EventAction { edit, delete, send }

/// 일정 상세를 연다. 아래 버튼을 누르면 창을 닫고 그 동작을 돌려준다.
/// 공유 대상은 누르는 즉시 [onChanged]로 알린다.
Future<EventAction?> showEventDetailSheet(
  BuildContext context, {
  required CalendarEvent event,
  required String myId,
  required List<Member> members,
  required ValueChanged<CalendarEvent> onChanged,
}) => showFamoSheet(
  context,
  (_) => EventDetailSheet(
    event: event,
    myId: myId,
    members: members,
    onChanged: onChanged,
  ),
);

class EventDetailSheet extends StatefulWidget {
  const EventDetailSheet({
    super.key,
    required this.event,
    required this.myId,
    required this.members,
    required this.onChanged,
  });

  final CalendarEvent event;
  final String myId;
  final List<Member> members;
  final ValueChanged<CalendarEvent> onChanged;

  @override
  State<EventDetailSheet> createState() => _EventDetailSheetState();
}

class _EventDetailSheetState extends State<EventDetailSheet> {
  late CalendarEvent _event = widget.event;

  void _toggleShare(String id) {
    final shared = _event.sharedWith;
    setState(
      () => _event = _event.copyWith(
        sharedWith: shared.contains(id)
            ? shared.difference({id})
            : {...shared, id},
      ),
    );
    widget.onChanged(_event);
  }

  Future<void> _confirmDelete() async {
    final names = aliasesOf(widget.members, _event.sharedWith);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('일정을 삭제할까요?'),
        content: Text(
          names.isEmpty
              ? '삭제하면 되돌릴 수 없어요.'
              : '$names에게도 더 이상 보이지 않아요. 삭제하면 되돌릴 수 없어요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: FamoColors.deleteText),
            child: const Text('삭제하기'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.pop(context, EventAction.delete);
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.members.firstWhere((m) => m.id == _event.ownerId);
    // 삭제와 공유 대상 변경은 만든 사람만 한다(HANDOFF 3번).
    // TODO: 가족이 휴대폰 달력에서 가져온 일정은 수정도 막는다.
    final mine = _event.ownerId == widget.myId;
    final family = widget.members.where((m) => m.id != widget.myId).toList();

    return SheetBody(
      title: _event.title,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: owner.color.tint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _event.periodLabel,
                style: const TextStyle(
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${owner.alias}의 일정',
                style: const TextStyle(
                  fontSize: 14,
                  color: FamoColors.moreText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (mine && family.isNotEmpty) ...[
          SharePicker(
            family: family,
            selected: _event.sharedWith,
            onToggle: _toggleShare,
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            if (mine) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _confirmDelete,
                  style: sheetButtonStyle.copyWith(
                    foregroundColor: const WidgetStatePropertyAll(
                      FamoColors.deleteText,
                    ),
                    side: const WidgetStatePropertyAll(
                      BorderSide(color: FamoColors.holiday),
                    ),
                  ),
                  child: const Text('삭제'),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, EventAction.edit),
                style: sheetButtonStyle.copyWith(
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: FamoColors.primary),
                  ),
                ),
                child: const Text('수정'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, EventAction.send),
                style: sheetButtonStyle,
                child: const Text('글로 보내기'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
