import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/game_data.dart';
import '../services/sound_service.dart';
import 'bullet.dart';
import 'collision.dart';
import 'draw_utils.dart';
import 'pathfinding.dart';
import 'raid_game.dart';

/// 적 동물 하나. 근접형(다가가서 문다)과 원거리형(거리를 두고 옆으로 돌며 쏜다).
/// 벽 너머는 보지 못한다(시야 선 검사). 쫓을 때 건물이 가로막으면 격자 A* 로
/// 돌아서 간다([NavGrid]). 놓치면 마지막으로 본 곳까지 가 보고, 그다음 제자리로 돌아간다.
class Enemy extends PositionComponent with HasGameReference<RaidGame> {
  Enemy({required String kind, required Vector2 pos})
      : kind = GameData.enemies.containsKey(kind) ? kind : 'rat',
        home = pos.clone(),
        _wanderTo = pos.clone(),
        super(position: pos, priority: pos.y.toInt()) {
    data = GameData.enemies[this.kind]!;
    hp = data.hp;
    _strafeSign = _rng.nextBool() ? 1 : -1;
    _wanderWait = _rng.nextDouble() * 2;
  }

  final String kind;
  late final EnemyDef data;
  late int hp;
  final Vector2 home;
  final Vector2 _wanderTo;
  final Vector2 facing = Vector2(-1, 0);
  final Vector2 _velocity = Vector2.zero();

  /// 맞고 뒤로 밀리는 속도. 매 프레임 빠르게 줄어든다.
  final Vector2 knockback = Vector2.zero();
  final Random _rng = Random();
  double _wanderWait = 0;
  double _wanderTime = 0;
  double _attackCd = 0;
  double _hitFlash = 0;
  double _alertTime = 0;
  double _spotFlash = 0;

  /// 머리 위 표시: 방금 발견하면 "!", 놓쳐서 찾으러 가는 중이면 "?".
  String? get mark => _spotFlash > 0
      ? '!'
      : (_alertTime <= 0 && _lastSeen != null ? '?' : null);
  late double _strafeSign;
  bool dead = false;

  /// 플레이어를 마지막으로 본(또는 맞은) 곳. 놓쳤을 때 여기까지 가 본다.
  Vector2? _lastSeen;
  List<Vector2> _path = const [];
  Vector2? _pathGoal;
  double _repathIn = 0;
  bool _noPath = false;

  /// 테스트용: 지금 따라가는 길(남은 점 목록).
  List<Vector2> get currentPath => _path;

  double get radius => data.radius;

  @override
  void update(double dt) {
    if (dead) return;
    _attackCd = max(_attackCd - dt, 0);
    _hitFlash = max(_hitFlash - dt, 0);
    final wasHunting = _alertTime > 0 || _lastSeen != null;
    _alertTime = max(_alertTime - dt, 0);
    _spotFlash = max(_spotFlash - dt, 0);
    _repathIn -= dt;

    final target = game.player;
    var canSee = false;
    var dist = double.infinity;
    final toTarget = Vector2.zero();
    if (target.alive) {
      toTarget.setFrom(target.position - position);
      dist = toTarget.length;
      if (dist <= data.sight &&
          Collision.lineOfSight(position, target.position)) {
        canSee = true;
        if (!wasHunting) _spotFlash = 0.8;
        _alertTime = 3;
        _lastSeen = target.position.clone();
      }
    } else {
      _alertTime = 0;
      _lastSeen = null;
    }

    if (_alertTime > 0 && dist < double.infinity) {
      if (data.attack == EnemyAttack.ranged) {
        _actRanged(toTarget, dist, canSee);
      } else {
        _actMelee(toTarget, dist, canSee);
      }
    } else if (_lastSeen != null) {
      _search();
    } else {
      _wander(dt);
    }
    if (_velocity.length > 1) facing.setFrom(_velocity.normalized());

    position.addScaled(_velocity, dt);
    if (!knockback.isZero()) {
      position.addScaled(knockback, dt);
      knockback.scale(max(0, 1 - dt * 12));
      if (knockback.length2 < 4) knockback.setZero();
    }
    if (target.alive) {
      Collision.pushApart(position, radius, target.position, target.radius);
    }
    for (final other in game.enemies) {
      if (identical(other, this) || other.dead) continue;
      Collision.pushApart(position, radius, other.position, other.radius);
    }
    Collision.pushOutOfWalls(position, radius);
    final p = position.y.toInt();
    if (priority != p) priority = p;
  }

