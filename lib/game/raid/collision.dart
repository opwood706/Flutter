import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'map_data.dart';

/// 물리 엔진 없이 쓰는 간단한 충돌 계산(원과 사각형 벽, 시야 선).
class Collision {
  Collision._();

  /// 원(center, r)을 건물 밖, 맵 안으로 밀어낸다. center 를 직접 고친다.
  static void pushOutOfWalls(Vector2 center, double r) {
    for (final rect in MapData.buildings) {
      _pushOutOfRect(center, r, rect);
    }
    center.x = center.x.clamp(r, MapData.size.x - r);
    center.y = center.y.clamp(r, MapData.size.y - r);
  }

  static void _pushOutOfRect(Vector2 c, double r, Rect rect) {
    final nx = c.x.clamp(rect.left, rect.right);
    final ny = c.y.clamp(rect.top, rect.bottom);
    final dx = c.x - nx;
    final dy = c.y - ny;
    final d2 = dx * dx + dy * dy;
    if (d2 >= r * r) return;
    if (d2 > 0.000001) {
      final d = sqrt(d2);
      final push = r - d;
      c.x += dx / d * push;
      c.y += dy / d * push;
      return;
    }
    // 중심이 사각형 안: 가장 가까운 변으로 내보낸다.
    final left = c.x - rect.left;
    final right = rect.right - c.x;
    final top = c.y - rect.top;
    final bottom = rect.bottom - c.y;
    final m = [left, right, top, bottom].reduce(min);
    if (m == left) {
      c.x = rect.left - r;
    } else if (m == right) {
      c.x = rect.right + r;
    } else if (m == top) {
      c.y = rect.top - r;
    } else {
      c.y = rect.bottom + r;
    }
  }

  /// 두 원이 겹치면 a 를 b 바깥으로 밀어낸다.
  static void pushApart(Vector2 a, double ra, Vector2 b, double rb) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    final minDist = ra + rb;
    final d2 = dx * dx + dy * dy;
    if (d2 >= minDist * minDist) return;
    if (d2 < 0.000001) {
      a.x += minDist;
      return;
    }
    final d = sqrt(d2);
    final push = minDist - d;
    a.x += dx / d * push;
    a.y += dy / d * push;
  }

  /// 점(반지름 r)이 벽 안이거나 맵 밖이면 true.
  static bool hitsWall(Vector2 p, double r) {
    if (p.x < 0 || p.y < 0 || p.x > MapData.size.x || p.y > MapData.size.y) {
      return true;
    }
    for (final rect in MapData.buildings) {
      if (rect.inflate(r).contains(Offset(p.x, p.y))) return true;
    }
    return false;
  }

  /// a 에서 b 까지 벽에 막히지 않으면 true.
  static bool lineOfSight(Vector2 a, Vector2 b) {
    for (final rect in MapData.buildings) {
      if (segmentHitsRect(a, b, rect)) return false;
    }
    return true;
  }

  /// 선분 a-b 가 사각형과 겹치는지(Liang–Barsky).
  static bool segmentHitsRect(Vector2 a, Vector2 b, Rect r) {
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    var t0 = 0.0;
    var t1 = 1.0;
    final p = [-dx, dx, -dy, dy];
    final q = [a.x - r.left, r.right - a.x, a.y - r.top, r.bottom - a.y];
    for (var i = 0; i < 4; i++) {
      if (p[i] == 0) {
        if (q[i] < 0) return false;
      } else {
        final t = q[i] / p[i];
        if (p[i] < 0) {
          if (t > t1) return false;
          if (t > t0) t0 = t;
        } else {
          if (t < t0) return false;
          if (t < t1) t1 = t;
        }
      }
    }
    return true;
  }

  /// 선분 a-b 와 원(c, r)이 닿는지.
  static bool segmentHitsCircle(Vector2 a, Vector2 b, Vector2 c, double r) {
    final abx = b.x - a.x;
    final aby = b.y - a.y;
    final len2 = abx * abx + aby * aby;
    var t = 0.0;
    if (len2 > 0) {
      t = (((c.x - a.x) * abx + (c.y - a.y) * aby) / len2).clamp(0.0, 1.0);
    }
    final px = a.x + abx * t - c.x;
    final py = a.y + aby * t - c.y;
    return px * px + py * py <= r * r;
  }
}
