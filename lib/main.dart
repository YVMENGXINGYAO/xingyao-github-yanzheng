import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/home_screen.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 纯本地运行：只读取本机数据，不联网、不初始化任何云服务
  await StorageService.init();
  runApp(const GitHub2FAManagerApp());
}

class GitHub2FAManagerApp extends StatelessWidget {
  const GitHub2FAManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '星瑤GitHub验证',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        fontFamily: GoogleFonts.inter().fontFamily,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      home: const HomeScreen(),
    );
  }
}