  /// [goal] 쪽으로 [speed] 로 간다. 곧게 못 가면 길을 찾아 돌아간다.
  void _moveToward(Vector2 goal, double speed) {
    final r = radius + 4;
    if (NavGrid.clearPath(position, goal, r)) {
      _path = const [];
      _pathGoal = null;
      final to = goal - position;
      if (to.length2 < 1) {
        _velocity.setZero();
      } else {
        _velocity.setFrom(to.normalized() * speed);
      }
      return;
    }
    // 목표가 많이 움직였거나 때가 되면 길을 다시 찾는다(적마다 때를 흩어 둔다).
    final moved = _pathGoal == null || _pathGoal!.distanceTo(goal) > 80;
    if (moved || _repathIn <= 0 || (_path.isEmpty && !_noPath)) {
      final found = NavGrid.findPath(position, goal, r: r);
      _noPath = found == null;
      _path = found ?? const [];
      _pathGoal = goal.clone();
      _repathIn = 0.5 + _rng.nextDouble() * 0.3;
    }
    while (_path.isNotEmpty && position.distanceTo(_path.first) < 12) {
      _path = _path.sublist(1);
    }
    if (_path.isEmpty) {
      _velocity.setZero();
      return;
    }
    _velocity.setFrom((_path.first - position).normalized() * speed);
  }

  /// 놓친 플레이어를 마지막으로 본 곳까지 가 본다. 도착하면 그만둔다.
  void _search() {
    final goal = _lastSeen!;
    if (position.distanceTo(goal) < 24) {
      _lastSeen = null;
      _path = const [];
      _velocity.setZero();
      _wanderWait = 1 + _rng.nextDouble();
      return;
    }
    _moveToward(goal, data.speed * 0.8);
  }

  void _actMelee(Vector2 toTarget, double dist, bool canSee) {
    if (dist > 0 && canSee) facing.setFrom(toTarget.normalized());
    if (dist > data.reach || !canSee) {
      _moveToward(game.player.position, data.speed);
      return;
    }
    _velocity.setZero();
    if (_attackCd <= 0) {
      _attackCd = data.attackInterval;
      game.player.takeDamage(data.damage);
    }
  }

  void _actRanged(Vector2 toTarget, double dist, bool canSee) {
    final dir = dist > 0 ? toTarget.normalized() : Vector2(1, 0);
    final keep = data.keepDistance;
    if (!canSee) {
      _moveToward(game.player.position, data.speed);
    } else if (dist > keep + 60) {
      _velocity.setFrom(dir * data.speed);
    } else if (dist < keep - 60) {
      _velocity.setFrom(dir * -data.speed);
    } else {
      // 옆으로 돈다(Godot 의 orthogonal 과 같은 방향).
      _velocity.setValues(dir.y, -dir.x);
      _velocity.scale(data.speed * 0.5 * _strafeSign);
    }
    if (canSee && _attackCd <= 0) {
      _attackCd = data.attackInterval;
      GameSounds.play(GameSounds.enemyShoot, volume: 0.35);
      game.world.add(
        Bullet(
          pos: position + dir * (radius + 8),
          dir: dir,
          speed: data.bulletSpeed,
          damage: data.damage,
          maxRange: data.sight + 100,
          fromPlayer: false,
        ),
      );
    }
  }

  void _wander(double dt) {
    if (_wanderWait > 0) {
      _wanderWait -= dt;
      _velocity.setZero();
      return;
    }
    _wanderTime += dt;
    // 쫓다가 집에서 멀어졌으면 시간 제한 없이 집으로 돌아간다.
    final farFromHome = position.distanceTo(home) > 250;
    if (farFromHome && _wanderTo.distanceTo(home) > 1) {
      _wanderTo.setFrom(home);
      _path = const [];
    }
    final to = _wanderTo - position;
    if (to.length < 10 || (_wanderTime > 4 && !farFromHome)) {
      _wanderWait = 1 + _rng.nextDouble() * 2;
      _wanderTime = 0;
      final a = _rng.nextDouble() * 2 * pi;
      final d = 30 + _rng.nextDouble() * 120;
      _wanderTo.setValues(home.x + cos(a) * d, home.y + sin(a) * d);
      _velocity.setZero();
    } else {
      _moveToward(_wanderTo, data.speed * 0.4);
    }
  }

