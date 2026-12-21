import 'dart:math';
import 'dart:ui';

import 'draw_utils.dart';

/// 주인공 강아지 탐험대원. 코드로 그리지만 빛을 왼쪽 위에서 받는 것처럼
/// 둥근 면마다 밝은 곳·어두운 곳을 넣고 얇은 외곽선을 둘러 입체감을 낸다.
///
/// 털색: 등과 정수리는 짙은 갈색, 얼굴·다리·배는 황갈색, 큰 세운 귀 안쪽은 분홍.
/// 화면에서 오른쪽을 보면 얼굴이 오른쪽으로, 위를 보면 뒤통수가 보인다.
class DogSprite {
  DogSprite._();

  static const tan = Color(0xFFD9955A);
  static const tanDark = Color(0xFFA9683A);
  static const tanLight = Color(0xFFF2C28C);
  static const coat = Color(0xFF3B2C25);
  static const coatLight = Color(0xFF6E5444);
  static const earInner = Color(0xFFE9A3A0);
  static const eye = Color(0xFF26180F);
  static const nose = Color(0xFF1C1513);
  static const tongue = Color(0xFFE5687A);
  static const outline = Color(0xCC1A120E);

  /// 둥근 면 하나: 왼쪽 위가 밝고 오른쪽 아래가 어두운 방사형 그러데이션.
  static Paint _shaded(Rect r, Color base, Color light, Color dark) => Paint()
    ..shader = Gradient.radial(
      Offset(r.left + r.width * 0.35, r.top + r.height * 0.3),
      max(r.width, r.height) * 0.75,
      [light, base, dark],
      const [0.0, 0.55, 1.0],
    );

  static void _oval(Canvas c, Rect r, Color base, Color light, Color dark) {
    c.drawOval(r, _shaded(r, base, light, dark));
    c.drawOval(r, stroke(outline, 1.2));
  }

