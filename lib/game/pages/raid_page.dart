import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../raid/raid_game.dart';

/// 한 판을 보여 주는 화면. 손가락 입력은 Listener 로 받아 게임 HUD 에 넘긴다
/// (여러 손가락을 동시에 쓰는 스틱·버튼을 위해 제스처 대신 생 포인터를 쓴다).
/// 오른쪽 위 일시정지 버튼, 휴대폰 뒤로 가기, 앱이 가려질 때 판을 멈추고 멈춤 창을 띄운다.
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
      onBagChanged: widget.controller.updateRaidItems,
      // 게임 루프 도중에 화면을 바꾸지 않도록 한 박자 뒤에 넘긴다.
      onFinished: (result) =>
          Future.microtask(() => widget.controller.finishRaid(result)),
    );
  }

  @override
  void dispose() {
    _game.pauseNotifier.dispose();
    super.dispose();
  }

  Future<void> _confirmGiveUp() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('탐험을 포기할까요?'),
        content: const Text('은신처로 돌아가지만 가방 속 물건은 모두 잃어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('포기하기'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) _game.giveUp();
  }

  @override
  Widget build(BuildContext context) {
    // 판 도중 뒤로 가기는 앱을 끄지 않고 일시정지를 켜고 끈다.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _game.togglePause();
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _game.pointerDown(e.pointer, e.localPosition),
        onPointerMove: (e) => _game.pointerMove(e.pointer, e.localPosition),
        onPointerUp: (e) => _game.pointerUp(e.pointer),
        onPointerCancel: (e) => _game.pointerUp(e.pointer),
        child: Stack(
          children: [
            GameWidget(game: _game),
            ValueListenableBuilder<bool>(
              valueListenable: _game.pauseNotifier,
              builder: (context, paused, _) =>
                  paused ? _pauseMenu() : _pauseButton(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pauseButton() {
    return Positioned(
      top: 8,
      right: 8,
      child: SafeArea(
        child: Semantics(
          button: true,
          label: '일시정지',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _game.setPaused(true),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0x80FFFFFF), width: 2),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PauseBar(),
                  SizedBox(width: 6),
                  _PauseBar(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pauseMenu() {
    // Material 이 있어야 글씨 기본 모양(테마 글꼴, 밑줄 없음)이 잡힌다.
    return Positioned.fill(
      child: Material(
        color: const Color(0xB3000000),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '잠시 멈춤',
                style: TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                height: 52,
                child: FilledButton(
                  onPressed: () => _game.setPaused(false),
                  child: const Text('계속하기', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFFFFFF),
                  ),
                  onPressed: _confirmGiveUp,
                  child: const Text('탐험 포기'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PauseBar extends StatelessWidget {
  const _PauseBar();

  @override
  Widget build(BuildContext context) => Container(
        width: 5,
        height: 18,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(2),
        ),
      );
}
