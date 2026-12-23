import 'package:material_ui/material_ui.dart';

import 'data/database.dart';
import 'data/event_store.dart';
import 'data/phone_calendar.dart';
import 'home/home_screen.dart';
import 'sample_data.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO: 실제 가족으로 로그인하게 되면 예시 일정(id가 sample-로 시작)을 지운다.
  runApp(
    FamoApp(
      store: AppDatabase(initialEvents: sampleEvents),
      phone: DevicePhoneCalendar(),
    ),
  );
}

class FamoApp extends StatelessWidget {
  const FamoApp({
    super.key,
    required this.store,
    required this.phone,
    this.today,
  });

  final EventStore store;
  final PhoneCalendar phone;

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
        store: store,
        phone: phone,
        today: today,
      ),
    );
  }
}
