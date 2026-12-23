import 'package:material_ui/material_ui.dart';

import '../data/family_server.dart';
import '../event/sheet.dart';
import '../models.dart';
import '../theme.dart';

/// 가족을 만들거나 들어가는 창. 들어간 가족을, 그냥 닫으면 null을 돌려준다.
/// [server]가 null이면 아직 서버를 연결하지 않은 앱이다.
Future<Family?> showFamilyStartSheet(
  BuildContext context,
  FamilyServer? server,
) => showFamoSheet(context, (_) => FamilyStartSheet(server: server));

enum _Step {
  choose('가족과 함께 쓰기'),
  create('가족 만들기'),
  join('초대 코드로 들어가기'),
  reconnect('휴대폰 다시 연결하기');

  const _Step(this.title);

  final String title;
}

class FamilyStartSheet extends StatefulWidget {
  const FamilyStartSheet({super.key, required this.server});

  final FamilyServer? server;

  @override
  State<FamilyStartSheet> createState() => _FamilyStartSheetState();
}

class _FamilyStartSheetState extends State<FamilyStartSheet> {
  final _familyName = TextEditingController();
  final _myName = TextEditingController();
  final _code = TextEditingController();
  _Step _step = _Step.choose;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _familyName.dispose();
    _myName.dispose();
    _code.dispose();
    super.dispose();
  }

  void _go(_Step step) => setState(() {
    _step = step;
    _error = null;
  });

  Future<void> _submit() async {
    final server = widget.server!;
    final familyName = _familyName.text.trim();
    final myName = _myName.text.trim();
    final code = _code.text.replaceAll(RegExp('[^A-Za-z0-9]'), '');

    final missing = switch (_step) {
      _Step.create when familyName.isEmpty => '가족 이름을 적어 주세요.',
      _Step.join ||
      _Step.reconnect when code.length != 10 => '코드 10자리를 모두 적어 주세요.',
      _Step.create || _Step.join when myName.isEmpty => '내 이름을 적어 주세요.',
      _ => null,
    };
    if (missing != null) {
      setState(() => _error = missing);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final family = _step == _Step.create
          ? await server.create(familyName: familyName, myName: myName)
          : await server.join(
              code,
              myName: _step == _Step.join ? myName : null,
            );
      if (mounted) Navigator.pop(context, family);
    } on FamilyException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.error.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // 뒤로 가기는 창을 닫기 전에 첫 화면으로 돌아간다. 처리 중에는 막는다.
    canPop: _step == _Step.choose && !_busy,
    onPopInvokedWithResult: (popped, _) {
      if (!popped && !_busy) _go(_Step.choose);
    },
    child: SheetBody(
      title: _step.title,
      onClose: _busy ? null : () => Navigator.pop(context),
      children: _step == _Step.choose ? _choices() : _form(),
    ),
  );

  List<Widget> _choices() {
    if (widget.server == null) {
      return const [SheetText('아직 서버를 연결하지 않은 앱이에요. 서버를 연결하면 가족과 함께 쓸 수 있어요.')];
    }
    return [
      const SheetText('가족은 10명까지예요. 지금까지 적은 일정은 그대로 남고, 공유하기 전까지는 나만 볼 수 있어요.'),
      const SizedBox(height: 16),
      _choice(_Step.create, Icons.home_outlined, '우리 가족에서 처음 쓰는 사람'),
      _choice(_Step.join, Icons.mail_outline, '가족에게 코드를 받은 사람'),
      _choice(_Step.reconnect, Icons.sync, '휴대폰을 바꿨거나 앱을 다시 깐 사람'),
    ];
  }

  Widget _choice(_Step step, IconData icon, String description) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: FamoColors.listBackground,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _go(step),
        leading: Icon(icon, color: FamoColors.primary),
        title: Text(
          step.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          description,
          style: const TextStyle(fontSize: 13, color: FamoColors.subText),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    ),
  );

  List<Widget> _form() => [
    if (_step == _Step.create)
      SheetTextField(
        label: '가족 이름',
        hint: '예: 우리집',
        controller: _familyName,
        maxLength: 30,
      )
    else
      SheetTextField(
        label: _step == _Step.join ? '초대 코드' : '재연결 코드',
        hint: '예: ABCDE-23456',
        controller: _code,
        maxLength: 20,
        code: true,
      ),
    const SizedBox(height: 14),
    if (_step == _Step.reconnect)
      const SheetText(
        '쓰던 휴대폰의 ‘가족 관리’에서 만들 수 있어요. 쓰던 휴대폰이 없으면 가족을 만든 사람에게 부탁하세요.',
      )
    else
      SheetTextField(
        label: '가족에게 보일 내 이름',
        hint: '예: 엄마',
        controller: _myName,
        maxLength: 20,
      ),
    const SizedBox(height: 16),
    if (_error != null) ...[
      Semantics(
        liveRegion: true,
        child: Text(
          _error!,
          style: const TextStyle(fontSize: 15, color: FamoColors.deleteText),
        ),
      ),
      const SizedBox(height: 12),
    ],
    Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _busy ? null : () => _go(_Step.choose),
            style: sheetButtonStyle,
            child: const Text('뒤로'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: _busy ? null : _submit,
            style: sheetButtonStyle,
            child: Text(
              _busy
                  ? '연결하는 중…'
                  : _step == _Step.create
                  ? '만들기'
                  : '들어가기',
            ),
          ),
        ),
      ],
    ),
  ];
}
