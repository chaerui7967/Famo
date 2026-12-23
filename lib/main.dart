import 'package:material_ui/material_ui.dart';

import 'home/home_screen.dart';
import 'sample_data.dart';
import 'theme.dart';

void main() {
  runApp(const FamoApp());
}

class FamoApp extends StatelessWidget {
  const FamoApp({super.key, this.today});

  /// 테스트에서 날짜를 고정할 때만 넣는다.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'famo',
      debugShowCheckedModeBanner: false,
      theme: famoTheme(),
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeScreen(
        myId: sampleMyId,
        members: sampleMembers,
        events: sampleEvents,
        today: today,
      ),
    );
  }
}
