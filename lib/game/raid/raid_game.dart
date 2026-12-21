import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, KeyEventResult;

import '../models/game_data.dart';
import '../models/raid_result.dart';
import '../services/sound_service.dart';
import 'effects.dart';
import 'enemy.dart';
import 'extraction_zone.dart';
import 'loot_crate.dart';
import 'map_data.dart';
import 'map_layer.dart';
import 'player.dart';
import 'raid_hud.dart';
import 'tutorial.dart';

/// 한 판(레이드). 맵을 만들고 시간·줍기·탈출·쓰러짐을 판정한다.
class RaidGame extends FlameGame with KeyboardEvents {
  RaidGame({
    required this.weaponId,
    required this.maxHp,
    required this.bagSlots,
    required this.firstRaid,
    required this.onFinished,
    this.onBagChanged,
  });

  final String weaponId;
  final int maxHp;
  final int bagSlots;
  final bool firstRaid;
  final void Function(RaidResult result) onFinished;

  /// 물건을 주워 가방이 바뀌면 물건 개수를 알린다.
  final void Function(int count)? onBagChanged;

  late final Player player;
  final RaidHud hud = RaidHud();
  final List<Enemy> enemies = [];

  /// 첫 판 안내(첫 판이 아니면 꺼져 있다).
  final tutorial = RaidTutorial();
  final List<LootCrate> crates = [];
  final List<ExtractionZone> zones = [];
  final Random _rng = Random();

  double timeLeft = GameData.raidSeconds;

  /// 이미 알린 시간 경고 개수(GameData.timeWarnings 앞에서부터).
  int warningsGiven = 0;
  double extractProgress = 0;
  final double extractTotal = GameData.extractSeconds;
  bool ended = false;

  /// 일시정지 상태. 화면(RaidPage)이 이 값을 보고 멈춤 창을 띄운다.
  final ValueNotifier<bool> pauseNotifier = ValueNotifier(false);
  bool get isRaidPaused => pauseNotifier.value;
  LootCrate? _nearCrate;
  final Vector2 _camPos = Vector2.zero();

  // 키보드(PC 테스트용). 눌려 있으면 화면 스틱보다 우선한다.
  final Set<LogicalKeyboardKey> _keys = {};

  @override
  Color backgroundColor() => const Color(0xFF1A1A1A);

  @override
  Future<void> onLoad() async {
    // 효과음은 기다리지 않고 불러 둔다(다 불러지기 전에는 소리 없이 진행).
    GameSounds.preload();
    world.add(MapLayer());
    for (final p in MapData.extracts) {
      final z = ExtractionZone(p.clone());
      zones.add(z);
      world.add(z);
    }
    for (final (pos, rich) in MapData.crates) {
      _spawnCrate(pos.clone(), LootCrate.rollContents(rich, _rng), rich, false);
    }
    player = Player(
      pos: MapData.playerStart.clone(),
      weaponId: weaponId,
      maxHp: maxHp,
      bagSlots: bagSlots,
    );
    world.add(player);
    for (final (kind, pos) in MapData.rollEnemySpawns(_rng)) {
      final e = Enemy(kind: kind, pos: pos);
      enemies.add(e);
      world.add(e);
    }
    await camera.viewport.add(hud);
    if (firstRaid) {
      tutorial.start();
    } else {
      hud.showMessage('물건을 모아 오른쪽 끝 초록 원으로 탈출하세요!', 4);
    }
    _camPos.setFrom(player.position);
    _applyCamera();
  }

  void _spawnCrate(Vector2 pos, List<String> items, bool rich, bool isDrop) {
    final c = LootCrate(pos: pos, items: items, rich: rich, isDrop: isDrop);
    crates.add(c);
    world.add(c);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // 화면 세로에 늘 720 만큼의 맵이 보이게 한다(휴대폰마다 같은 크기로 보임).
    camera.viewfinder.zoom = size.y / RaidHud.virtualHeight;
  }

  @override
  void update(double dt) {
    // 앱이 잠깐 멈췄다 돌아오면 dt 가 커질 수 있어 한 번에 너무 많이 움직이지 않게 막는다.
    // 멈춰 있으면 아무것도 움직이지 않는다(화면은 그대로 그린다).
    if (isRaidPaused) return;
    final step = min(dt, 0.05);
    if (!ended) _applyInput();
    super.update(step);
    if (ended) return;
    _raidUpdate(step);
    _followCamera(step);
  }

  /// 판을 멈추거나 다시 돌린다. 멈출 때 누르고 있던 손가락·키는 모두 뗀 것으로 친다.
  void setPaused(bool value) {
    if (value && ended) return;
    if (pauseNotifier.value == value) return;
    pauseNotifier.value = value;
    if (value) {
      _keys.clear();
      if (hud.isLoaded) hud.releaseAll();
    }
  }

