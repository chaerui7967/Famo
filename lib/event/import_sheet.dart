import 'package:material_ui/material_ui.dart';

import '../data/calendar_sync.dart';
import '../data/phone_calendar.dart';
import '../theme.dart';
import 'sheet.dart';

/// 휴대폰 달력 가져오기를 연다. 연결한 달력 수를, 그냥 닫으면 null을 돌려준다.
Future<int?> showImportSheet(BuildContext context, CalendarSync sync) =>
    showFamoSheet(context, (_) => ImportSheet(sync: sync));

enum _Step { loading, askPermission, denied, choose, failed }

class ImportSheet extends StatefulWidget {
  const ImportSheet({super.key, required this.sync});

  final CalendarSync sync;

  @override
  State<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<ImportSheet> {
  _Step _step = _Step.loading;
  List<PhoneCalendarChoice> _choices = const [];
  final _selected = <String>{};
  bool _saving = false;
  bool _saveFailed = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // 설정에서 권한을 켜고 돌아오면 바로 이어간다.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_step == _Step.denied) _load(widget.sync.phone.permission);
      },
    );
    _load(widget.sync.phone.permission);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load(Future<PhonePermission> Function() permission) async {
    setState(() => _step = _Step.loading);
    _Step next;
    try {
      next = switch (await permission()) {
        PhonePermission.granted => _Step.choose,
        PhonePermission.notAsked => _Step.askPermission,
        PhonePermission.denied => _Step.denied,
      };
      if (next == _Step.choose) {
        _choices = await widget.sync.choices();
        final hasConnected = _choices.any((c) => c.connected);
        _selected
          ..clear()
          ..addAll([
            for (final c in _choices)
              if (hasConnected ? c.connected : c.info.suggested) c.info.id,
          ]);
      }
    } catch (error, stack) {
      debugPrint('휴대폰 달력 읽기 실패: $error\n$stack');
      next = _Step.failed;
    }
    if (mounted) setState(() => _step = next);
  }

  Future<void> _connect() async {
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      final selected = [
        for (final c in _choices)
          if (_selected.contains(c.info.id)) c.info,
      ];
      await widget.sync.connect(selected);
      if (mounted) Navigator.pop(context, selected.length);
    } catch (error, stack) {
      debugPrint('달력 가져오기 실패: $error\n$stack');
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SheetBody(
    title: '휴대폰 달력 가져오기',
    children: switch (_step) {
      _Step.loading => const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      _Step.askPermission => _message(
        '휴대폰 달력을 보려면 권한이 필요해요. 가져온 일정은 처음엔 나에게만 보여요.',
        '달력 불러오기',
        () => _load(widget.sync.phone.requestPermission),
      ),
      _Step.denied => _message(
        '달력 권한이 꺼져 있어요. 설정에서 famo의 캘린더 권한을 켜 주세요. 권한이 없어도 다른 기능은 쓸 수 있어요.',
        '설정 열기',
        widget.sync.phone.openSettings,
      ),
      _Step.failed => _message(
        '휴대폰 달력을 읽지 못했어요.',
        '다시 시도',
        () => _load(widget.sync.phone.permission),
      ),
      _Step.choose when _choices.isEmpty => _message(
        '휴대폰에 달력이 없어요.',
        '닫기',
        () => Navigator.pop(context),
      ),
      _Step.choose => _chooser(),
    },
  );

  List<Widget> _message(String text, String button, VoidCallback onPressed) => [
    _Paragraph(text),
    const SizedBox(height: 20),
    FilledButton(
      onPressed: onPressed,
      style: sheetButtonStyle,
      child: Text(button),
    ),
  ];

  List<Widget> _chooser() {
    final dropping = _choices.any(
      (c) => c.connected && !_selected.contains(c.info.id),
    );
    final String button;
    if (_saving) {
      button = '가져오는 중…';
    } else if (_selected.isNotEmpty) {
      button = '달력 ${_selected.length}개 가져오기';
    } else {
      button = dropping ? '연결 모두 풀기' : '가져오지 않기';
    }
    return [
      const _Paragraph('가져올 달력을 고르세요. 가져온 일정은 처음엔 나에게만 보여요.'),
      const SizedBox(height: 14),
      for (final c in _choices) ...[
        const Divider(height: 1, color: FamoColors.divider),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _selected.contains(c.info.id),
          onChanged: _saving
              ? null
              : (on) => setState(() {
                  on! ? _selected.add(c.info.id) : _selected.remove(c.info.id);
                }),
          title: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: c.info.color == null
                      ? FamoColors.primary
                      : Color(c.info.color!),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Expanded(
                child: Text(
                  c.info.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Text(
              '${c.info.account} · 일정 ${c.eventCount}개',
              style: const TextStyle(fontSize: 13, color: FamoColors.subText),
            ),
          ),
        ),
      ],
      const SizedBox(height: 8),
      if (dropping) ...[
        const _Paragraph(
          '체크를 푼 달력의 일정은 famo에서 사라지고 공유도 풀려요. 휴대폰 달력에는 그대로 있어요.',
        ),
        const SizedBox(height: 12),
      ],
      if (_saveFailed) ...[
        const Text(
          '가져오지 못했어요. 다시 시도해 주세요.',
          style: TextStyle(fontSize: 15, color: FamoColors.deleteText),
        ),
        const SizedBox(height: 12),
      ],
      FilledButton(
        onPressed: _saving ? null : _connect,
        style: sheetButtonStyle,
        child: Text(button),
      ),
    ];
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 15,
      height: 22 / 15,
      color: FamoColors.moreText,
    ),
  );
}
