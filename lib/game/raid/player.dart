import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/game_data.dart';
import '../services/sound_service.dart';
import 'bullet.dart';
import 'collision.dart';
import 'draw_utils.dart';
import 'raid_game.dart';

/// 플레이어 너구리. 이동, 조준 사격(조준하면 자동 발사), 구르기, 재장전, 가방.
class Player extends PositionComponent with HasGameReference<RaidGame> {
  Player({
    required Vector2 pos,
    required String weaponId,
    required this.maxHp,
    required this.bagSlots,
  })  : weaponId = GameData.weapons.containsKey(weaponId)
            ? weaponId
            : GameData.defaultWeapon,
        super(position: pos, priority: pos.y.toInt()) {
    weapon = GameData.weapons[this.weaponId]!;
    hp = maxHp;
    mag = weapon.mag;
  }

  static const speed = 240.0;
  static const dodgeSpeed = 650.0;
  static const dodgeTime = 0.18;
  static const dodgeCooldown = 0.8;

  final double radius = 16;
  final String weaponId;
  late final WeaponDef weapon;
  final int maxHp;
  final int bagSlots;

  late int hp;
  late int mag;
  int heals = GameData.healStart;
  int kills = 0;
  bool alive = true;
  final List<String> bag = [];

  /// 화면 스틱(또는 키보드)이 넣어 준다.
  final Vector2 moveInput = Vector2.zero();
  final Vector2 aimInput = Vector2.zero();

  final Vector2 facing = Vector2(1, 0);
  final Vector2 _lastMove = Vector2.zero();
  final Vector2 _dodgeDir = Vector2(1, 0);
  double _reloadLeft = 0;
  double _fireCooldown = 0;
  double _dodgeLeft = 0;
  double _dodgeCd = 0;
  double _hurtFlash = 0;
  double _healFlash = 0;
  final Random _rng = Random();

  /// 걷기 애니메이션. 걸을 때 통통 뛰고, 꼬리는 늘 살랑이다가 걸으면 빨리 흔든다.
  static const walkHopHeight = 3.0;
  static const walkStepsPerSecond = 2.0;
  double _walkPhase = 0;
  double _walkAmount = 0;
  double _tailTime = 0;

  /// 0(서 있음)~1(걷는 중). 멈추면 0.1초쯤에 걸쳐 0으로 돌아간다.
  double get walkAmount => _walkAmount;

  /// 몸이 위로 뜬 정도(픽셀, 위가 음수).
  double get walkHop => -sin(_walkPhase).abs() * walkHopHeight * _walkAmount;

  bool get isReloading => _reloadLeft > 0;
  bool get isBagFull => bag.length >= bagSlots;
  bool get isDodging => _dodgeLeft > 0;

  @override
  void update(double dt) {
    if (!alive) return;
    _fireCooldown = max(_fireCooldown - dt, 0);
    _dodgeCd = max(_dodgeCd - dt, 0);
    _hurtFlash = max(_hurtFlash - dt, 0);
    _healFlash = max(_healFlash - dt, 0);
    if (_reloadLeft > 0) {
      _reloadLeft -= dt;
      if (_reloadLeft <= 0) {
        _reloadLeft = 0;
        mag = weapon.mag;
        GameSounds.play(GameSounds.reload, volume: 0.6);
      }
    }

    final dir = moveInput.clone();
    if (dir.length > 1) dir.normalize();
    _lastMove.setFrom(dir);

    if (_dodgeLeft > 0) {
      _dodgeLeft -= dt;
      position.addScaled(_dodgeDir, dodgeSpeed * dt);
    } else {
      position.addScaled(dir, speed * dt);
    }
    for (final e in game.enemies) {
      if (!e.dead) Collision.pushApart(position, radius, e.position, e.radius);
    }
    Collision.pushOutOfWalls(position, radius);
    _animateWalk(dt, _dodgeLeft > 0 ? 0 : dir.length);
    final p = position.y.toInt();
    if (priority != p) priority = p;

    if (aimInput.length > GameData.aimDeadzone) {
      facing.setFrom(aimInput.normalized());
      _tryFire();
    } else if (dir.length > 0.1) {
      facing.setFrom(dir.normalized());
    }
  }

  void _animateWalk(double dt, double moveAmount) {
    final target = moveAmount > 0.1 ? 1.0 : 0.0;
    _walkAmount += (target - _walkAmount) * min(dt * 12, 1);
    if (_walkAmount < 0.01) _walkAmount = 0;
    _walkPhase =
        (_walkPhase + dt * pi * walkStepsPerSecond * 2 * moveAmount) % (2 * pi);
    _tailTime += dt * (3 + 9 * _walkAmount);
  }

