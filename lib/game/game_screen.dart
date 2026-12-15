import 'package:material_ui/material_ui.dart';

/// 시작 버튼을 누르면 넘어오는 화면. 실제 게임은 다음 단계에서 이 자리에 만든다.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  static const backButtonKey = Key('game-back-button');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1026),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.videogame_asset,
                    size: 64, color: Colors.white70),
                const SizedBox(height: 16),
                const Text(
                  '게임 화면은 다음 단계에서 만들어요',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  key: backButtonKey,
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  child: const Text('인트로로 돌아가기'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
