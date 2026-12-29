import 'package:material_ui/material_ui.dart';

/// 인트로의 시작 버튼이 여는 화면.
/// 2D 판 게임은 2026-12-29 사용자 요청으로 없앴다. 게임은 이제 3D 판(Godot, `game3d/`)이다.
/// 인트로(lib/intro)는 건드리지 않으려고 이 화면 이름만 남겨 둔다.
class GamePage extends StatelessWidget {
  const GamePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              '털뭉치 탐험대는 3D 판으로 옮겼어요.\n게임은 3D 판 앱에서 해 주세요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, height: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}
