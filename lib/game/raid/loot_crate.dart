import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/game_data.dart';
import 'draw_utils.dart';
import 'player.dart';

/// 상자(또는 적이 떨어뜨린 꾸러미). 줍기 버튼으로 물건을 가방에 옮긴다.
class LootCrate extends PositionComponent {
  LootCrate({
    required Vector2 pos,
    required List<String> items,
    required this.rich,
    required this.isDrop,
  })  : items = List.of(items),
        super(position: pos, priority: pos.y.toInt());

  final List<String> items;
  final bool rich;
  final bool isDrop;
  bool highlighted = false;

  bool get hasItems => items.isNotEmpty;

  /// 들어가는 것만 옮기고(가방이 차거나 주스를 더 못 들면 남긴다), 옮긴 개수를 돌려준다.
  int takeItems(Player player) {
    var taken = 0;
    for (var i = items.length - 1; i >= 0; i--) {
      if (player.addToBag(items[i])) {
        items.removeAt(i);
        taken++;
      }
    }
    if (isDrop && !hasItems) removeFromParent();
    return taken;
  }

  /// 상자 하나에 넣을 물건을 뽑는다.
  static List<String> rollContents(bool rich, Random rng) {
    final count = rich ? 2 + rng.nextInt(3) : 1 + rng.nextInt(3);
    final result = [
      for (var i = 0; i < count; i++) GameData.rollItem(rich, rng),
    ];
    final healChance =
        rich ? GameData.healRichChance : GameData.healCrateChance;
    if (rng.nextDouble() < healChance) result.add(GameData.healId);
    return result;
  }

  @override
  void render(Canvas canvas) {
    final alpha = hasItems ? 1.0 : 0.35;
    if (isDrop) {
      canvas.drawCircle(
        Offset.zero,
        12,
        fill(Color.fromRGBO(204, 179, 115, alpha)),
      );
      canvas.drawLine(
        const Offset(-5, -10),
        const Offset(5, -10),
        stroke(Color.fromRGBO(102, 77, 51, alpha), 3),
      );
    } else {
      const rect = Rect.fromLTWH(-17, -14, 34, 28);
      canvas.drawRect(rect, fill(Color.fromRGBO(140, 97, 56, alpha)));
      canvas.drawLine(
        const Offset(-17, -4),
        const Offset(17, -4),
        stroke(Color.fromRGBO(89, 61, 36, alpha), 2),
      );
      if (rich) {
        canvas.drawRect(rect, stroke(Color.fromRGBO(255, 204, 77, alpha), 3));
      }
    }
    if (items.contains(GameData.healId)) {
      canvas.drawCircle(
        const Offset(14, -16),
        6,
        fill(Color.fromRGBO(230, 64, 102, alpha)),
      );
    }
    if (highlighted && hasItems) {
      canvas.drawCircle(Offset.zero, 26, stroke(const Color(0xFFFFFF66), 2));
    }
  }
}
