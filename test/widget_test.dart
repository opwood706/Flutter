import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hello_world/config/game_config.dart';
import 'package:hello_world/game/game_screen.dart';
import 'package:hello_world/intro/intro_screen.dart';
import 'package:hello_world/main.dart';

/// 화면 크기를 논리 크기(dp)로 바꾼다. 갤럭시 S21은 1080x2400px, 배율 3 → 360x800dp.
void setScreen(WidgetTester tester, Size logical, {double ratio = 3}) {
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = logical * ratio;
  addTearDown(tester.view.reset);
}

Future<void> pumpIntro(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  // 등장 애니메이션(1.4초)이 끝날 때까지 진행한다. 반복 애니메이션 때문에 pumpAndSettle은 쓰지 않는다.
  await tester.pump(const Duration(milliseconds: 1500));
}

void main() {
  testWidgets('인트로에 게임 이름과 시작 버튼이 보인다 (갤럭시 S21)', (tester) async {
    setScreen(tester, const Size(360, 800));
    await pumpIntro(tester);

    expect(find.text(GameConfig.title), findsOneWidget);
    expect(find.text(GameConfig.subtitle), findsOneWidget);
    expect(find.byKey(IntroScreen.startButtonKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('시작 버튼을 누르면 게임 화면으로 가고, 돌아올 수 있다', (tester) async {
    setScreen(tester, const Size(360, 800));
    await pumpIntro(tester);

    await tester.tap(find.byKey(IntroScreen.startButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameScreen), findsOneWidget);

    await tester.tap(find.byKey(GameScreen.backButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GameScreen), findsNothing);
    expect(find.byKey(IntroScreen.startButtonKey), findsOneWidget);
  });

  testWidgets('시작 버튼은 화면 안에 있고 버튼 아래에 여백이 남는다 (갤럭시 S21)', (tester) async {
    setScreen(tester, const Size(360, 800));
    await pumpIntro(tester);

    final button = tester.getRect(find.byKey(IntroScreen.startButtonKey));
    expect(button.left, greaterThanOrEqualTo(0));
    expect(button.right, lessThanOrEqualTo(360));
    expect(button.bottom, lessThan(800 - 80));
  });

  for (final size in const [
    Size(320, 568), // 작은 휴대폰
    Size(412, 915), // 큰 휴대폰 (S21 Ultra 등)
    Size(800, 1280), // 태블릿 세로
    Size(800, 360), // 가로로 눕혔을 때
  ]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()} 화면에서도 깨지지 않는다',
        (tester) async {
      setScreen(tester, size);
      await pumpIntro(tester);

      expect(tester.takeException(), isNull);
      expect(find.byKey(IntroScreen.startButtonKey), findsOneWidget);
    });
  }

  testWidgets('애니메이션 끄기 설정에서도 바로 보인다', (tester) async {
    setScreen(tester, const Size(360, 800));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text(GameConfig.title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
