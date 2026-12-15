import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'config/game_config.dart';
import 'intro/intro_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 인트로와 게임은 세로 화면 기준(갤럭시 S21 세로)으로 만든다.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // 상태바 글자를 밝게 해 어두운 배경에서도 보이게 한다.
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: GameConfig.title,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.dark,
        ),
      ),
      home: const IntroScreen(),
    );
  }
}
