import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'intro/pages/intro_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 게임은 가로 화면 전용이고, 위아래 시스템 막대를 숨긴다.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '털뭉치 탐험대',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3FA96B),
          brightness: Brightness.dark,
        ),
      ),
      // 인트로를 먼저 보여 주고, 시작하면 게임(GamePage)으로 넘어간다.
      home: const IntroPage(),
    );
  }
}
