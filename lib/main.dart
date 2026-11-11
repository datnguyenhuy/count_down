import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'scores/match_store.dart';
import 'table_fee/table_fee_store.dart';
import 'timer_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  // Tải sẵn dữ liệu trận đấu ở nền.
  MatchStore.instance.load();
  TableFeeStore.instance.load();
  runApp(const BilliardTimerApp());
}

class BilliardTimerApp extends StatelessWidget {
  const BilliardTimerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Billiard Timer',
      debugShowCheckedModeBanner: false,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E8C57),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0A2E1D),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const TimerPage(),
    );
  }
}
