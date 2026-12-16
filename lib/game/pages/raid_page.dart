import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../raid/raid_game.dart';

/// 한 판을 보여 주는 화면. 손가락 입력은 Listener 로 받아 게임 HUD 에 넘긴다
/// (여러 손가락을 동시에 쓰는 스틱·버튼을 위해 제스처 대신 생 포인터를 쓴다).
class RaidPage extends StatefulWidget {
  const RaidPage({super.key, required this.controller});

  final GameController controller;

  @override
  State<RaidPage> createState() => _RaidPageState();
}

class _RaidPageState extends State<RaidPage> {
  late final RaidGame _game;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.progress;
    _game = RaidGame(
      weaponId: p.equippedWeapon,
      maxHp: p.maxHp,
      bagSlots: p.bagSlots,
      firstRaid: p.raidsPlayed == 0,
      // 게임 루프 도중에 화면을 바꾸지 않도록 한 박자 뒤에 넘긴다.
      onFinished: (result) =>
          Future.microtask(() => widget.controller.finishRaid(result)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _game.pointerDown(e.pointer, e.localPosition),
      onPointerMove: (e) => _game.pointerMove(e.pointer, e.localPosition),
      onPointerUp: (e) => _game.pointerUp(e.pointer),
      onPointerCancel: (e) => _game.pointerUp(e.pointer),
      child: GameWidget(game: _game),
    );
  }
}
