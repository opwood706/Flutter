import 'dart:math';
import 'dart:typed_data';

import 'package:flame/components.dart';

import 'map_data.dart';

/// 적이 건물을 돌아서 쫓아오게 하는 격자 A* 길 찾기.
///
/// 맵을 [cell] 크기 칸으로 나누고, 건물을 [margin] 만큼 넓혀서 막힌 칸으로 친다.
/// 길은 칸 중심점 목록으로 나온 뒤, 벽에 닿지 않는 한 중간 점을 건너뛰어 곧게 편다.
class NavGrid {
  NavGrid._();

  static const double cell = 40;

  /// 가장 큰 적(들개 반지름 22)보다 조금 넉넉하게 건물을 넓힌다.
  static const double margin = 24;

  static final int cols = (MapData.size.x / cell).ceil();
  static final int rows = (MapData.size.y / cell).ceil();

  static final Uint8List _blocked = _build();

  static Uint8List _build() {
    final g = Uint8List(cols * rows);
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final cx = (x + 0.5) * cell;
        final cy = (y + 0.5) * cell;
        for (final r in MapData.buildings) {
          if (cx > r.left - margin &&
              cx < r.right + margin &&
              cy > r.top - margin &&
              cy < r.bottom + margin) {
            g[y * cols + x] = 1;
            break;
          }
        }
      }
    }
    return g;
  }

  static bool isBlocked(int x, int y) =>
      x < 0 || y < 0 || x >= cols || y >= rows || _blocked[y * cols + x] == 1;

  static int _cx(double v) => (v / cell).floor().clamp(0, cols - 1);
  static int _cy(double v) => (v / cell).floor().clamp(0, rows - 1);

  static Vector2 _center(int x, int y) =>
      Vector2((x + 0.5) * cell, (y + 0.5) * cell);

  /// 반지름 [r] 인 원이 a 에서 b 까지 곧게 가도 건물에 닿지 않으면 true.
  static bool clearPath(Vector2 a, Vector2 b, double r) {
    for (final rect in MapData.buildings) {
      if (_segmentHitsBox(
          a, b, rect.left - r, rect.top - r, rect.right + r, rect.bottom + r)) {
        return false;
      }
    }
    return true;
  }

  static bool _segmentHitsBox(
      Vector2 a, Vector2 b, double l, double t, double r, double btm) {
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    var t0 = 0.0;
    var t1 = 1.0;
    final p = [-dx, dx, -dy, dy];
    final q = [a.x - l, r - a.x, a.y - t, btm - a.y];
    for (var i = 0; i < 4; i++) {
      if (p[i] == 0) {
        if (q[i] < 0) return false;
      } else {
        final v = q[i] / p[i];
        if (p[i] < 0) {
          if (v > t1) return false;
          if (v > t0) t0 = v;
        } else {
          if (v < t0) return false;
          if (v < t1) t1 = v;
        }
      }
    }
    return true;
  }

  /// 막힌 칸이면 가장 가까운 열린 칸을 찾는다(없으면 null).
  static (int, int)? _nearestOpen(int x, int y) {
    if (!isBlocked(x, y)) return (x, y);
    for (var d = 1; d < 8; d++) {
      for (var oy = -d; oy <= d; oy++) {
        for (var ox = -d; ox <= d; ox++) {
          if (max(ox.abs(), oy.abs()) != d) continue;
          if (!isBlocked(x + ox, y + oy)) return (x + ox, y + oy);
        }
      }
    }
    return null;
  }

  /// from 에서 to 까지 갈 길(지나갈 점 목록, 마지막은 to). 길이 없으면 null.
  /// 반지름 [r] 은 길을 곧게 펼 때 쓴다.
  static List<Vector2>? findPath(Vector2 from, Vector2 to, {double r = 16}) {
    if (clearPath(from, to, r)) return [to.clone()];
    final s = _nearestOpen(_cx(from.x), _cy(from.y));
    final g = _nearestOpen(_cx(to.x), _cy(to.y));
    if (s == null || g == null) return null;
    final start = s.$2 * cols + s.$1;
    final goal = g.$2 * cols + g.$1;

    final n = cols * rows;
    final gScore = Float64List(n)..fillRange(0, n, double.infinity);
    final came = Int32List(n)..fillRange(0, n, -1);
    final closed = Uint8List(n);
    final heap = _Heap();
    gScore[start] = 0;
    heap.push(start, _h(s.$1, s.$2, g.$1, g.$2));

    var found = false;
    while (heap.isNotEmpty) {
      final cur = heap.pop();
      if (closed[cur] == 1) continue;
      if (cur == goal) {
        found = true;
        break;
      }
      closed[cur] = 1;
      final cx = cur % cols;
      final cy = cur ~/ cols;
      for (var oy = -1; oy <= 1; oy++) {
        for (var ox = -1; ox <= 1; ox++) {
          if (ox == 0 && oy == 0) continue;
          final nx = cx + ox;
          final ny = cy + oy;
          if (isBlocked(nx, ny)) continue;
          // 대각선은 두 옆 칸이 다 열려 있을 때만(모서리 깎기 금지).
          if (ox != 0 &&
              oy != 0 &&
              (isBlocked(cx + ox, cy) || isBlocked(cx, cy + oy))) {
            continue;
          }
          final ni = ny * cols + nx;
          if (closed[ni] == 1) continue;
          final cost = gScore[cur] + (ox != 0 && oy != 0 ? sqrt2 : 1);
          if (cost < gScore[ni]) {
            gScore[ni] = cost;
            came[ni] = cur;
            heap.push(ni, cost + _h(nx, ny, g.$1, g.$2));
          }
        }
      }
    }
    if (!found) return null;

    final cells = <int>[];
    for (var c = goal; c != -1; c = came[c]) {
      cells.add(c);
    }
    final raw = <Vector2>[
      for (final c in cells.reversed) _center(c % cols, c ~/ cols),
    ];
    raw.add(to.clone());

    // 곧게 펴기: 지금 점에서 벽에 안 닿고 갈 수 있는 가장 먼 점으로 건너뛴다.
    final out = <Vector2>[];
    var anchor = from;
    var i = 0;
    while (i < raw.length) {
      var j = raw.length - 1;
      while (j > i && !clearPath(anchor, raw[j], r)) {
        j--;
      }
      out.add(raw[j]);
      anchor = raw[j];
      i = j + 1;
    }
    return out;
  }

  static double _h(int ax, int ay, int bx, int by) {
    final dx = (ax - bx).abs().toDouble();
    final dy = (ay - by).abs().toDouble();
    return (dx + dy) + (sqrt2 - 2) * min(dx, dy);
  }
}

/// 작은 최소 힙(칸 번호, 우선값).
class _Heap {
  final List<int> _ids = [];
  final List<double> _keys = [];

  bool get isNotEmpty => _ids.isNotEmpty;

  void push(int id, double key) {
    _ids.add(id);
    _keys.add(key);
    var i = _ids.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (_keys[p] <= _keys[i]) break;
      _swap(i, p);
      i = p;
    }
  }

  int pop() {
    final top = _ids.first;
    final lastId = _ids.removeLast();
    final lastKey = _keys.removeLast();
    if (_ids.isNotEmpty) {
      _ids[0] = lastId;
      _keys[0] = lastKey;
      var i = 0;
      while (true) {
        final l = i * 2 + 1;
        final r = l + 1;
        var m = i;
        if (l < _ids.length && _keys[l] < _keys[m]) m = l;
        if (r < _ids.length && _keys[r] < _keys[m]) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }

  void _swap(int a, int b) {
    final ti = _ids[a];
    _ids[a] = _ids[b];
    _ids[b] = ti;
    final tk = _keys[a];
    _keys[a] = _keys[b];
    _keys[b] = tk;
  }
}
