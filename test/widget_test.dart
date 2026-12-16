import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/game/models/game_data.dart';
import 'package:hello_world/game/models/game_progress.dart';
import 'package:hello_world/game/pages/game_page.dart';
import 'package:hello_world/game/raid/collision.dart';
import 'package:hello_world/game/raid/map_data.dart';
import 'package:hello_world/game/raid/raid_game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 갤럭시 S21 가로 화면(2400x1080)으로 맞춘다.
void useGalaxyS21Landscape(WidgetTester tester) {
  tester.view.physicalSize = const Size(2400, 1080);
  tester.view.devicePixelRatio = 2.8125;
  addTearDown(tester.view.reset);
}

RaidGame _raidGame(WidgetTester tester) {
  final w = tester.widget(find.byWidgetPredicate((w) => w is GameWidget));
  return (w as GameWidget).game! as RaidGame;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('은신처가 뜨고 탐험을 시작하면 판이 돌아간다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();

    expect(find.text('털뭉치 탐험대 은신처'), findsOneWidget);
    expect(find.text('코인 0'), findsOneWidget);

    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    // 판을 몇 초 돌려 본다(적 움직임, 카메라, 화면 글씨).
    for (var i = 0; i < 180; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('탐험 출발!'), findsNothing);
    final game = _raidGame(tester);
    expect(game.timeLeft, lessThan(GameData.raidSeconds));
    expect(tester.takeException(), isNull);

    // 왼쪽 아래를 손가락으로 끌면 너구리가 움직인다.
    final start = game.player.position.clone();
    final gesture = await tester.startGesture(const Offset(150, 300));
    await gesture.moveBy(const Offset(60, 0));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    expect(game.player.position.x, greaterThan(start.x + 20));

    // 탈출구에 세워 두면 3초 뒤 은신처로 돌아오고 물건이 보관함에 들어간다.
    game.player.addToBag('gold_acorn');
    game.player.position.setFrom(MapData.extracts.first);
    for (var i = 0; i < 240; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(find.text('털뭉치 탐험대 은신처'), findsOneWidget);
    expect(find.textContaining('지난 탐험: 탈출 성공!'), findsOneWidget);
    expect(find.textContaining('황금 도토리'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('저장 파일의 이상한 값은 걸러진다', () {
    final p = GameProgress.fromJson({
      'coins': -5,
      'stash': {'scrap': 3, 'unknown': 2, 'can': 0},
      'upgrades': {'bag': 99, 'bed': 1},
      'equipped_weapon': 'needle_rifle',
      'raids_played': 4,
    });
    expect(p.coins, 0);
    expect(p.stash, {'scrap': 3});
    expect(p.upgradeLevel('bag'), 3);
    expect(p.upgradeLevel('bed'), 1);
    expect(p.upgradeLevel('workbench'), 0);
    // 작업대가 0단계라 저격총은 못 쓴다.
    expect(p.equippedWeapon, GameData.defaultWeapon);
    expect(p.raidsPlayed, 4);
    expect(p.maxHp, 120);
    expect(p.bagSlots, 12);
  });

  test('업그레이드 비용과 최대 단계', () {
    final p = GameProgress();
    expect(p.upgradeCost('bag'), 60);
    p.upgrades['bag'] = 3;
    expect(p.upgradeCost('bag'), -1);
  });

  test('물건 뽑기는 늘 있는 물건을 돌려준다', () {
    final rng = Random(1);
    for (var i = 0; i < 200; i++) {
      expect(
          GameData.items.containsKey(GameData.rollItem(i.isEven, rng)), isTrue);
    }
  });

  test('벽 충돌과 시야', () {
    // 첫 건물(300,300,420,300) 안쪽 점은 밖으로 밀려난다.
    final c = Vector2(310, 450);
    Collision.pushOutOfWalls(c, 16);
    expect(c.x, closeTo(300 - 16, 0.001));
    // 건물을 가로지르는 선은 막히고, 길 위 선은 뚫려 있다.
    expect(
        Collision.lineOfSight(Vector2(200, 450), Vector2(800, 450)), isFalse);
    expect(
        Collision.lineOfSight(Vector2(100, 750), Vector2(3000, 750)), isTrue);
  });
}
