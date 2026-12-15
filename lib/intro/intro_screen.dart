import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/game_config.dart';
import '../game/game_screen.dart';
import 'starfield_painter.dart';

/// 앱을 켜면 처음 보이는 게임 인트로 화면.
///
/// 갤럭시 S21(360x800dp)을 기준으로 비율을 잡고, 실제 크기는
/// [LayoutBuilder]로 받아 다른 휴대폰에서도 깨지지 않게 한다.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  static const startButtonKey = Key('intro-start-button');

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  final List<Star> _stars = Star.generate();
  bool _starting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 시스템 설정에서 애니메이션을 끈 사용자는 움직임 없이 바로 보여 준다.
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
      _loop.stop();
    } else {
      if (!_entrance.isAnimating && _entrance.value == 0) _entrance.forward();
      if (!_loop.isAnimating) _loop.repeat();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _loop.dispose();
    super.dispose();
  }

  Future<void> _startGame() async {
    if (_starting) return;
    _starting = true;
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const GameScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    _starting = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1026),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _startGame,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0B1026),
                    Color(0xFF1B2A6B),
                    Color(0xFF4A2C6E)
                  ],
                  stops: [0.0, 0.6, 1.0],
                ),
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                painter: StarfieldPainter(stars: _stars, progress: _loop),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => _IntroLayout(
                  constraints: constraints,
                  entrance: _entrance,
                  loop: _loop,
                  onStart: _startGame,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroLayout extends StatelessWidget {
  const _IntroLayout({
    required this.constraints,
    required this.entrance,
    required this.loop,
    required this.onStart,
  });

  final BoxConstraints constraints;
  final AnimationController entrance;
  final AnimationController loop;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    // 기준 화면(360x800) 대비 배율. 가로·세로 중 작은 쪽을 따라 넘치지 않게 한다.
    final scale = math
        .min(
          width / GameConfig.designWidth,
          height / GameConfig.designHeight,
        )
        .clamp(0.75, 1.8);

    final titleFade = CurvedAnimation(
      parent: entrance,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    final titleScale = Tween<double>(begin: 0.85, end: 1).animate(
      CurvedAnimation(
        parent: entrance,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );
    final buttonFade = CurvedAnimation(
      parent: entrance,
      curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
    );
    final buttonSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(buttonFade);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24 * scale),
      child: Column(
        children: [
          const Spacer(flex: 3),
          FadeTransition(
            opacity: titleFade,
            child: ScaleTransition(
              scale: titleScale,
              child: _Title(scale: scale, loop: loop),
            ),
          ),
          const Spacer(flex: 4),
          FadeTransition(
            opacity: buttonFade,
            child: SlideTransition(
              position: buttonSlide,
              child: _StartButton(scale: scale, loop: loop, onPressed: onStart),
            ),
          ),
          SizedBox(height: 16 * scale),
          FadeTransition(
            opacity: buttonFade,
            child: Text(
              GameConfig.tapHint,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13 * scale,
              ),
            ),
          ),
          const Spacer(flex: 2),
          Text(
            GameConfig.versionLabel,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 11 * scale,
            ),
          ),
          SizedBox(height: 12 * scale),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.scale, required this.loop});

  final double scale;
  final Animation<double> loop;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, child) {
        // 제목이 위아래로 아주 살짝 떠다닌다.
        final float = math.sin(loop.value * math.pi * 2) * 6 * scale;
        return Transform.translate(offset: Offset(0, float), child: child);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome,
            size: 56 * scale,
            color: const Color(0xFFFFE082),
          ),
          SizedBox(height: 16 * scale),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              GameConfig.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 52 * scale,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                shadows: const [
                  Shadow(color: Color(0xFF7C4DFF), blurRadius: 24),
                  Shadow(
                      color: Color(0xFF000000),
                      blurRadius: 4,
                      offset: Offset(0, 2)),
                ],
              ),
            ),
          ),
          // 부제가 비어 있으면 그리지 않는다.
          if (GameConfig.subtitle.isNotEmpty) ...[
            SizedBox(height: 8 * scale),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                GameConfig.subtitle,
                style: TextStyle(
                  color: const Color(0xFFB3E5FC),
                  fontSize: 16 * scale,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 6,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({
    required this.scale,
    required this.loop,
    required this.onPressed,
  });

  final double scale;
  final Animation<double> loop;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, child) {
        // 시작 버튼이 숨 쉬듯 커졌다 작아진다.
        final pulse = 1 + 0.04 * math.sin(loop.value * math.pi * 4);
        return Transform.scale(scale: pulse, child: child);
      },
      child: SizedBox(
        width: 220 * scale,
        height: 56 * scale,
        child: FilledButton(
          key: IntroScreen.startButtonKey,
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFFFC107),
            foregroundColor: const Color(0xFF1B1B3A),
            shape: const StadiumBorder(),
            elevation: 6,
            shadowColor: const Color(0xFFFFC107),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              GameConfig.startLabel,
              style: TextStyle(
                fontSize: 20 * scale,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
