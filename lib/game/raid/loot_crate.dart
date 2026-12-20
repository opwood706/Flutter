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

  /// 뚜껑이 튀어 올랐다 내려오는 시간.
  static const lidPopSeconds = 0.35;
  static const lidPopHeight = 9.0;
  double _lidTime = 0;

  /// 뚜껑이 지금 올라간 높이(픽셀).
  double get lidLift => _lidTime <= 0
      ? 0
      : sin((1 - _lidTime / lidPopSeconds) * pi) * lidPopHeight;

  void popLid() {
    if (!isDrop) _lidTime = lidPopSeconds;
  }

  @override
  void update(double dt) {
    if (_lidTime > 0) _lidTime = max(_lidTime - dt, 0);
  }

  bool get hasItems => items.isNotEmpty;

  /// 지금 하나라도 가져갈 수 있는지.
  bool hasRoomFor(Player player) => items.any(player.canCarry);

  /// 가방이 가득 찼을 때, 상자에 가방의 가장 싼 물건보다 값진 것이 있는지.
  bool canSwapBetter(Player player) {
    if (player.bag.isEmpty) return false;
    final cheapest = player.bag.map(GameData.itemValue).reduce(min);
    return items.any(
        (id) => id != GameData.healId && GameData.itemValue(id) > cheapest);
  }

  /// 가방의 가장 싼 물건을 상자의 더 값진 물건과 바꾼다. 더 바꿀 게 없을 때까지.
  /// 바꾼 개수를 돌려준다. 내려놓은 물건은 상자에 남는다.
  int swapBetter(Player player) {
    var swaps = 0;
    while (canSwapBetter(player)) {
      final best = items.where((id) => id != GameData.healId).reduce(
          (a, b) => GameData.itemValue(b) > GameData.itemValue(a) ? b : a);
      final cheap = player.bag.reduce(
          (a, b) => GameData.itemValue(b) < GameData.itemValue(a) ? b : a);
      items.remove(best);
      player.bag.remove(cheap);
      items.add(cheap);
      player.bag.add(best);
      swaps++;
    }
    if (swaps > 0) popLid();
    return swaps;
  }

  /// 들어가는 것만 옮기고(가방이 차거나 주스를 더 못 들면 남긴다), 옮긴 개수를 돌려준다.
  int takeItems(Player player) {
    var taken = 0;
    for (var i = items.length - 1; i >= 0; i--) {
      if (player.addToBag(items[i])) {
        items.removeAt(i);
        taken++;
      }
    }
    if (taken > 0) popLid();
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
      final wood = fill(Color.fromRGBO(140, 97, 56, alpha));
      final seam = stroke(Color.fromRGBO(89, 61, 36, alpha), 2);
      const body = Rect.fromLTWH(-17, -4, 34, 18);
      final lid = Rect.fromLTWH(-17, -14 - lidLift, 34, 10);
      canvas.drawRect(body, wood);
      if (lidLift > 0.5) {
        // 열린 틈으로 안쪽 어둠이 보인다.
        canvas.drawRect(Rect.fromLTWH(-15, -4 - lidLift, 30, lidLift),
            fill(Color.fromRGBO(40, 28, 18, alpha)));
      }
      canvas.drawRect(lid, wood);
      canvas.drawLine(Offset(-17, lid.bottom), Offset(17, lid.bottom), seam);
      if (rich) {
        final gold = stroke(Color.fromRGBO(255, 204, 77, alpha), 3);
        canvas.drawRect(body, gold);
        canvas.drawRect(lid, gold);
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
