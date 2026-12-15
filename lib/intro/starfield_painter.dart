import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 별 하나의 위치(0~1 비율), 크기, 반짝임 위상.
class Star {
  const Star({
    required this.x,
    required this.y,
    required this.radius,
    required this.phase,
    required this.speed,
  });

  final double x;
  final double y;
  final double radius;
  final double phase;
  final double speed;

  /// 시드를 고정해 실행할 때마다 같은 하늘이 나오게 한다.
  static List<Star> generate({int count = 90, int seed = 21}) {
    final random = math.Random(seed);
    return List<Star>.generate(count, (_) {
      return Star(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: 0.6 + random.nextDouble() * 1.6,
        phase: random.nextDouble() * math.pi * 2,
        speed: 0.6 + random.nextDouble() * 1.4,
      );
    });
  }
}

/// 별이 반짝이는 밤하늘 배경. 이미지 에셋 없이 코드로만 그린다.
class StarfieldPainter extends CustomPainter {
  StarfieldPainter({required this.stars, required this.progress})
      : super(repaint: progress);

  final List<Star> stars;

  /// 0~1을 반복하는 애니메이션 값.
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value * math.pi * 2;
    final paint = Paint();

    for (final star in stars) {
      final twinkle =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * star.speed + star.phase));
      // 별이 아주 천천히 아래로 흘러가 화면이 살아 있는 느낌을 준다.
      final dy = (star.y + progress.value * 0.04 * star.speed) % 1.0;
      final center = Offset(star.x * size.width, dy * size.height);
      final scale = size.shortestSide / 360;

      paint.color = Colors.white.withValues(alpha: twinkle);
      canvas.drawCircle(center, star.radius * scale, paint);

      if (star.radius > 1.8) {
        paint.color = const Color(0xFFB3E5FC).withValues(alpha: twinkle * 0.12);
        canvas.drawCircle(center, star.radius * scale * 2.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(StarfieldPainter oldDelegate) =>
      oldDelegate.stars != stars || oldDelegate.progress != progress;
}
