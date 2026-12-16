import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'draw_utils.dart';
import 'map_data.dart';

/// 탈출구. 원 안에 정해진 시간만큼 서 있으면 탈출 성공(판정은 RaidGame).
class ExtractionZone extends PositionComponent {
  ExtractionZone(Vector2 pos) : super(position: pos, priority: -50000);

  final double radius = MapData.extractRadius;
  double _t = 0;

  @override
  void update(double dt) {
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    final pulse = 0.5 + 0.5 * sin(_t * 3);
    canvas.drawCircle(
      Offset.zero,
      radius,
      fill(Color.fromRGBO(77, 230, 128, 0.15 + 0.1 * pulse)),
    );
    canvas.drawCircle(Offset.zero, radius, stroke(const Color(0xCC66FF99), 3));
    drawText(canvas, '탈출', Vector2.zero(), 22, const Color(0xFFD9FFE6));
  }
}
