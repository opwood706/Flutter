import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/game_data.dart';
import 'bullet.dart';
import 'collision.dart';
import 'draw_utils.dart';
import 'raid_game.dart';

/// 적 동물 하나. 근접형(다가가서 문다)과 원거리형(거리를 두고 옆으로 돌며 쏜다).
/// 벽 너머는 보지 못한다(시야 선 검사). 길 찾기는 아직 없다(벽을 따라 미끄러짐).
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
  final Random _rng = Random();
  double _wanderWait = 0;
  double _wanderTime = 0;
  double _attackCd = 0;
  double _hitFlash = 0;
  double _alertTime = 0;
  late double _strafeSign;
  bool dead = false;

  double get radius => data.radius;

  @override
  void update(double dt) {
    if (dead) return;
    _attackCd = max(_attackCd - dt, 0);
    _hitFlash = max(_hitFlash - dt, 0);
    _alertTime = max(_alertTime - dt, 0);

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
        _alertTime = 3;
      }
    } else {
      _alertTime = 0;
    }

    if (_alertTime > 0 && dist < double.infinity) {
      if (data.attack == EnemyAttack.ranged) {
        _actRanged(toTarget, dist, canSee);
      } else {
        _actMelee(toTarget, dist);
      }
    } else {
      _wander(dt);
    }
    if (_velocity.length > 1) facing.setFrom(_velocity.normalized());

    position.addScaled(_velocity, dt);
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

  void _actMelee(Vector2 toTarget, double dist) {
    if (dist > 0) facing.setFrom(toTarget.normalized());
    if (dist > data.reach) {
      _velocity.setFrom(toTarget.normalized() * data.speed);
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
    if (dist > keep + 60 || !canSee) {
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
    final to = _wanderTo - position;
    if (to.length < 10 || _wanderTime > 4) {
      _wanderWait = 1 + _rng.nextDouble() * 2;
      _wanderTime = 0;
      final a = _rng.nextDouble() * 2 * pi;
      final d = 30 + _rng.nextDouble() * 120;
      _wanderTo.setValues(home.x + cos(a) * d, home.y + sin(a) * d);
      _velocity.setZero();
    } else {
      _velocity.setFrom(to.normalized() * data.speed * 0.4);
    }
  }

  void takeDamage(int amount) {
    if (dead) return;
    hp -= amount;
    _hitFlash = 0.1;
    _alertTime = 4;
    if (hp <= 0) {
      dead = true;
      game.onEnemyKilled(this);
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final r = radius;
    Color body;
    switch (kind) {
      case 'magpie':
        body = const Color(0xFF262633);
      case 'hound':
        body = const Color(0xFFBF9966);
      default:
        body = const Color(0xFF8C6B52);
    }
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
  }
}