  void togglePause() => setPaused(!isRaidPaused);

  /// 멈춤 창에서 "탐험 포기": 쓰러진 것처럼 가방 물건을 잃고 은신처로 돌아간다.
  void giveUp() {
    if (ended) return;
    pauseNotifier.value = false;
    _finish(false, '탐험 포기');
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    // 전화·알림창·홈 버튼으로 앱이 가려지면 판을 멈춘다. 돌아와도 직접 "계속하기"를
    // 눌러야 다시 돈다(돌아오자마자 적에게 맞지 않게).
    if (state != AppLifecycleState.resumed) setPaused(true);
  }

  void _raidUpdate(double dt) {
    tutorial.update(
      dt,
      moved: player.position.distanceTo(MapData.playerStart),
      aiming: player.aimInput.length > GameData.aimDeadzone,
      bagCount: player.bag.length,
    );
    timeLeft -= dt;
    _checkTimeWarning();
    if (timeLeft <= 0) {
      timeLeft = 0;
      _finish(false, '시간 초과');
      return;
    }

    crates.removeWhere((c) => c.isRemoved);
    LootCrate? best;
    var bestDist = MapData.interactRange;
    for (final c in crates) {
      if (!c.hasItems) continue;
      final d = c.position.distanceTo(player.position);
      if (d < bestDist) {
        bestDist = d;
        best = c;
      }
    }
    if (!identical(best, _nearCrate)) {
      _nearCrate?.highlighted = false;
      _nearCrate = best;
      _nearCrate?.highlighted = true;
      // 가득 찬 채로 상자에 다가가면 누르기 전에 미리 알려 준다.
      if (best != null &&
          !best.hasRoomFor(player) &&
          !best.canSwapBetter(player)) {
        hud.showMessage('가방이 가득 찼어요', 1.5);
      }
    }
    hud.setInteractVisible(_nearCrate != null);
    final near = _nearCrate;
    hud.setInteractMode(
      near == null || near.hasRoomFor(player)
          ? InteractMode.pick
          : near.canSwapBetter(player)
              ? InteractMode.swap
              : InteractMode.full,
    );

    var inZone = false;
    ExtractionZone? nearestZone;
    var nearestDist = double.infinity;
    for (final z in zones) {
      final d = z.position.distanceTo(player.position);
      if (d <= z.radius) inZone = true;
      if (d < nearestDist) {
        nearestDist = d;
        nearestZone = z;
      }
    }
    if (nearestZone != null) {
      // 월드 좌표 -> HUD 가상 좌표(줌과 HUD 배율이 같아서 빼기만 하면 된다).
      final screen = nearestZone.position - _camPos + hud.virtualSize / 2;
      hud.arrow.setTarget(screen, hud.virtualSize, nearestDist);
    }
    if (inZone && player.alive) {
      extractProgress += dt;
      if (extractProgress >= extractTotal) {
        _finish(true, '탈출 성공');
        return;
      }
    } else {
      extractProgress = 0;
    }
  }

  void _followCamera(double dt) {
    final t = min(1.0, 8 * dt);
    _camPos.add((player.position - _camPos) * t);
    _applyCamera();
  }

  void _applyCamera() {
    final half = hud.isLoaded
        ? hud.virtualSize / 2
        : Vector2(size.x, size.y) / (2 * camera.viewfinder.zoom);
    final mx = MapData.size.x;
    final my = MapData.size.y;
    _camPos.x =
        half.x * 2 >= mx ? mx / 2 : _camPos.x.clamp(half.x, mx - half.x);
    _camPos.y =
        half.y * 2 >= my ? my / 2 : _camPos.y.clamp(half.y, my - half.y);
    camera.viewfinder.position = _camPos;
  }

