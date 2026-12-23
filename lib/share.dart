import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// 휴대폰 공유 창(카카오톡 등)으로 글을 보낸다.
Future<void> shareText(BuildContext context, String text) async {
  final box = context.findRenderObject()! as RenderBox;
  await SharePlus.instance.share(
    ShareParams(
      text: text,
      // iOS는 공유 창이 나올 위치가 없으면 실패할 수 있다.
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}
