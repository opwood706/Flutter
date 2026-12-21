import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// 첫 맵 "버려진 강변 마을". Godot 판 raid.gd 의 숫자를 그대로 옮겼다.
class MapData {
  MapData._();

  static final size = Vector2(3200, 2200);
  static final playerStart = Vector2(150, 1100);
  static const interactRange = 70.0;
  static const extractRadius = 90.0;

  static final extracts = [Vector2(3050, 150), Vector2(3050, 2050)];

  static const buildings = [
    Rect.fromLTWH(300, 300, 420, 300),
    Rect.fromLTWH(900, 250, 360, 260),
    Rect.fromLTWH(1500, 300, 500, 300),
    Rect.fromLTWH(2300, 250, 520, 380),
    Rect.fromLTWH(350, 900, 300, 420),
    Rect.fromLTWH(1000, 850, 380, 300),
    Rect.fromLTWH(1700, 900, 300, 300),
    Rect.fromLTWH(2300, 1000, 450, 300),
    Rect.fromLTWH(400, 1600, 500, 300),
    Rect.fromLTWH(1200, 1550, 420, 360),
    Rect.fromLTWH(2000, 1600, 380, 320),
  ];

  /// 길(장식). 충돌 없음.
  static const roads = [
    Rect.fromLTWH(0, 690, 3200, 120),
    Rect.fromLTWH(0, 1390, 3200, 120),
    Rect.fromLTWH(820, 0, 110, 2200),
    Rect.fromLTWH(2120, 0, 110, 2200),
  ];

  /// (위치, 귀한 상자인지)
  static final crates = <(Vector2, bool)>[
    (Vector2(760, 400), false),
    (Vector2(250, 650), false),
    (Vector2(1300, 560), false),
    (Vector2(1450, 650), false),
    (Vector2(2100, 450), false),
    (Vector2(2250, 700), false),
    (Vector2(2880, 500), false),
    (Vector2(2480, 700), true),
    (Vector2(2560, 700), true),
    (Vector2(2640, 700), true),
    (Vector2(700, 1000), false),
    (Vector2(900, 1250), false),
    (Vector2(1420, 900), false),
    (Vector2(1650, 1250), false),
    (Vector2(2100, 1100), false),
    (Vector2(2800, 1350), false),
    (Vector2(300, 1450), false),
    (Vector2(950, 1500), false),
    (Vector2(1100, 2000), false),
    (Vector2(1700, 1700), false),
    (Vector2(2500, 1700), false),
    (Vector2(2700, 2000), false),
  ];

  /// (적 종류, 위치)
  static final enemySpawns = <(String, Vector2)>[
    ('rat', Vector2(1200, 750)),
    ('rat', Vector2(600, 760)),
    ('rat', Vector2(2000, 760)),
    ('rat', Vector2(1500, 1400)),
    ('rat', Vector2(800, 1450)),
    ('rat', Vector2(2200, 1450)),
    ('rat', Vector2(2800, 1600)),
    ('rat', Vector2(1800, 2050)),
    ('magpie', Vector2(1350, 200)),
    ('magpie', Vector2(2950, 900)),
    ('magpie', Vector2(300, 2050)),
    ('magpie', Vector2(2600, 1450)),
    ('hound', Vector2(2560, 780)),
  ];

  /// 판마다 적 자리를 조금씩 바꾸려고 쓰는 빈 자리(길과 빈터).
  static final spareEnemySpots = [
    Vector2(1400, 750),
    Vector2(2600, 760),
    Vector2(870, 1100),
    Vector2(2170, 500),
    Vector2(2170, 2080),
    Vector2(1650, 1450),
    Vector2(870, 1950),
    Vector2(2900, 1200),
    Vector2(1800, 230),
  ];

  /// 이번 판의 적 배치. 경비대장은 늘 창고 앞에 두고,
  /// 나머지는 반쯤 확률로 남는 빈 자리 하나로 옮긴다(같은 자리 두 번은 안 씀).
  static List<(String, Vector2)> rollEnemySpawns(Random rng) {
    final spares = List.of(spareEnemySpots)..shuffle(rng);
    return [
      for (final (kind, pos) in enemySpawns)
        if (kind != 'hound' && spares.isNotEmpty && rng.nextBool())
          (kind, spares.removeLast().clone())
        else
          (kind, pos.clone()),
    ];
  }
}
