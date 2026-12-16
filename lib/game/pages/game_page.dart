import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import 'hideout_page.dart';
import 'raid_page.dart';

/// 게임 첫 화면. 저장을 읽은 뒤 은신처와 판 화면을 오간다.
class GamePage extends StatefulWidget {
  const GamePage({super.key, this.controller});

  /// 테스트에서 가짜 저장소를 넣을 때 쓴다.
  final GameController? controller;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late final GameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? GameController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        switch (_controller.screen) {
          case GameScreen.loading:
            return const Scaffold(
              backgroundColor: HideoutPage.background,
              body: Center(child: CircularProgressIndicator()),
            );
          case GameScreen.hideout:
            return HideoutPage(controller: _controller);
          case GameScreen.raid:
            // 판 도중에는 뒤로 가기로 앱이 꺼지지 않게 막는다.
            return PopScope(
              canPop: false,
              child: RaidPage(
                key: ValueKey(_controller.progress.raidsPlayed),
                controller: _controller,
              ),
            );
        }
      },
    );
  }
}
