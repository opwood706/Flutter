import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/game_data.dart';
import 'draw_utils.dart';

/// 적이 쓰러질 때: 몸이 작아지며 사라지고 작은 먼지가 퍼진다.
class Poof extends PositionComponent {
  Poof({required Vector2 pos, required this.color, required this.radius})
      : super(position: pos, priority: pos.y.toInt());

  static const seconds = 0.35;
  final Color color;
  final double radius;
  double _t = 0;

  /// 0(막 쓰러짐)~1(다 사라짐).
  double get progress => min(_t / seconds, 1);

  @override
  void update(double dt) {
    _t += dt;
    if (_t >= seconds) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = 1 - progress;
    final a = (k * 255).round();
    canvas.drawCircle(Offset.zero, radius * k, fill(color.withAlpha(a)));
    final dust = fill(Color.fromARGB((a * 0.7).round(), 230, 220, 200));
    for (var i = 0; i < 6; i++) {
      final ang = i * pi / 3 + 0.3;
      final d = radius * (0.6 + progress * 1.2);
      canvas.drawCircle(Offset(cos(ang) * d, sin(ang) * d), 3.5 * k, dust);
    }
  }
}

/// 주운 물건 이름이 머리 위로 떠올랐다가 흐려진다.
class FloatText extends PositionComponent {
  FloatText({
    required Vector2 pos,
    required this.text,
    required this.color,
    this.delay = 0,
  }) : super(position: pos, priority: 100001);

  static const seconds = 1.0;
  static const rise = 40.0;
  final String text;
  final Color color;
  double delay;
  double _t = 0;

  double get progress => min(_t / seconds, 1);

  @override
  void update(double dt) {
    if (delay > 0) {
      delay -= dt;
      return;
    }
    _t += dt;
    if (_t >= seconds) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (delay > 0) return;
    final fade = progress < 0.6 ? 1.0 : 1 - (progress - 0.6) / 0.4;
    final y = -rise * Curves.easeOut(progress);
    drawText(
        canvas, text, Vector2(0, y), 16, color.withAlpha((fade * 255).round()));
  }

  /// 물건 하나의 글자색: 등급 색, 열매 주스는 분홍.
  static Color colorFor(String id) {
    if (id == GameData.healId) return const Color(0xFFFF8FB0);
    final def = GameData.items[id];
    return def == null
        ? const Color(0xFFFFFFFF)
        : GameData.rarityColors[def.rarity];
  }
}

/// flutter 의존 없이 쓰는 간단한 곡선.
class Curves {
  Curves._();
  static double easeOut(double t) => 1 - (1 - t) * (1 - t);
}
