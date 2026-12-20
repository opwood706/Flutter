import 'dart:ui';

import 'package:flame/components.dart';

import 'draw_utils.dart';
import 'loot_crate.dart';
import 'map_data.dart';

/// 오른쪽 위 작은 지도. 건물, 길, 탈출구, 아직 물건이 남은 상자, 내 위치만 보여 준다.
/// 적은 일부러 그리지 않는다(몰래 다니는 재미를 지키려고).
class Minimap {
  /// HUD 가상 화면(세로 720) 기준 크기. 맵 비율 3200:2200 을 그대로 줄인다.
  static const width = 192.0;
  static double get height => width * MapData.size.y / MapData.size.x;

  Rect rect = Rect.zero;

  double get _scale => rect.width / MapData.size.x;

  /// 맵 좌표 -> 작은 지도 위 좌표.
  Offset toMini(Vector2 world) => Offset(
        rect.left + world.x.clamp(0, MapData.size.x) * _scale,
        rect.top + world.y.clamp(0, MapData.size.y) * _scale,
      );

  Rect _miniRect(Rect r) => Rect.fromLTWH(
        rect.left + r.left * _scale,
        rect.top + r.top * _scale,
        r.width * _scale,
        r.height * _scale,
      );

  void render(
    Canvas canvas, {
    required Vector2 player,
    required Vector2 facing,
    required Iterable<LootCrate> crates,
  }) {
    final frame = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(frame, fill(const Color(0x8C1A1A22)));
    canvas.save();
    canvas.clipRRect(frame);
    final road = fill(const Color(0x26FFFFFF));
    for (final r in MapData.roads) {
      canvas.drawRect(_miniRect(r), road);
    }
    final house = fill(const Color(0x99A89F94));
    for (final b in MapData.buildings) {
      canvas.drawRect(_miniRect(b), house);
    }
    final exit = fill(const Color(0xCC4DE680));
    for (final e in MapData.extracts) {
      canvas.drawCircle(toMini(e), 5, exit);
    }
    for (final c in crates) {
      if (!c.hasItems || c.isDrop) continue;
      canvas.drawCircle(
        toMini(c.position),
        2.2,
        fill(c.rich ? const Color(0xFFFFC74D) : const Color(0xFFD9B380)),
      );
    }
    final me = toMini(player);
    canvas.drawLine(
      me,
      me + Offset(facing.x, facing.y) * 7,
      stroke(const Color(0xFFFFFFFF), 2),
    );
    canvas.drawCircle(me, 3.5, fill(const Color(0xFFFFFFFF)));
    canvas.restore();
    canvas.drawRRect(frame, stroke(const Color(0x66FFFFFF), 1.5));
  }
}
