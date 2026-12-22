import 'package:famo/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('앱이 열린다', (tester) async {
    await tester.pumpWidget(const FamoApp());
    expect(find.text('famo 준비 중'), findsOneWidget);
  });
}