  void _tryFire() {
    if (_fireCooldown > 0 || isReloading || isDodging) return;
    if (mag <= 0) {
      startReload();
      return;
    }
    mag -= 1;
    _fireCooldown = weapon.fireInterval;
    GameSounds.play(GameSounds.shoot, volume: 0.5);
    final spread = weapon.spreadDeg * pi / 180;
    final baseAngle = atan2(facing.y, facing.x);
    for (var i = 0; i < weapon.pellets; i++) {
      final angle = baseAngle + (_rng.nextDouble() * 2 - 1) * spread;
      game.world.add(
        Bullet(
          pos: position + facing * (radius + 6),
          dir: Vector2(cos(angle), sin(angle)),
          speed: weapon.bulletSpeed,
          damage: weapon.damage,
          maxRange: weapon.range,
          fromPlayer: true,
        ),
      );
    }
    if (mag == 0) startReload();
  }

  void startReload() {
    if (!alive || isReloading || mag >= weapon.mag) return;
    _reloadLeft = weapon.reload;
  }

  void dodge() {
    if (!alive || _dodgeCd > 0) return;
    _dodgeDir.setFrom(_lastMove.length > 0.1 ? _lastMove.normalized() : facing);
    _dodgeLeft = dodgeTime;
    _dodgeCd = dodgeCooldown;
    GameSounds.play(GameSounds.dodge, volume: 0.5);
  }

  void takeDamage(int amount) {
    if (!alive || isDodging) return; // 구르는 동안은 무적
    hp = max(hp - amount, 0);
    _hurtFlash = 0.15;
    GameSounds.play(GameSounds.hurt, volume: 0.8);
    if (hp == 0) {
      alive = false;
      game.onPlayerDied();
    }
  }

  /// 열매 주스를 마셔 체력을 회복한다. 마셨으면 true.
  bool useHeal() {
    if (!alive || heals <= 0 || hp >= maxHp) return false;
    heals -= 1;
    hp = min(hp + GameData.healAmount, maxHp);
    _healFlash = 0.3;
    GameSounds.play(GameSounds.heal, volume: 0.7);
    return true;
  }

  /// 이 물건을 지금 더 담을 수 있는지(가방 칸, 주스 개수).
  bool canCarry(String id) =>
      id == GameData.healId ? heals < GameData.healMaxCarry : !isBagFull;

  /// 주스는 따로 세고(최대 3개), 나머지는 가방 칸에 넣는다.
  bool addToBag(String id) {
    if (id == GameData.healId) {
      if (heals >= GameData.healMaxCarry) return false;
      heals += 1;
      return true;
    }
    if (isBagFull) return false;
    bag.add(id);
    return true;
  }

  @override
  void render(Canvas canvas) {
    var body = const Color(0xFF9E9EA8);
    if (!alive) {
      body = const Color(0xFF66666B);
    } else if (_hurtFlash > 0) {
      body = const Color(0xFFFF8080);
    } else if (_healFlash > 0) {
      body = const Color(0xFF99FF99);
    } else if (isDodging) {
      body = const Color(0x99CCCCF2);
    }
    drawShadow(canvas, radius);
    canvas.save();
    if (alive) canvas.translate(0, walkHop);
    _drawTail(canvas, body);
    final ear = fill(darken(body, 0.25));
    canvas.drawCircle(const Offset(-10, -14), 6, ear);
    canvas.drawCircle(const Offset(10, -14), 6, ear);
    canvas.drawCircle(Offset.zero, radius, fill(body));
    canvas.drawRect(
      const Rect.fromLTWH(-13, -6, 26, 8),
      fill(const Color(0xFF33333D)),
    );
    final eye = fill(const Color(0xFFFFFFFF));
    canvas.drawCircle(const Offset(-6, -2), 2.5, eye);
    canvas.drawCircle(const Offset(6, -2), 2.5, eye);
    if (alive) {
      canvas.drawLine(
        Offset(facing.x * 10, facing.y * 10),
        Offset(facing.x * 30, facing.y * 30),
        stroke(const Color(0xFF734D26), 5)..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  /// 너구리 꼬리: 바라보는 반대쪽으로 줄무늬 원 3개.
  void _drawTail(Canvas canvas, Color body) {
    final wag = alive ? sin(_tailTime) * 0.4 : 0.0;
    final base = atan2(-facing.y, -facing.x) + wag;
    final dx = cos(base), dy = sin(base);
    final dark = fill(darken(body, 0.45));
    final light = fill(body);
    for (var i = 2; i >= 0; i--) {
      final d = radius * 0.8 + i * 7.0;
      canvas.drawCircle(
          Offset(dx * d, dy * d + 4), 6.5 - i * 0.8, i.isEven ? dark : light);
    }
  }
}
