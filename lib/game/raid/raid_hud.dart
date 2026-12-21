import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/game_data.dart';
import 'draw_utils.dart';
import 'hud_controls.dart';
import 'minimap.dart';
import 'raid_game.dart';

/// 판 화면 위 조작과 글씨. 세로 720 기준 가상 좌표로 그리고, 실제 화면에 맞게 늘린다.
enum InteractMode { pick, swap, full }

class RaidHud extends PositionComponent with HasGameReference<RaidGame> {
  RaidHud() : super(priority: 1000);

  static const virtualHeight = 720.0;

  final moveStick = TouchStick(deadzone: GameData.moveDeadzone);
  final aimStick = TouchStick();
  late final TouchButton dodgeButton;
  late final TouchButton reloadButton;
  late final TouchButton interactButton;
  late final TouchButton healButton;
  final arrow = ExtractArrow();
  final minimap = Minimap();

  /// 가상 화면 크기와, 가상 좌표 -> 실제 화면 배율
  final Vector2 virtualSize = Vector2(1280, 720);
  double uiScale = 1;

  String _message = '';
  double _messageLeft = 0;

  List<TouchButton> get _buttons =>
      [dodgeButton, reloadButton, interactButton, healButton];

  @override
  Future<void> onLoad() async {
    dodgeButton = TouchButton('구르기', () => game.player.dodge());
    reloadButton = TouchButton('재장전', () => game.player.startReload());
    interactButton = TouchButton('줍기', game.interact)..visible = false;
    healButton = TouchButton('주스', game.useHeal);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    uiScale = size.y / virtualHeight;
    virtualSize.setValues(size.x / uiScale, virtualHeight);
    _layout();
  }

  void _layout() {
    if (!isLoaded) return;
    final s = virtualSize;
    dodgeButton.center = Vector2(s.x - 100, s.y - 100);
    reloadButton.center = Vector2(s.x - 100, s.y - 220);
    interactButton.center = Vector2(s.x - 100, s.y - 340);
    healButton.center = Vector2(s.x - 220, s.y - 300);
    // 오른쪽 위 일시정지 버튼(화면 기준 오른쪽 8 + 48) 왼쪽에 둔다.
    minimap.rect = Rect.fromLTWH(
        s.x - 150 - Minimap.width, 14, Minimap.width, Minimap.height);
    const top = GameData.stickRegionTop;
    const width = GameData.stickRegionWidth;
    moveStick.region =
        Rect.fromLTWH(0, s.y * top, s.x * width, s.y * (1 - top));
    moveStick.restPos = Vector2(170, s.y - 170);
    aimStick.region = Rect.fromLTWH(
        s.x * (1 - width), s.y * top, s.x * width, s.y * (1 - top));
    aimStick.restPos = Vector2(s.x - 300, s.y - 170);
    aimStick.exclude = [for (final b in _buttons) b.rect];
  }

  @override
  void onMount() {
    super.onMount();
    _layout();
  }

  // ---------- 손가락 입력(RaidPage 의 Listener 가 넘겨준다) ----------

  Vector2 _toVirtual(Offset screen) =>
      Vector2(screen.dx / uiScale, screen.dy / uiScale);

  void pointerDown(int pointer, Offset screen) {
    final p = _toVirtual(screen);
    for (final b in _buttons) {
      if (b.tryPress(pointer, p)) return;
    }
    if (moveStick.tryGrab(pointer, p)) return;
    aimStick.tryGrab(pointer, p);
  }

  void pointerMove(int pointer, Offset screen) {
    final p = _toVirtual(screen);
    moveStick.move(pointer, p);
    aimStick.move(pointer, p);
  }

  void pointerUp(int pointer) {
    moveStick.release(pointer);
    aimStick.release(pointer);
    for (final b in _buttons) {
      b.release(pointer);
    }
  }

  /// 모든 손가락을 뗀 것으로 친다(일시정지할 때).
  void releaseAll() {
    for (final stick in [moveStick, aimStick]) {
      if (stick.finger != -1) stick.release(stick.finger);
    }
    for (final b in _buttons) {
      if (b.finger != -1) b.release(b.finger);
    }
  }

  // ---------- 상태 ----------

