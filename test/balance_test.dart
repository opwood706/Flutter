// 밸런스 계산: 몇 판 만에 업그레이드를 다 올리는지 몬테카를로로 센다.
// 숫자를 바꾸면 이 테스트가 목표 범위를 지키는지 알려 준다.
// 결과 표를 보고 싶으면: flutter test test/balance_test.dart --reporter expanded
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/game/models/game_data.dart';
import 'package:hello_world/game/raid/loot_crate.dart';
import 'package:hello_world/game/raid/map_data.dart';

/// 한 판 가정: 지도 위 상자를 아무 순서로 열어 가방을 채운다.
/// 귀한 상자(들개 경비대장이 지킴)는 [richChance] 확률로만 연다.
/// 탈출은 [extractChance] 확률로 성공하고, 실패하면 가방을 잃는다.
const richChance = 0.3;
const extractChance = 0.8;

int simulateRaid(int bagSlots, Random rng) {
  final crates = [
    for (final (_, rich) in MapData.crates)
      if (!rich || rng.nextDouble() < richChance) rich,
  ]..shuffle(rng);
  var value = 0;
  var used = 0;
  for (final rich in crates) {
    for (final id in LootCrate.rollContents(rich, rng)) {
      if (id == GameData.healId) continue;
      if (used >= bagSlots) break;
      used++;
      value += GameData.itemValue(id);
    }
    if (used >= bagSlots) break;
  }
  return rng.nextDouble() < extractChance ? value : 0;
}

/// 판을 돌며 살 수 있는 가장 싼 업그레이드부터 산다.
/// 돌려주는 값: (첫 업그레이드까지 판 수, 모두 올리기까지 판 수, 판당 평균 코인)
(int, int, double) simulateCampaign(Random rng) {
  final levels = {for (final k in GameData.upgradeKeys) k: 0};
  var coins = 0;
  var runs = 0;
  var first = 0;
  var earned = 0;
  bool allDone() => GameData.upgradeKeys
      .every((k) => levels[k]! >= GameData.upgrades[k]!.maxLevel);
  while (!allDone() && runs < 500) {
    final bag = GameData.upgrades['bag']!.values[levels['bag']!];
    final got = simulateRaid(bag, rng);
    coins += got;
    earned += got;
    runs++;
    while (true) {
      String? pick;
      var cheapest = 1 << 30;
      for (final k in GameData.upgradeKeys) {
        final u = GameData.upgrades[k]!;
        final lv = levels[k]!;
        if (lv >= u.maxLevel) continue;
        if (u.costs[lv] < cheapest) {
          cheapest = u.costs[lv];
          pick = k;
        }
      }
      if (pick == null || coins < cheapest) break;
      coins -= cheapest;
      levels[pick] = levels[pick]! + 1;
      if (first == 0) first = runs;
    }
  }
  return (first, runs, earned / runs);
}

void main() {
  test('밸런스: 첫 업그레이드는 1~2판, 모두 올리기는 10~16판', () {
    final rng = Random(7);
    const trials = 2000;
    var firstSum = 0, allSum = 0;
    var coinSum = 0.0;
    final all = <int>[];
    for (var i = 0; i < trials; i++) {
      final (f, a, c) = simulateCampaign(rng);
      firstSum += f;
      allSum += a;
      coinSum += c;
      all.add(a);
    }
    all.sort();
    final first = firstSum / trials;
    final avgAll = allSum / trials;
    final total = GameData.upgrades.values
        .fold<int>(0, (s, u) => s + u.costs.fold<int>(0, (a, b) => a + b));
    // ignore: avoid_print
    print('업그레이드 총비용 $total코인, 판당 평균 ${coinSum ~/ trials}코인, '
        '첫 업그레이드 ${first.toStringAsFixed(1)}판, '
        '모두 올리기 평균 ${avgAll.toStringAsFixed(1)}판 '
        '(빠른 10% ${all[trials ~/ 10]}판, 느린 10% ${all[trials * 9 ~/ 10]}판)');
    expect(first, inInclusiveRange(1, 2));
    expect(avgAll, inInclusiveRange(10, 16));
  });
}
