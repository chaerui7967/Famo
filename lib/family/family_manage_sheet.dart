import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/family_server.dart';
import '../event/sheet.dart';
import '../models.dart';
import '../share.dart';
import '../theme.dart';

/// 구성원을 보고 초대하거나 내보내는 창. 가족에서 나갔거나 가족을 없앴으면 true.
Future<bool?> showFamilyManageSheet(
  BuildContext context, {
  required Family family,
  required FamilyServer? server,
  required Future<Family> Function() refresh,
}) => showFamoSheet<bool>(
  context,
  (_) => FamilyManageSheet(family: family, server: server, refresh: refresh),
);

class FamilyManageSheet extends StatefulWidget {
  const FamilyManageSheet({
    super.key,
    required this.family,
    required this.server,
    required this.refresh,
  });

  final Family family;
  final FamilyServer? server;

  /// 창을 연 뒤 새 구성원을 받아 온다. 실패하면 지금 가족을 그대로 돌려준다.
  final Future<Family> Function() refresh;

  @override
  State<FamilyManageSheet> createState() => _FamilyManageSheetState();
}

class _FamilyManageSheetState extends State<FamilyManageSheet> {
  late Family _family = widget.family;
  bool _busy = false;
  String? _error;

  /// 방금 만든 코드. [_reconnecting]이 null이면 초대 코드다.
  String? _code;
  Member? _reconnecting;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final family = await widget.refresh();
    if (mounted) setState(() => _family = family);
  }

  Member get _me => _family.members.firstWhere((m) => m.id == _family.myId);

  Future<void> _create(Member? reconnecting) async {
    setState(() {
      _busy = true;
      _error = null;
      _code = null;
      _copied = false;
    });
    try {
      final code = reconnecting == null
          ? await widget.server!.createInvite()
          : await widget.server!.createReconnectCode(reconnecting.id);
      if (!mounted) return;
      setState(() {
        _code = code;
        _reconnecting = reconnecting;
      });
    } on FamilyException catch (e) {
      if (mounted) setState(() => _error = e.error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String content, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: FamoColors.deleteText,
              ),
              child: Text(action),
            ),
          ],
        ),
      ) ==
      true;

  /// 서버에 시키고 성공했는지 돌려준다.
  Future<bool> _ask(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _code = null;
    });
    try {
      await action();
      return true;
    } on FamilyException catch (e) {
      if (mounted) setState(() => _error = e.error.message);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Member member) async {
    final ok = await _confirm(
      '${member.alias}, 가족에서 내보낼까요?',
      '서로 공유한 일정이 더 이상 보이지 않아요. 각자 만든 일정은 각자 휴대폰에 남아요. '
          '다시 함께하려면 새로 초대해야 해요.',
      '내보내기',
    );
    if (!ok || !mounted) return;
    if (await _ask(() => widget.server!.removeMember(member.id))) {
      await _refresh();
    }
  }

  Future<void> _leave() async {
    final owner = _me.isOwner;
    final ok = owner
        ? await _confirm(
            '가족을 없앨까요?',
            '가족 모두의 연결이 끊기고 서로 공유한 일정이 사라져요. '
                '각자 만든 일정은 각자 휴대폰에 남아요. 되돌릴 수 없어요.',
            '없애기',
          )
        : await _confirm(
            '가족에서 나갈까요?',
            '내 일정은 휴대폰에 남고, 가족과 서로 공유한 일정은 더 이상 보이지 않아요. '
                '내 다른 휴대폰도 함께 나가요. 다시 들어오려면 새 초대 코드가 필요해요.',
            '나가기',
          );
    if (!ok || !mounted) return;
    final server = widget.server!;
    if (await _ask(owner ? server.deleteFamily : server.leave) && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = widget.server != null && !_busy;
    return SheetBody(
      title: _family.name,
      children: [
        for (final m in _family.members) _memberRow(m, canCreate),
        const SizedBox(height: 8),
        if (_code != null) _codeCard(),
        if (_error != null) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: const TextStyle(
                fontSize: 15,
                color: FamoColors.deleteText,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (!_me.isOwner)
          const SheetText('새 가족 초대는 가족을 만든 사람만 할 수 있어요.')
        else if (_family.members.length >= maxFamilyMembers)
          const SheetText('가족은 10명까지 함께할 수 있어요.')
        else
          FilledButton(
            onPressed: canCreate ? () => _create(null) : null,
            style: sheetButtonStyle,
            child: Text(_busy ? '잠시만요…' : '초대 코드 만들기'),
          ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: canCreate ? _leave : null,
          style: TextButton.styleFrom(
            foregroundColor: FamoColors.deleteText,
            minimumSize: const Size(0, 48),
          ),
          child: Text(_me.isOwner ? '가족 없애기' : '가족 나가기'),
        ),
      ],
    );
  }

  Widget _memberRow(Member m, bool canCreate) {
    final isMe = m.id == _family.myId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: m.color.solid,
            child: ExcludeSemantics(
              child: Text(
                m.initial,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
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
                  isMe && m.name.isNotEmpty ? '${m.name} (나)' : m.alias,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (m.isOwner)
                  const Text(
                    '가족을 만든 사람',
                    style: TextStyle(fontSize: 13, color: FamoColors.subText),
                  ),
              ],
            ),
          ),
          if (isMe || _me.isOwner)
            TextButton(
              key: ValueKey('reconnect-${m.id}'),
              onPressed: canCreate ? () => _create(m) : null,
              child: const Text('재연결 코드'),
            ),
          if (!isMe && _me.isOwner)
            IconButton(
              key: ValueKey('remove-${m.id}'),
              tooltip: '${m.alias} 내보내기',
              onPressed: canCreate ? () => _remove(m) : null,
              color: FamoColors.deleteText,
              icon: const Icon(Icons.person_remove_outlined),
            ),
        ],
      ),
    );
  }

  Widget _codeCard() {
    final target = _reconnecting;
    final notice = target == null
        ? '7일 안에 한 명만 쓸 수 있어요. 한 명마다 새로 만들어 주세요.'
        : '하루 안에 한 번만 쓸 수 있어요. 이 코드로 들어가면 ${target.alias}의 '
              '비공개 일정까지 볼 수 있으니 본인에게만 보내세요.';
    final message = target == null
        ? 'famo 가족 초대 코드: $_code\n'
              '앱에서 ‘가족 추가’ → ‘초대 코드로 들어가기’를 누르고 적어 주세요. '
              '7일 안에 한 번만 쓸 수 있어요.'
        : 'famo 재연결 코드: $_code\n'
              '앱에서 ‘가족 추가’ → ‘휴대폰 다시 연결하기’를 누르고 적어 주세요. '
              '하루 안에 한 번만 쓸 수 있어요. 다른 사람에게 알려주지 마세요.';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FamoColors.selectedDay,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetLabel(target == null ? '초대 코드' : '${target.alias} 재연결 코드'),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SelectableText(
              _code!,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 6),
          SheetText(notice),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _code!));
                    if (mounted) setState(() => _copied = true);
                  },
                  style: sheetButtonStyle,
                  child: Text(_copied ? '복사했어요' : '복사'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () => shareText(context, message),
                  style: sheetButtonStyle,
                  child: const Text('보내기'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