  void showMessage(String text, double seconds) {
    _message = text;
    _messageLeft = seconds;
  }

  /// 줍기 버튼 모양: 줍기, 바꾸기(가득 찼지만 더 값진 게 있음), 가득(흐리게).
  void setInteractMode(InteractMode mode) {
    interactButton.label = switch (mode) {
      InteractMode.pick => '줍기',
      InteractMode.swap => '바꾸기',
      InteractMode.full => '가득',
    };
    interactButton.opacity = mode == InteractMode.full ? 0.45 : 1;
  }

  void setInteractVisible(bool value) {
    if (interactButton.visible == value) return;
    interactButton.visible = value;
    if (!value) interactButton.finger = -1;
  }

  @override
  void update(double dt) {
    if (_messageLeft > 0) _messageLeft -= dt;
    final heals = game.player.heals;
    healButton.label = '주스 $heals';
    healButton.opacity = heals > 0 ? 1 : 0.45;
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    canvas.scale(uiScale);
    final s = virtualSize;
    final p = game.player;

    moveStick.render(canvas);
    aimStick.render(canvas);
    for (final b in _buttons) {
      b.render(canvas);
    }
    // 지도를 먼저 그려 탈출 화살표가 지도 위에 보이게 한다.
    minimap.render(
      canvas,
      player: game.player.position,
      facing: game.player.facing,
      crates: game.crates,
    );
    arrow.render(canvas);

    const white = Color(0xFFFFFFFF);
    drawText(canvas, '체력 ${p.hp} / ${p.maxHp}', Vector2(24, 16), 26, white,
        anchor: Anchor.topLeft);
    final ammo = p.isReloading
        ? '${p.weapon.name}  재장전 중…'
        : '${p.weapon.name}  탄 ${p.mag} / ${p.weapon.mag}';
    drawText(canvas, ammo, Vector2(24, 54), 22, white, anchor: Anchor.topLeft);
    drawText(
      canvas,
      p.isBagFull
          ? '가방 가득 ${p.bag.length} / ${p.bagSlots}'
          : '가방 ${p.bag.length} / ${p.bagSlots}',
      Vector2(24, 86),
      22,
      p.isBagFull ? const Color(0xFFFFC74D) : white,
      anchor: Anchor.topLeft,
    );

    final secs = game.timeLeft.ceil();
    // 1분부터 주황, 30초부터 빨강에 매초 한 번 커졌다 작아진다.
    final pulse =
        secs <= 30 ? 6 * (game.timeLeft - game.timeLeft.floor()) : 0.0;
    drawText(
      canvas,
      '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
      Vector2(s.x / 2, 14),
      30 + pulse,
      timerColor(secs),
      anchor: Anchor.topCenter,
    );

    if (_messageLeft > 0) {
      drawText(canvas, _message, Vector2(s.x / 2, s.y * 0.22 + 20), 28,
          Color.fromRGBO(255, 255, 255, min(_messageLeft, 1)));
    }
    if (game.extractProgress > 0) {
      final left = max(game.extractTotal - game.extractProgress, 0);
      drawText(canvas, '탈출 중… ${left.toStringAsFixed(1)}초',
          Vector2(s.x / 2, s.y * 0.32 + 20), 30, const Color(0xFF99FFB3));
    }
    final tip = game.tutorial.text;
    if (tip != null) {
      // 줄이 바뀌면 0.3초 동안 서서히 나타난다.
      final a = min(game.tutorial.stepTime / 0.3, 1.0);
      final box = Rect.fromCenter(
        center: Offset(s.x / 2, s.y * 0.42 + 32),
        width: tip.length * 24.0 + 60,
        height: 56,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(28)),
        Paint()..color = Color.fromRGBO(0, 0, 0, 0.45 * a),
      );
      drawText(canvas, tip, Vector2(s.x / 2, s.y * 0.42 + 32), 26,
          Color.fromRGBO(255, 255, 255, a));
    }
    canvas.restore();
  }

  /// 남은 시간 글자색.
  static Color timerColor(int secs) => secs <= 30
      ? const Color(0xFFFF6666)
      : secs <= 60
          ? const Color(0xFFFFB347)
          : const Color(0xFFFFFFFF);
}
