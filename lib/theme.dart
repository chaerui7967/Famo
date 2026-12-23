import 'package:material_ui/material_ui.dart';

/// 색은 docs/HANDOFF.md 2번 표를 따른다.
abstract final class FamoColors {
  static const primary = Color(0xFF2F3FC4);
  static const accent = Color(0xFFFFC93C);
  static const text = Color(0xFF191C33);
  static const subText = Color(0xFF565B78);
  static const listBackground = Color(0xFFF1F2F8);
  static const divider = Color(0xFFE6E8F2);

  static const headerButton = Color(0xFF4555D6);
  static const headerSubText = Color(0xFFD9DEFC);
  static const holiday = Color(0xFFC4264F);
  static const deleteText = Color(0xFFB01F45);
  static const outsideMonth = Color(0xFF6D7290);
  static const selectedDay = Color(0xFFECEEFB);
  static const moreText = Color(0xFF434863);
  static const fieldBorder = Color(0xFF8B90AD);
  static const barrier = Color(0x8C121530);
  static const sharedBadge = Color(0xFFE7E9FB);
}

class MemberColor {
  const MemberColor(this.solid, this.tint, this.text);

  final Color solid;
  final Color tint;
  final Color text;
}

/// `members.color_index` 순서. 가족은 최대 10명이다.
const memberColors = [
  MemberColor(Color(0xFF2F3FC4), Color(0xFFDFE3FB), Color(0xFF2331A0)),
  MemberColor(Color(0xFFB8285A), Color(0xFFFBDCE7), Color(0xFF8F1A43)),
  MemberColor(Color(0xFF0B7068), Color(0xFFCFEEEA), Color(0xFF07544E)),
  MemberColor(Color(0xFFA84A08), Color(0xFFFFE3C9), Color(0xFF823703)),
  MemberColor(Color(0xFF7A35B0), Color(0xFFEEDDFA), Color(0xFF5B2189)),
  MemberColor(Color(0xFF1F6FA8), Color(0xFFD3E9F8), Color(0xFF11507D)),
  MemberColor(Color(0xFF4F7212), Color(0xFFE3F0C8), Color(0xFF3A560A)),
  MemberColor(Color(0xFF7A5200), Color(0xFFF6E7B8), Color(0xFF5E3F00)),
  MemberColor(Color(0xFFA3279B), Color(0xFFF9D9F6), Color(0xFF7B1875)),
  MemberColor(Color(0xFF4A5568), Color(0xFFE1E5EC), Color(0xFF343D4C)),
];

const famoFont = 'IBMPlexSansKR';

ThemeData famoTheme() => ThemeData(
  fontFamily: famoFont,
  scaffoldBackgroundColor: FamoColors.listBackground,
  colorScheme: ColorScheme.fromSeed(
    seedColor: FamoColors.primary,
    primary: FamoColors.primary,
    onSurface: FamoColors.text,
  ),
);
