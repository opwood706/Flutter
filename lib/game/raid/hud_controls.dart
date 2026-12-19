import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/game_data.dart';
import 'draw_utils.dart';

/// 떠 있는 가상 스틱. region 안에서 시작한 손가락 하나만 따라간다(멀티터치).
/// 좌표는 모두 HUD 가상 화면 좌표(세로 720 기준)다.
class TouchStick {
  TouchStick({this.deadzone = 0});

  /// 반지름 대비 이 비율 안쪽은 0으로 본다. 그 바깥은 0~1로 다시 늘린다.
  final double deadzone;
  Rect region = Rect.zero;
  List<Rect> exclude = [];
  Vector2 restPos = Vector2.zero();
  final double radius = GameData.stickRadius;
  int finger = -1;
  final Vector2 basePos = Vector2.zero();
  final Vector2 knob = Vector2.zero();
  final Vector2 value = Vector2.zero();

  bool tryGrab(int pointer, Vector2 p) {
    if (finger != -1 || !region.contains(Offset(p.x, p.y))) return false;
    for (final r in exclude) {
      if (r.contains(Offset(p.x, p.y))) return false;
    }
    finger = pointer;
    basePos.setFrom(p);
    move(pointer, p);
    return true;
  }

  void move(int pointer, Vector2 p) {
    if (pointer != finger) return;
    final offset = p - basePos;
    if (offset.length > radius) offset.scaleTo(radius);
    knob.setFrom(offset);
    final t = offset.length / radius;
    if (t <= deadzone) {
      value.setZero();
    } else {
      value.setFrom(offset.normalized() * ((t - deadzone) / (1 - deadzone)));
    }
  }

  void release(int pointer) {
    if (pointer != finger) return;
    finger = -1;
    knob.setZero();
    value.setZero();
  }

  void render(Canvas canvas) {
    final c = finger != -1 ? basePos : restPos;
    final center = Offset(c.x, c.y);
    canvas.drawCircle(center, radius, fill(const Color(0x1AFFFFFF)));
    canvas.drawCircle(center, radius, stroke(const Color(0x59FFFFFF), 3));
    canvas.drawCircle(
      center + Offset(knob.x, knob.y),
      radius * 0.4,
      fill(const Color(0x73FFFFFF)),
    );
  }
}

/// 동그란 화면 버튼(멀티터치).
class TouchButton {
  TouchButton(this.label, this.onPressed);

  String label;
  final void Function() onPressed;
  Vector2 center = Vector2.zero();
  final double radius = GameData.buttonRadius;
  int finger = -1;
  bool visible = true;
  double opacity = 1;

  Rect get rect =>
      Rect.fromCircle(center: Offset(center.x, center.y), radius: radius);

  bool tryPress(int pointer, Vector2 p) {
    if (!visible || finger != -1 || p.distanceTo(center) > radius) return false;
    finger = pointer;
    onPressed();
    return true;
  }

  void release(int pointer) {
    if (pointer == finger) finger = -1;
  }

  void render(Canvas canvas) {
    if (!visible) return;
    final o = Offset(center.x, center.y);
    final a = opacity;
    canvas.drawCircle(
      o,
      radius,
      fill(Color.fromRGBO(255, 255, 255, (finger != -1 ? 0.32 : 0.15) * a)),
    );
    canvas.drawCircle(
        o, radius, stroke(Color.fromRGBO(255, 255, 255, 0.5 * a), 3));
    drawText(canvas, label, center, 20, Color.fromRGBO(255, 255, 255, a));
  }
}

/// 가장 가까운 탈출구가 화면 밖에 있을 때 화면 가장자리에 방향 화살표와 거리를 그린다.
class ExtractArrow {
  static const margin = 56.0;
  static const arrowSize = 22.0;
  static const pixelsPerMeter = 32.0;

  bool active = false;
  final Vector2 _pos = Vector2.zero();
  final Vector2 _dir = Vector2(1, 0);
  double _distance = 0;

  /// screenPos: 탈출구의 HUD 좌표, screenSize: HUD 가상 화면 크기, dist: 실제 거리
  void setTarget(Vector2 screenPos, Vector2 screenSize, double dist) {
    _distance = dist;
    final inner = Rect.fromLTWH(
      margin,
      margin,
      screenSize.x - margin * 2,
      screenSize.y - margin * 2,
    );
    active = !inner.contains(Offset(screenPos.x, screenPos.y));
    if (!active) return;
    final c = screenSize / 2;
    final d = screenPos - c;
    if (d.length < 1) d.setValues(1, 0);
    _dir.setFrom(d.normalized());
    final half = c - Vector2.all(margin);
    final tx = _dir.x.abs() < 0.0001 ? double.infinity : half.x / _dir.x.abs();
    final ty = _dir.y.abs() < 0.0001 ? double.infinity : half.y / _dir.y.abs();
    _pos.setFrom(c + _dir * min(tx, ty));
  }

  void render(Canvas canvas) {
    if (!active) return;
    const color = Color(0xE673FF99);
    final side = Vector2(_dir.y, -_dir.x);
    final tip = _pos + _dir * arrowSize;
    final back = _pos - _dir * (arrowSize * 0.6);
    final a = back + side * (arrowSize * 0.8);
    final b = back - side * (arrowSize * 0.8);
    final path = Path()
      ..moveTo(tip.x, tip.y)
      ..lineTo(a.x, a.y)
      ..lineTo(b.x, b.y)
      ..close();
    canvas.drawPath(path, fill(color));
    final label = _pos - _dir * (arrowSize + 22);
    drawText(canvas, '탈출 ${(_distance / pixelsPerMeter).floor()}m', label, 18,
        color);
  }
}
