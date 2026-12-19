import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/game/pages/game_page.dart';
import 'package:hello_world/intro/models/intro_config.dart';
import 'package:hello_world/intro/pages/intro_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 화면 크기를 논리 크기(dp)로 바꾼다.
void setScreen(WidgetTester tester, Size logical, {double ratio = 2.8125}) {
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = logical * ratio;
  addTearDown(tester.view.reset);
}

/// 갤럭시 S21 가로: 2400x1080px, 배율 2.8125 → 853x384dp.
const s21Landscape = Size(2400 / 2.8125, 1080 / 2.8125);

Future<void> pumpIntro(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: IntroPage()));
  // 등장 애니메이션(1.4초)이 끝날 때까지 진행한다. 반복 애니메이션이 있어 pumpAndSettle은 쓰지 않는다.
  await tester.pump(const Duration(milliseconds: 1500));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('인트로에 게임 이름과 시작 버튼이 보인다 (S21 가로)', (tester) async {
    setScreen(tester, s21Landscape);
    await pumpIntro(tester);

    expect(find.text(IntroConfig.title), findsOneWidget);
    expect(find.byKey(IntroPage.startButtonKey), findsOneWidget);
    expect(tester.takeException(), isNull);

    final button = tester.getRect(find.byKey(IntroPage.startButtonKey));
    expect(button.bottom, lessThan(s21Landscape.height));
  });

  testWidgets('시작 버튼을 누르면 게임 화면으로 넘어간다', (tester) async {
    setScreen(tester, s21Landscape);
    await pumpIntro(tester);

    await tester.tap(find.byKey(IntroPage.startButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(GamePage), findsOneWidget);
    expect(find.byType(IntroPage), findsNothing);
  });

  for (final size in const [
    Size(640, 360), // 작은 휴대폰 가로
    Size(915, 412), // 큰 휴대폰 가로
    Size(1280, 800), // 태블릿 가로
  ]) {
    testWidgets(
      '${size.width.toInt()}x${size.height.toInt()} 가로 화면에서도 깨지지 않는다',
      (tester) async {
        setScreen(tester, size);
        await pumpIntro(tester);

        expect(tester.takeException(), isNull);
        expect(find.byKey(IntroPage.startButtonKey), findsOneWidget);
      },
    );
  }

  testWidgets('애니메이션 끄기 설정에서도 바로 보인다', (tester) async {
    setScreen(tester, s21Landscape);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const MaterialApp(home: IntroPage()));
    await tester.pump();

    expect(find.text(IntroConfig.title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
