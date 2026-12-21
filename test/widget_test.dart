import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/game/models/game_data.dart';
import 'package:hello_world/game/models/game_progress.dart';
import 'package:hello_world/game/pages/game_page.dart';
import 'package:hello_world/game/pages/help_page.dart';
import 'package:hello_world/game/raid/collision.dart';
import 'package:hello_world/game/raid/draw_utils.dart';
import 'package:hello_world/game/raid/effects.dart';
import 'package:hello_world/game/raid/hud_controls.dart';
import 'package:hello_world/game/raid/loot_crate.dart';
import 'package:hello_world/game/raid/map_data.dart';
import 'package:hello_world/game/raid/pathfinding.dart';
import 'package:hello_world/game/raid/raid_game.dart';
import 'package:hello_world/game/raid/raid_hud.dart';
import 'package:hello_world/game/raid/tutorial.dart';
import 'package:hello_world/game/services/save_service.dart';
import 'package:hello_world/game/services/sound_service.dart';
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
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // 테스트에는 소리 장치가 없다.
    GameSounds.disabledForTests = true;
  });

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

    // 왼쪽 아래를 손가락으로 끌면 강아지가 움직인다.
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
    expect(find.textContaining('지난 탐험: 탈출 성공! 새 기록!'), findsOneWidget);
    expect(find.textContaining('최고 기록: 한 판 최고 150코인'), findsOneWidget);
    expect(find.textContaining('황금 도토리 ×1'), findsOneWidget); // 보관함
    expect(find.text('가장 값진 것: 황금 도토리 (150코인)'), findsOneWidget);
    expect(find.textContaining('물리친 적'), findsOneWidget);
    expect(find.textContaining('물건 1개 150코인'), findsOneWidget);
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

  testWidgets('판 도중 앱이 꺼지면 다시 켰을 때 실패한 판으로 마무리한다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // 상자 옆에서 물건을 줍는다.
    final game = _raidGame(tester);
    final crate = game.crates
        .firstWhere((c) => c.items.any((id) => GameData.items.containsKey(id)));
    game.player.position.setFrom(crate.position);
    await tester.pump(const Duration(milliseconds: 16));
    game.interact();
    final lost = game.player.bag.length;
    expect(lost, greaterThan(0));
    await tester.pump();

    // 판을 끝내지 않고 앱을 없앤 뒤 새로 켠다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('탐험 도중 앱이 꺼짐. 가방 속 물건 $lost개를 잃었어요.'),
        findsOneWidget);
    var saved = await SaveService().load();
    expect(saved.raidsPlayed, 1);
    expect(saved.raidsSurvived, 0);
    expect(saved.stash, isEmpty);
    expect(saved.activeRaidItems, isNull);

    // 은신처에서 다시 켜면 판 수가 또 늘지 않는다.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    saved = await SaveService().load();
    expect(saved.raidsPlayed, 1);
    expect(find.textContaining('앱이 꺼짐'), findsNothing);
    expect(tester.takeException(), isNull);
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

  test('길 찾기는 건물을 돌아가는 길을 낸다', () {
    // 첫 건물(300,300,420,300) 왼쪽에서 오른쪽으로.
    final from = Vector2(240, 450);
    final to = Vector2(780, 450);
    expect(NavGrid.clearPath(from, to, 18), isFalse);
    final path = NavGrid.findPath(from, to, r: 18)!;
    expect(path.last.distanceTo(to), lessThan(0.001));
    var a = from;
    for (final p in path) {
      // 점과 점 사이는 건물을 지나지 않는다.
      expect(Collision.lineOfSight(a, p), isTrue);
      a = p;
    }
    // 막힘이 없으면 바로 간다.
    expect(NavGrid.findPath(Vector2(100, 750), Vector2(3000, 750))!.length, 1);
  });

  testWidgets('쫓는 적은 건물을 돌아서 온다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final game = _raidGame(tester);

    // 다른 적은 치우고 들쥐 하나만 건물 왼쪽에, 강아지는 오른쪽에 둔다.
    final rat = game.enemies.firstWhere((e) => e.kind == 'rat');
    for (final e in [...game.enemies]) {
      if (!identical(e, rat)) {
        e.dead = true;
        e.removeFromParent();
        game.enemies.remove(e);
      }
    }
    rat.position.setValues(250, 450);
    game.player.position.setValues(770, 450);
    game.player.hp = 9999;
    rat.takeDamage(0); // 맞아서 강아지 쪽을 안다.

    final before = rat.position.distanceTo(game.player.position);
    for (var i = 0; i < 480; i++) {
      game.player.position.setValues(770, 450);
      await tester.pump(const Duration(milliseconds: 16));
    }
    // 벽에 막혀 멈추지 않고 돌아와서 가까이 붙는다.
    expect(rat.position.distanceTo(game.player.position), lessThan(80));
    expect(before, greaterThan(500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('일시정지, 앱이 가려질 때 멈춤, 뒤로 가기, 탐험 포기', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final game = _raidGame(tester);

    Future<void> run(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    // 오른쪽 위 버튼으로 멈추면 시간이 가지 않는다.
    await tester.tap(find.bySemanticsLabel('일시정지'));
    await tester.pump();
    expect(find.text('잠시 멈춤'), findsOneWidget);
    final t = game.timeLeft;
    await run(60);
    expect(game.timeLeft, t);

    // 계속하기를 누르면 다시 돈다.
    await tester.tap(find.text('계속하기'));
    await run(30);
    expect(find.text('잠시 멈춤'), findsNothing);
    expect(game.timeLeft, lessThan(t));

    // 앱이 뒤로 가면 멈추고, 돌아와도 직접 계속하기 전까지 멈춰 있다.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('잠시 멈춤'), findsOneWidget);
    final t2 = game.timeLeft;
    await run(30);
    expect(game.timeLeft, t2);

    // 휴대폰 뒤로 가기는 앱을 끄지 않고 멈춤을 켜고 끈다.
    await tester.binding.handlePopRoute();
    await run(5);
    expect(find.text('잠시 멈춤'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('잠시 멈춤'), findsOneWidget);

    // 탐험 포기: 확인하면 가방을 잃고 은신처로 돌아온다.
    game.player.addToBag('gold_acorn');
    await tester.tap(find.text('탐험 포기'));
    await run(30); // 판 화면은 늘 다음 프레임을 그려서 pumpAndSettle 을 쓰지 않는다.
    expect(find.text('탐험을 포기할까요?'), findsOneWidget);
    await tester.tap(find.text('포기하기'));
    await run(30);
    await tester.pumpAndSettle();
    expect(find.text('털뭉치 탐험대 은신처'), findsOneWidget);
    expect(find.textContaining('지난 탐험: 탐험 포기'), findsOneWidget);
    expect(find.textContaining('황금 도토리'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('은신처 소리 버튼은 작게·보통·크게·끔을 돌아가며 바꾸고 저장한다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    expect(find.text('소리 보통'), findsOneWidget);
    expect(GameSounds.enabled, isTrue);
    expect(GameSounds.volumeScale, 1.0);
    await tester.tap(find.text('소리 보통'));
    await tester.pumpAndSettle();
    expect(find.text('소리 크게'), findsOneWidget);
    expect(GameSounds.volumeScale, greaterThan(1.0));
    expect(GameSounds.scaled(0.9), lessThanOrEqualTo(1.0));
    await tester.tap(find.text('소리 크게'));
    await tester.pumpAndSettle();
    expect(find.text('소리 끔'), findsOneWidget);
    expect(GameSounds.enabled, isFalse);
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('animal_party_save')!) as Map;
    expect(saved['sound_on'], isFalse);
    await tester.tap(find.text('소리 끔'));
    await tester.pumpAndSettle();
    expect(find.text('소리 작게'), findsOneWidget);
    expect(GameSounds.enabled, isTrue);
    expect(GameSounds.volumeScale, lessThan(1.0));
    // 보통으로 돌려 둔다(다른 테스트에 영향 없게).
    await tester.tap(find.text('소리 작게'));
    await tester.pumpAndSettle();
    expect(find.text('소리 보통'), findsOneWidget);
    expect(GameSounds.volumeScale, 1.0);
    final back = jsonDecode(prefs.getString('animal_party_save')!) as Map;
    expect(back['sound_level'], 1);
  });

  testWidgets('은신처 만든 이 버튼으로 크레딧과 라이선스 화면이 열린다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('만든 이'));
    await tester.pumpAndSettle();
    expect(find.text('직접 만든 것'), findsOneWidget);
    expect(find.text('효과음 12개'), findsOneWidget);
    await tester.tap(find.text('오픈소스 라이선스 전문 보기'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    // 뒤로 두 번 가면 은신처로 돌아온다.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('털뭉치 탐험대 은신처'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('첫 판 안내는 해 보면 다음 줄로, 안 해도 시간이 지나면 넘어간다', () {
    final t = RaidTutorial()..start();
    expect(t.text, RaidTutorial.steps[0]);
    void tick({double moved = 0, bool aiming = false, int bag = 0}) =>
        t.update(0.1, moved: moved, aiming: aiming, bagCount: bag);
    tick(moved: 50);
    expect(t.step, 0);
    tick(moved: 130);
    expect(t.step, 1); // 움직였다
    for (var i = 0; i < 5; i++) {
      tick(moved: 130, aiming: true);
    }
    expect(t.step, 2); // 0.5초 조준했다
    // 줍지 않아도 20초가 지나면 넘어간다.
    for (var i = 0; i < 201; i++) {
      tick(moved: 130);
    }
    expect(t.step, 3);
    for (var i = 0; i < 61; i++) {
      tick(moved: 130);
    }
    expect(t.active, isFalse);
    expect(t.text, isNull);
  });

  testWidgets('첫 판에만 단계별 안내가 나온다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final game = _raidGame(tester);
    expect(game.tutorial.text, RaidTutorial.steps[0]);
    game.player.position.setValues(400, 1100); // 250 움직인 것으로
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.tutorial.step, 1);
    expect(tester.takeException(), isNull);
  });

  test('이동 스틱은 살짝 닿은 정도로는 움직이지 않고 끝까지 밀면 1이 된다', () {
    final stick = TouchStick(deadzone: GameData.moveDeadzone)
      ..region = const Rect.fromLTWH(0, 0, 500, 500);
    final r = GameData.stickRadius;
    expect(stick.tryGrab(1, Vector2(200, 200)), isTrue);
    stick.move(1, Vector2(200 + r * GameData.moveDeadzone * 0.5, 200));
    expect(stick.value.length, 0);
    stick.move(1, Vector2(200 + r * 2, 200)); // 반지름보다 멀리
    expect(stick.value.x, closeTo(1, 1e-6));
    stick.move(1, Vector2(200, 200 - r * 0.56)); // 죽은 구역 바깥 절반
    expect(stick.value.y, closeTo(-0.5, 1e-6));
    stick.release(1);
    expect(stick.value.isZero(), isTrue);
  });

  testWidgets('강아지는 걸을 때만 통통 뛰고 멈추면 가라앉는다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final game = _raidGame(tester);
    expect(game.player.walkAmount, 0);
    expect(game.player.walkHop, 0);
    game.hud.moveStick.value.setValues(1, 0);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.player.walkAmount, greaterThan(0.9));
    game.hud.moveStick.value.setZero();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.player.walkAmount, 0);
    expect(game.player.walkHop, 0);
    expect(tester.takeException(), isNull);
  });

  test('상자에서 물건을 꺼내면 뚜껑이 튀어 올랐다 닫힌다', () {
    final crate = LootCrate(
        pos: Vector2.zero(), items: ['x'], rich: false, isDrop: false);
    expect(crate.lidLift, 0);
    crate.popLid();
    crate.update(LootCrate.lidPopSeconds / 2);
    expect(crate.lidLift, closeTo(LootCrate.lidPopHeight, 1e-6));
    crate.update(LootCrate.lidPopSeconds);
    expect(crate.lidLift, 0);
    final drop =
        LootCrate(pos: Vector2.zero(), items: ['x'], rich: false, isDrop: true);
    drop.popLid();
    drop.update(0.1);
    expect(drop.lidLift, 0); // 꾸러미는 뚜껑이 없다
  });

  testWidgets('적은 총알에 맞으면 날아온 쪽으로 밀렸다가 멈춘다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final enemy = _raidGame(tester).enemies.firstWhere((e) => !e.dead);
    enemy.takeDamage(0, from: Vector2(3, 0));
    expect(enemy.knockback.x, closeTo(GameData.enemyKnockback, 1e-6));
    expect(enemy.knockback.y, 0);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(enemy.knockback.isZero(), isTrue);
    expect(tester.takeException(), isNull);
  });

  test('쓰러진 적 연기와 주운 물건 글자는 정해진 시간 안에 끝난다', () {
    final poof =
        Poof(pos: Vector2.zero(), color: const Color(0xFF8C6B52), radius: 18);
    final text = FloatText(
      pos: Vector2.zero(),
      text: '도토리',
      color: FloatText.colorFor('x'),
      delay: 0.2,
    );
    poof.update(0.1);
    text.update(0.1);
    expect(poof.progress, greaterThan(0));
    expect(text.progress, 0); // 아직 차례를 기다리는 중
    for (var i = 0; i < 15; i++) {
      poof.update(0.1);
      text.update(0.1);
    }
    expect(poof.progress, 1);
    expect(text.progress, 1);
    expect(FloatText.colorFor(GameData.healId), isNot(FloatText.colorFor('x')));
  });

  testWidgets('은신처 무기 버튼에 초당 피해·탄창·사거리가 보인다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    final pistol = GameData.weapons[GameData.defaultWeapon]!;
    expect(
      find.text('초당 피해 ${pistol.sustainedDps.round()} · 탄창 12 · 보통'),
      findsOneWidget,
    );
    expect(find.text('초당 피해 33 · 탄창 4 · 멀리'), findsOneWidget); // 저격총
    expect(tester.takeException(), isNull);
  });

  test('최고 기록은 더 좋을 때만 바뀌고 저장했다 읽어도 남는다', () {
    final p = GameProgress();
    expect(p.recordEscape(haulValue: 120, seconds: 200), isTrue);
    expect(p.recordEscape(haulValue: 80, seconds: 250), isFalse);
    expect(p.recordEscape(haulValue: 90, seconds: 150), isTrue); // 더 빠름
    expect(p.bestHaulValue, 120);
    expect(p.fastestEscapeSeconds, 150);
    final back = GameProgress.fromJson(
        jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>);
    expect(back.bestHaulValue, 120);
    expect(back.fastestEscapeSeconds, 150);
    // 옛 저장(기록 칸 없음)은 기록 없음으로 읽힌다.
    final old = GameProgress.fromJson({'version': 1, 'coins': 10});
    expect(old.bestHaulValue, 0);
    expect(old.fastestEscapeSeconds, 0);
  });

  testWidgets('남은 시간 1분·30초·10초에 한 번씩만 알린다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final game = _raidGame(tester);
    expect(game.warningsGiven, 0);
    game.timeLeft = 60.02;
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.warningsGiven, 1);
    game.timeLeft = 29.99; // 한 프레임에 30초를 넘어도 한 번만
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.warningsGiven, 2);
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.warningsGiven, 2);
    expect(RaidHud.timerColor(90), const Color(0xFFFFFFFF));
    expect(RaidHud.timerColor(45), isNot(RaidHud.timerColor(90)));
    expect(RaidHud.timerColor(20), isNot(RaidHud.timerColor(45)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('가방이 가득 차면 상자 앞 줍기 버튼이 "가득"으로 바뀐다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final game = _raidGame(tester);
    final crate = game.crates.firstWhere((c) => !c.isDrop);
    crate.items
      ..clear()
      ..add('scrap');
    game.player.position.setFrom(crate.position + Vector2(0, 20));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.hud.interactButton.visible, isTrue);
    expect(game.hud.interactButton.label, '줍기');
    while (!game.player.isBagFull) {
      game.player.addToBag('cloth');
    }
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.hud.interactButton.label, '가득');
    // 주스는 가방 칸을 쓰지 않으니, 주스가 든 상자는 가득 차도 주울 수 있다.
    crate.items.add(GameData.healId);
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.hud.interactButton.label, '줍기');
    crate.items.remove(GameData.healId);

    // 상자에 가방의 가장 싼 물건보다 값진 것이 있으면 "바꾸기"가 되고, 누르면 바꿔 담는다.
    crate.items.add('gold_acorn');
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.hud.interactButton.label, '바꾸기');
    final slots = game.player.bag.length;
    game.interact();
    expect(game.player.bag.length, slots);
    expect(game.player.bag, contains('gold_acorn'));
    expect(crate.items, isNot(contains('gold_acorn')));
    expect(crate.items.where((id) => id == 'cloth').length, 1); // 헝겊 하나를 내려놓음
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.hud.interactButton.label, '가득'); // 남은 건 고철(5)과 헝겊(6)뿐
    expect(tester.takeException(), isNull);
  });

  testWidgets('적은 발견하면 "!", 놓치고 찾으러 가면 "?"를 머리 위에 띄운다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final game = _raidGame(tester);
    final rat = game.enemies.firstWhere((e) => e.kind == 'rat');
    expect(rat.mark, isNull);
    // 적 자리는 판마다 달라지므로, 벽이 없는 큰길 위로 옮겨 놓고 본다.
    rat.position.setValues(1400, 750);
    game.player.position.setValues(1470, 750);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(rat.mark, '!');
    // 멀리 사라지면 3초 동안 쫓다가, 마지막으로 본 곳을 찾으러 가며 "?".
    game.player.position.setFrom(rat.position + Vector2(0, 1400));
    var sawQuestion = false;
    for (var i = 0; i < 260 && !sawQuestion; i++) {
      game.player.hp = game.player.maxHp; // 다른 적에게 쓰러지지 않게
      await tester.pump(const Duration(milliseconds: 16));
      sawQuestion = rat.mark == '?';
    }
    expect(sawQuestion, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('작은 지도는 오른쪽 위에서 일시정지 버튼과 겹치지 않고 내 위치를 따라간다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final game = _raidGame(tester);
    final hud = game.hud;
    final mini = hud.minimap;
    // 화면 좌표로 바꿔 일시정지 버튼(오른쪽 위 8 + 48)과 겹치지 않는지 본다.
    final screenRight = mini.rect.right * hud.uiScale;
    final screenWidth =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(screenRight, lessThan(screenWidth - 8 - 48));
    expect(mini.rect.left, greaterThan(hud.virtualSize.x / 2));
    // 맵 모서리는 지도 모서리로, 맵 가운데는 지도 가운데로.
    expect(mini.toMini(Vector2.zero()), mini.rect.topLeft);
    expect((mini.toMini(MapData.size) - mini.rect.bottomRight).distance,
        lessThan(0.001));
    expect(tester.takeException(), isNull);
  });

  test('흐려지거나 커졌다 작아지는 글자도 글씨 캐시를 끝없이 늘리지 않는다', () {
    clearTextCache();
    // 시계 맥박(크기)과 흐려지는 글자(투명도)를 한 판 길이만큼 흉내 낸다.
    for (var frame = 0; frame < 18000; frame++) {
      final t = frame / 60;
      textPaint(30 + 6 * (t - t.floor()), const Color(0xFFFF6666));
      textPaint(16, Color.fromRGBO(255, 199, 77, (frame % 60) / 60));
    }
    expect(textCacheSize, lessThanOrEqualTo(textCacheLimit));
    expect(textCacheSize, lessThan(64)); // 13가지 크기 + 16가지 투명도 정도
  });

  test('판마다 적 자리가 달라져도 건물 안이나 출발점 가까이에는 안 생긴다', () {
    for (final spot in [
      ...MapData.spareEnemySpots,
      for (final (_, p) in MapData.enemySpawns) p,
    ]) {
      for (final b in MapData.buildings) {
        expect(b.inflate(24).contains(Offset(spot.x, spot.y)), isFalse,
            reason: '$spot 가 건물 $b 안');
      }
      expect(spot.distanceTo(MapData.playerStart), greaterThan(450),
          reason: '$spot 가 출발점에 너무 가까움');
      expect(spot.x > 0 && spot.x < MapData.size.x, isTrue);
      expect(spot.y > 0 && spot.y < MapData.size.y, isTrue);
    }
    final layouts = <String>{};
    for (var seed = 0; seed < 20; seed++) {
      final spawns = MapData.rollEnemySpawns(Random(seed));
      expect(spawns.length, MapData.enemySpawns.length);
      final hound = spawns.firstWhere((s) => s.$1 == 'hound');
      final fixed = MapData.enemySpawns.firstWhere((s) => s.$1 == 'hound');
      expect(hound.$2, fixed.$2); // 경비대장은 늘 창고 앞
      final keys = spawns.map((s) => '${s.$2.x},${s.$2.y}').toSet();
      expect(keys.length, spawns.length); // 같은 자리에 둘이 서지 않음
      layouts.add(keys.join('|'));
    }
    expect(layouts.length, greaterThan(10)); // 판마다 꽤 다르다
  });

  testWidgets('은신처 도움말 버튼으로 조작과 규칙을 다시 볼 수 있다', (tester) async {
    useGalaxyS21Landscape(tester);
    await tester.pumpWidget(const MaterialApp(home: GamePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('도움말'));
    await tester.pumpAndSettle();
    for (final s in HelpPage.sections) {
      expect(find.text(s.$1), findsOneWidget);
    }
    // 숫자는 게임 설정에서 읽는다.
    expect(find.textContaining('한 판은 5분'), findsOneWidget);
    expect(find.textContaining('1분·30초·10초'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('털뭉치 탐험대 은신처'), findsOneWidget);
  });

  test('효과음 파일이 모두 있다', () {
    for (final name in GameSounds.all) {
      expect(File('assets/audio/$name').existsSync(), isTrue, reason: name);
    }
  });
}
