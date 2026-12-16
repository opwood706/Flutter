import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/painting.dart';

/// 그리기에 자주 쓰는 작은 도우미.
Color darken(Color c, double amount) =>
    Color.lerp(c, const Color(0xFF000000), amount)!.withValues(alpha: c.a);

Color lighten(Color c, double amount) =>
    Color.lerp(c, const Color(0xFFFFFFFF), amount)!.withValues(alpha: c.a);

Paint fill(Color c) => Paint()..color = c;

Paint stroke(Color c, double width) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

/// 발밑 그림자(납작한 타원).
void drawShadow(Canvas canvas, double r) {
  canvas.drawOval(
    Rect.fromCenter(center: Offset(0, r - 2), width: r * 2, height: r * 0.8),
    fill(const Color(0x40000000)),
  );
}

/// 게임 화면 글꼴. 비워 두면 기기 기본 글꼴(한글 포함)을 쓴다.
/// 나중에 게임 전용 글꼴을 넣으면 여기에 이름을 적는다.
class GameFonts {
  GameFonts._();

  static String? family;
}

final Map<String, TextPaint> _textCache = {};

/// 글씨(검은 그림자로 테두리 효과). 같은 크기·색은 다시 만들지 않는다.
TextPaint textPaint(double size, Color color) {
  final key = '${GameFonts.family}-$size-${color.toARGB32()}';
  return _textCache.putIfAbsent(
    key,
    () => TextPaint(
      style: TextStyle(
        fontFamily: GameFonts.family,
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w600,
        shadows: const [
          Shadow(color: Color(0xCC000000), blurRadius: 3),
          Shadow(color: Color(0xCC000000), offset: Offset(1, 1), blurRadius: 1),
        ],
      ),
    ),
  );
}

void drawText(
  Canvas canvas,
  String text,
  Vector2 position,
  double size,
  Color color, {
  Anchor anchor = Anchor.center,
}) {
  textPaint(size, color).render(canvas, text, position, anchor: anchor);
}
