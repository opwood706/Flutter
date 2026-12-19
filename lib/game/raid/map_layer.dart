import 'dart:ui';

import 'package:flame/components.dart';

import 'draw_utils.dart';
import 'map_data.dart';

/// 땅, 길, 건물(지붕 + 앞벽), 맵 테두리.
class MapLayer extends Component {
  MapLayer() : super(priority: -100000);

  static const _ground = Color(0xFF6B8C5C);
  static const _road = Color(0xFF998C73);
  static const _roof = Color(0xFF8C594D);
  static const _front = Color(0xFF5C4D47);
  static const _outline = Color(0xFF33261F);

  @override
  void render(Canvas canvas) {
    final mapRect = Rect.fromLTWH(0, 0, MapData.size.x, MapData.size.y);
    canvas.drawRect(mapRect, fill(_ground));
    for (final r in MapData.roads) {
      canvas.drawRect(r, fill(_road));
    }
    const frontHeight = 40.0;
    for (final r in MapData.buildings) {
      canvas.drawRect(
        Rect.fromLTWH(r.left, r.top, r.width, r.height - frontHeight),
        fill(_roof),
      );
      canvas.drawRect(
        Rect.fromLTWH(r.left, r.bottom - frontHeight, r.width, frontHeight),
        fill(_front),
      );
      canvas.drawRect(r, stroke(_outline, 3));
    }
    canvas.drawRect(mapRect, stroke(const Color(0xFF1A1A1A), 8));
  }
}