  /// from: 맞힌 총알이 날아온 방향. 주면 그쪽으로 조금 밀린다.
  void takeDamage(int amount, {Vector2? from}) {
    if (dead) return;
    hp -= amount;
    _hitFlash = 0.1;
    if (_alertTime <= 0 && _lastSeen == null) _spotFlash = 0.8;
    if (from != null && !from.isZero()) {
      knockback.setFrom(from.normalized() * GameData.enemyKnockback);
    }
    if (amount > 0) GameSounds.play(GameSounds.hit, volume: 0.45);
    _alertTime = 4;
    if (game.player.alive) _lastSeen = game.player.position.clone();
    if (hp <= 0) {
      dead = true;
      GameSounds.play(GameSounds.enemyDown, volume: 0.6);
      game.onEnemyKilled(this);
      removeFromParent();
    }
  }

  Color get bodyColor => switch (kind) {
        'magpie' => const Color(0xFF262633),
        'hound' => const Color(0xFFBF9966),
        _ => const Color(0xFF8C6B52),
      };

  @override
  void render(Canvas canvas) {
    final r = radius;
    var body = bodyColor;
    if (_hitFlash > 0) body = const Color(0xFFFFFFFF);
    drawShadow(canvas, r);
    final f = Offset(facing.x, facing.y);
    final side = Offset(facing.y, -facing.x);
    switch (kind) {
      case 'magpie':
        canvas.drawCircle(Offset.zero, r, fill(body));
        canvas.drawCircle(Offset(0, 4), r * 0.6, fill(const Color(0xFFF2F2F2)));
        final path = Path()
          ..moveTo(f.dx * r + side.dx * 4, f.dy * r + side.dy * 4)
          ..lineTo(f.dx * (r + 8), f.dy * (r + 8))
          ..lineTo(f.dx * r - side.dx * 4, f.dy * r - side.dy * 4)
          ..close();
        canvas.drawPath(path, fill(const Color(0xFFF2BF33)));
      case 'hound':
        final ear = fill(darken(body, 0.3));
        canvas.drawCircle(Offset(-r * 0.6, -r * 0.8), r * 0.35, ear);
        canvas.drawCircle(Offset(r * 0.6, -r * 0.8), r * 0.35, ear);
        canvas.drawCircle(Offset.zero, r, fill(body));
        canvas.drawCircle(f * (r * 0.6), r * 0.35, fill(lighten(body, 0.2)));
      default:
        final ear = fill(lighten(body, 0.15));
        canvas.drawCircle(Offset(-r * 0.7, -r * 0.7), r * 0.45, ear);
        canvas.drawCircle(Offset(r * 0.7, -r * 0.7), r * 0.45, ear);
        canvas.drawCircle(Offset.zero, r, fill(body));
    }
    final eyeColor = fill(
      _alertTime > 0 ? const Color(0xFFFF3333) : const Color(0xFFFFFFFF),
    );
    final eye = f * (r * 0.35);
    canvas.drawCircle(eye + side * (r * 0.3), 2.5, eyeColor);
    canvas.drawCircle(eye - side * (r * 0.3), 2.5, eyeColor);
    if (hp < data.hp) {
      final w = r * 2;
      canvas.drawRect(
        Rect.fromLTWH(-w / 2, -r - 12, w, 4),
        fill(const Color(0x99000000)),
      );
      canvas.drawRect(
        Rect.fromLTWH(-w / 2, -r - 12, w * hp / data.hp, 4),
        fill(const Color(0xFFE64D4D)),
      );
    }
    final m = mark;
    if (m != null) {
      // "!"는 처음에 크게 튀어나왔다가 줄어든다.
      final double size =
          m == '!' ? 22 + 10 * max(0.0, _spotFlash - 0.5) : 20.0;
      drawText(
        canvas,
        m,
        Vector2(0, -r - 24),
        size,
        m == '!' ? const Color(0xFFFFD24D) : const Color(0xFFE6E6F0),
      );
    }
  }
}