  /// [facing] 바라보는 방향(길이 1), [walkPhase] 걷기 박자(라디안),
  /// [walkAmount] 0~1, [tailTime] 꼬리 흔들기 시간, [tint] 맞음·회복 등 덧칠 색.
  static void draw(
    Canvas canvas, {
    required double fx,
    required double fy,
    double walkPhase = 0,
    double walkAmount = 0,
    double tailTime = 0,
    bool alive = true,
    bool showGun = true,
    Color? tint,
  }) {
    final s = fx >= 0 ? 1.0 : -1.0; // 얼굴이 향하는 쪽
    final back = fy < -0.6; // 위를 보면 뒤통수
    const bounds = Rect.fromLTWH(-40, -50, 80, 80);
    canvas.saveLayer(bounds, Paint());

    final step = sin(walkPhase) * 2.5 * walkAmount;
    final wag = alive ? sin(tailTime * 1.6) * 0.5 : 0.0;

    // 꼬리(몸 뒤): 위로 말린 짙은 꼬리, 끝만 황갈색.
    // 뒷모습일 때는 꼬리가 몸 아래(화면 앞쪽)로 나온다.
    final tailBase = back ? const Offset(0, 9) : Offset(-s * 12, 2);
    final tailTip = back
        ? Offset(6 * wag, 22)
        : Offset(-s * (21 + 3 * wag), -11 - 4 * wag.abs());
    final tailMid = back ? Offset(-4 * wag, 18) : Offset(-s * 22, 4);
    final tail = Path()
      ..moveTo(tailBase.dx, tailBase.dy)
      ..quadraticBezierTo(tailMid.dx, tailMid.dy, tailTip.dx, tailTip.dy);
    canvas.drawPath(tail, stroke(outline, 6.4)..strokeCap = StrokeCap.round);
    canvas.drawPath(tail, stroke(coat, 4.5)..strokeCap = StrokeCap.round);
    canvas.drawCircle(tailTip, 2.4, fill(tan));

    // 뒷다리
    _oval(
        canvas,
        Rect.fromCenter(center: Offset(-s * 8, 12 - step), width: 7, height: 9),
        tan,
        tanLight,
        tanDark);
    _oval(
        canvas,
        Rect.fromCenter(center: Offset(-s * 2, 13 + step), width: 7, height: 9),
        tan,
        tanLight,
        tanDark);

    // 몸: 황갈색 배 위에 짙은 등털
    _oval(
        canvas,
        Rect.fromCenter(center: const Offset(0, 5), width: 30, height: 20),
        tan,
        tanLight,
        tanDark);
    final saddle =
        Rect.fromCenter(center: const Offset(0, 1), width: 27, height: 15);
    canvas.drawOval(
        saddle, _shaded(saddle, coat, coatLight, const Color(0xFF1F1714)));

    // 앞다리
    _oval(
        canvas,
        Rect.fromCenter(center: Offset(s * 6, 13 + step), width: 7, height: 9),
        tan,
        tanLight,
        tanDark);
    _oval(
        canvas,
        Rect.fromCenter(center: Offset(s * 12, 12 - step), width: 7, height: 9),
        tan,
        tanLight,
        tanDark);

    // 도토리 총(위를 볼 때는 머리 뒤로 가려지게 먼저 그린다)
    void gun() {
      if (!alive || !showGun) return;
      // 앞발 높이에서 바라보는 쪽으로 든다.
      final from = Offset(s * 5 + fx * 4, 6 + fy * 4);
      final to = Offset(s * 5 + fx * 24, 6 + fy * 24);
      canvas.drawLine(
          from, to, stroke(outline, 7)..strokeCap = StrokeCap.round);
      canvas.drawLine(from, to,
          stroke(const Color(0xFF8A5A2B), 5)..strokeCap = StrokeCap.round);
      canvas.drawCircle(to, 3.6, fill(const Color(0xFFC58A3E)));
      canvas.drawCircle(
          to - Offset(fx, fy) * 2.5, 2.6, fill(const Color(0xFF6B4423)));
    }

    if (back) gun();

    // 머리
    final hx = back ? 0.0 : s * 7;
    const hy = -11.0;
    final ear = alive ? sin(tailTime * 0.9) * 0.08 : 0.4;
    for (final side in [-1.0, 1.0]) {
      final bx = hx + side * 6.5;
      final tip =
          Offset(hx + side * (12 + 3 * ear), hy - 23 + (side > 0 ? 0 : 1));
      final outer = Path()
        ..moveTo(bx - 4.5, hy - 5)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(bx + 4.5, hy - 6)
        ..close();
      canvas.drawPath(outer, fill(coat));
      canvas.drawPath(
          outer, stroke(outline, 1.2)..strokeJoin = StrokeJoin.round);
      if (!back) {
        final inner = Path()
          ..moveTo(bx - 2.2, hy - 7)
          ..lineTo(Offset.lerp(Offset(bx, hy - 7), tip, 0.8)!.dx,
              Offset.lerp(Offset(bx, hy - 7), tip, 0.8)!.dy)
          ..lineTo(bx + 2.2, hy - 7.5)
          ..close();
        canvas.drawPath(inner, fill(earInner));
      }
    }
    final head = Rect.fromCircle(center: Offset(hx, hy), radius: 11.5);
    _oval(canvas, head, back ? coat : tan, back ? coatLight : tanLight,
        back ? const Color(0xFF1F1714) : tanDark);
    if (!back) {
      // 정수리 짙은 털
      canvas.save();
      canvas.clipPath(Path()..addOval(head));
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(hx - s * 2, hy - 11.5), width: 20, height: 10),
        fill(coat),
      );
      canvas.restore();
      // 주둥이·코
      final muzzle = Rect.fromCenter(
          center: Offset(hx + s * 5.5, hy + 4.5), width: 11, height: 8);
      _oval(canvas, muzzle, tanLight, const Color(0xFFFFE2BF), tan);
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(hx + s * 9.2, hy + 2.6), width: 5, height: 3.8),
        fill(nose),
      );
      canvas.drawCircle(
          Offset(hx + s * 8.6, hy + 1.8), 0.9, fill(const Color(0x99FFFFFF)));
      // 웃는 입과 혀(걸을 때 혀가 나온다)
      if (alive) {
        final mouth = Path()
          ..moveTo(hx + s * 3, hy + 6.5)
          ..quadraticBezierTo(hx + s * 6, hy + 9, hx + s * 9, hy + 6);
        canvas.drawPath(mouth, stroke(nose, 1.1));
        if (walkAmount > 0.3) {
          canvas.drawOval(
            Rect.fromCenter(
                center: Offset(hx + s * 6, hy + 9), width: 4, height: 4),
            fill(tongue),
          );
        }
      }
      // 눈: 큰 검은 눈에 하얀 반짝임
      for (final ex in [hx - s * 2, hx + s * 4.5]) {
        final e = Offset(ex, hy - 0.5);
        if (alive) {
          canvas.drawCircle(e, 3.2, fill(eye));
          canvas.drawCircle(
              e + const Offset(-1, -1.1), 1.2, fill(const Color(0xFFFFFFFF)));
          canvas.drawCircle(
              e + const Offset(0.9, 1), 0.5, fill(const Color(0x99FFFFFF)));
        } else {
          canvas.drawLine(
              e - const Offset(2, 0), e + const Offset(2, 0), stroke(eye, 1.4));
        }
      }
    }

    if (!back) gun();

    // 맞음·회복·구르기 덧칠: 그린 부분에만 색을 얹는다.
    if (tint != null) {
      canvas.drawRect(
          bounds,
          Paint()
            ..color = tint
            ..blendMode = BlendMode.srcATop);
    }
    canvas.restore();
  }
}