  void _applyInput() {
    final kbMove = Vector2.zero();
    if (_keys.contains(LogicalKeyboardKey.keyA)) kbMove.x -= 1;
    if (_keys.contains(LogicalKeyboardKey.keyD)) kbMove.x += 1;
    if (_keys.contains(LogicalKeyboardKey.keyW)) kbMove.y -= 1;
    if (_keys.contains(LogicalKeyboardKey.keyS)) kbMove.y += 1;
    final kbAim = Vector2.zero();
    if (_keys.contains(LogicalKeyboardKey.arrowLeft)) kbAim.x -= 1;
    if (_keys.contains(LogicalKeyboardKey.arrowRight)) kbAim.x += 1;
    if (_keys.contains(LogicalKeyboardKey.arrowUp)) kbAim.y -= 1;
    if (_keys.contains(LogicalKeyboardKey.arrowDown)) kbAim.y += 1;
    player.moveInput.setFrom(
      kbMove.isZero() ? hud.moveStick.value : kbMove.normalized(),
    );
    player.aimInput.setFrom(
      kbAim.isZero() ? hud.aimStick.value : kbAim.normalized(),
    );
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    _keys
      ..clear()
      ..addAll(keysPressed);
    if (event is KeyDownEvent && !ended) {
      final k = event.logicalKey;
      if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyP) {
        togglePause();
        return KeyEventResult.handled;
      }
      if (isRaidPaused) {
        _keys.clear();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.space) {
        player.dodge();
      } else if (k == LogicalKeyboardKey.keyR) {
        player.startReload();
      } else if (k == LogicalKeyboardKey.keyE) {
        interact();
      } else if (k == LogicalKeyboardKey.keyQ) {
        useHeal();
      }
    }
    return KeyEventResult.handled;
  }

  void interact() {
    final crate = _nearCrate;
    if (ended || crate == null) return;
    final before = List.of(crate.items);
    final taken = crate.takeItems(player);
    final swapped = player.isBagFull ? crate.swapBetter(player) : 0;
    if (taken > 0 || swapped > 0) {
      _showPicked(crate.position, before, crate.items);
      GameSounds.play(GameSounds.pickup, volume: 0.6);
      onBagChanged?.call(player.bag.length);
      hud.showMessage(
        swapped > 0
            ? (taken > 0
                ? '$taken개를 줍고 $swapped개를 더 값진 것으로 바꿨어요'
                : '$swapped개를 더 값진 것으로 바꿔 담았어요')
            : '$taken개를 주웠어요',
        1.5,
      );
    } else if (player.isBagFull) {
      hud.showMessage('가방이 가득 찼어요', 1.5);
    } else {
      hud.showMessage('주스는 ${GameData.healMaxCarry}개까지만 들 수 있어요', 1.5);
    }
    if (!crate.hasItems) {
      crate.highlighted = false;
      _nearCrate = null;
    }
  }

  void useHeal() {
    if (ended) return;
    if (player.heals <= 0) {
      hud.showMessage('주스가 없어요', 1.2);
    } else if (player.hp >= player.maxHp) {
      hud.showMessage('체력이 가득 차 있어요', 1.2);
    } else {
      player.useHeal();
    }
  }

  /// 상자에서 빠진 물건 이름을 하나씩 조금씩 늦게 띄운다.
  void _showPicked(Vector2 at, List<String> before, List<String> after) {
    final left = List.of(after);
    var i = 0;
    for (final id in before) {
      if (left.remove(id)) continue;
      world.add(FloatText(
        pos: at + Vector2(0, -24),
        text: GameData.itemName(id),
        color: FloatText.colorFor(id),
        delay: i * 0.18,
      ));
      i++;
    }
  }

  void onEnemyKilled(Enemy enemy) {
    player.kills += 1;
    enemies.remove(enemy);
    world.add(Poof(
      pos: enemy.position.clone(),
      color: enemy.bodyColor,
      radius: enemy.radius,
    ));
    if (_rng.nextDouble() < GameData.enemyDropChance) {
      final drop = [GameData.rollItem(false, _rng)];
      if (_rng.nextDouble() < GameData.healDropChance) {
        drop.add(GameData.healId);
      }
      _spawnCrate(enemy.position.clone(), drop, false, true);
    }
  }

  void _checkTimeWarning() {
    const marks = GameData.timeWarnings;
    while (warningsGiven < marks.length && timeLeft <= marks[warningsGiven]) {
      final mark = marks[warningsGiven];
      warningsGiven++;
      if (timeLeft <= 0) return;
      GameSounds.play(GameSounds.warning, volume: mark <= 10 ? 0.7 : 0.5);
      hud.showMessage(
        mark >= 60 ? '1분 남았어요' : '$mark초! 탈출구로!',
        mark >= 60 ? 2 : 2.5,
      );
    }
  }

  void onPlayerDied() => _finish(false, '쓰러짐');

  void _finish(bool survived, String reason) {
    if (ended) return;
    ended = true;
    final result = RaidResult(
      survived: survived,
      reason: reason,
      items: survived ? List.of(player.bag) : const [],
      kills: player.kills,
      seconds: GameData.raidSeconds - timeLeft,
      lost: survived ? 0 : player.bag.length,
    );
    GameSounds.play(survived ? GameSounds.extract : GameSounds.fail);
    pauseEngine();
    onFinished(result);
  }

  // ---------- 손가락 입력 ----------
  void pointerDown(int pointer, Offset local) {
    if (isRaidPaused || ended) return;
    if (hud.isLoaded) hud.pointerDown(pointer, local);
  }

  void pointerMove(int pointer, Offset local) {
    if (isRaidPaused) return;
    if (hud.isLoaded) hud.pointerMove(pointer, local);
  }

  void pointerUp(int pointer) {
    if (hud.isLoaded) hud.pointerUp(pointer);
  }
}
