import 'dart:ui';

import 'package:flame/components.dart';

import 'collision.dart';
import 'draw_utils.dart';
import 'raid_game.dart';

/// 총알 하나. 벽이나 상대에 닿으면 사라진다.
class Bullet extends PositionComponent with HasGameReference<RaidGame> {
  Bullet({
    required Vector2 pos,
    required Vector2 dir,
    required double speed,
    required this.damage,
    required double maxRange,
    required this.fromPlayer,
  })  : velocity = dir.normalized() * speed,
        _life = maxRange / (speed < 1 ? 1 : speed),
        super(position: pos, priority: 100000);

  static const radius = 5.0;

  final Vector2 velocity;
  final int damage;
  final bool fromPlayer;
  double _life;
  final Vector2 _prev = Vector2.zero();

  @override
  void update(double dt) {
    _prev.setFrom(position);
    position.addScaled(velocity, dt);
    _life -= dt;
    if (_life <= 0 || Collision.hitsWall(position, radius)) {
      removeFromParent();
      return;
    }
    if (fromPlayer) {
      for (final e in game.enemies) {
        if (e.dead) continue;
        if (Collision.segmentHitsCircle(
          _prev,
          position,
          e.position,
          e.radius + radius,
        )) {
          e.takeDamage(damage, from: velocity);
          removeFromParent();
          return;
        }
      }
    } else {
      final p = game.player;
      if (p.alive &&
          Collision.segmentHitsCircle(
            _prev,
            position,
            p.position,
            p.radius + radius,
          )) {
        p.takeDamage(damage);
        removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawCircle(
      Offset.zero,
      radius,
      fill(fromPlayer ? const Color(0xFFFFE666) : const Color(0xFFFF6666)),
    );
  }
}
