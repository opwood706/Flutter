// 구글 플레이 스토어 스크린샷 초안(1920×1080, 16:9)을 만든다.
//
// 실행: flutter test tools/store_shots_test.dart
// 결과: store/screenshots/01-hideout.png ~ 04-after-raid.png
//
// 한글 글꼴은 리눅스의 문천역 정흑(wqy-zenhei)을 임시로 쓴다. 글꼴이 없으면 건너뛴다.
// 출시용 최종본은 Noto Sans KR 을 앱에 넣은 뒤(3주 차) 다시 찍는다.
// test/ 밖에 두어 평소 flutter test 에서는 돌지 않게 했다. 그래서 테스트 전용 함수 경고를 끈다.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/game/pages/game_page.dart';
import 'package:hello_world/game/raid/draw_utils.dart';
import 'package:hello_world/game/raid/raid_game.dart';
import 'package:hello_world/game/services/sound_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _fontPath = '/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc';
const _outDir = 'store/screenshots';
const _pixelRatio = 2.25; // 논리 853×480 → 실제 1920×1080

Future<void> _loadFont() async {
  final bytes = File(_fontPath).readAsBytesSync();
  for (final family in ['Roboto', 'FlutterTest', 'Ahem']) {
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Future<void> _save(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _frames(WidgetTester tester, int n) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  testWidgets('스토어 스크린샷', (tester) async {
    GameSounds.disabledForTests = true;
    SharedPreferences.setMockInitialValues({
      'animal_party_save':
          '{"version":1,"coins":185,"stash":{"scrap":4,"battery":2,"radio":1},"upgrades":{"bag":1,"bed":0,"workbench":1},"equipped_weapon":"pinecone_shotgun","raids_played":3,"raids_survived":2}',
    });
    await tester.runAsync(_loadFont);
    GameFonts.family = 'Roboto';
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = _pixelRatio;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: 'Roboto',
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF3FA96B),
            brightness: Brightness.dark,
          ),
        ),
        home: const GamePage(),
      ),
    ));
    await tester.pumpAndSettle();
    await _save(tester, key, '01-hideout');

    // 판 시작
    await tester.tap(find.text('탐험 출발!'));
    await tester.pump();
    await _frames(tester, 20);
    final game = (tester.widget(find.byWidgetPredicate((w) => w is GameWidget))
            as GameWidget)
        .game! as RaidGame;

    // 첫 판 안내 글은 지우고, 남은 시간은 판 중간쯤으로 맞춘다.
    game.hud.showMessage('', 0);
    game.timeLeft = 212;

    // 2. 싸움: 들개 근처에서 왼손 이동, 오른손 조준
    game.player.position.setValues(2380, 760);
    final move = await tester.startGesture(const Offset(150, 330));
    await move.moveBy(const Offset(35, -8));
    final aim = await tester.startGesture(const Offset(700, 330));
    await aim.moveBy(const Offset(50, -10));
    await _frames(tester, 45);
    await _save(tester, key, '02-battle');
    await move.up();
    await aim.up();
    await _frames(tester, 5);

    // 3. 탈출: 가방에 물건을 담고 탈출 지점 안에서 기다리는 중
    for (final e in List.of(game.enemies)) {
      e.removeFromParent();
    }
    game.enemies.clear();
    game.player.bag
      ..clear()
      ..addAll(['radio', 'battery', 'scrap', 'battery']);
    game.timeLeft = 95;
    game.player.position.setValues(3020, 180);
    await _frames(tester, 20);
    game.extractProgress = game.extractTotal * 0.55;
    await _frames(tester, 10);
    await _save(tester, key, '03-extract');

    // 4. 탈출 성공 뒤 은신처(지난 탐험 결과와 늘어난 보관함)
    game.extractProgress = game.extractTotal;
    await _frames(tester, 5);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _save(tester, key, '04-after-raid');
  }, skip: !File(_fontPath).existsSync());
}
