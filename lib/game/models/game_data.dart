import 'dart:math';
import 'dart:ui' show Color;

/// 게임 데이터 표. Godot 판(project/scripts/data/items.gd)을 그대로 옮겼다.
/// 숫자를 바꿀 때는 이 파일만 고치면 된다.

class ItemDef {
  const ItemDef(this.name, this.value, this.rarity);

  final String name;
  final int value;
  final int rarity;
}

class WeaponDef {
  const WeaponDef({
    required this.name,
    required this.damage,
    required this.fireInterval,
    required this.bulletSpeed,
    required this.spreadDeg,
    required this.pellets,
    required this.range,
    required this.mag,
    required this.reload,
    required this.unlockWorkbench,
  });

  final String name;
  final int damage;
  final double fireInterval;
  final double bulletSpeed;
  final double spreadDeg;
  final int pellets;
  final double range;
  final int mag;
  final double reload;

  /// 이 무기를 쓰려면 필요한 작업대 단계
  final int unlockWorkbench;

  /// 한 발에 실제로 들어가는 피해. 퍼지는 산탄은 가까이서도 80%만 맞는다고 본다.
  double get hitDamage => damage * pellets * (spreadDeg > 10 ? 0.8 : 1.0);

  /// 계속 쏠 때 초당 피해(재장전 포함). 은신처 표시와 밸런스 테스트가 함께 쓴다.
  double get sustainedDps => mag * hitDamage / (mag * fireInterval + reload);

  /// 체력 hp인 적을 쓰러뜨리는 데 걸리는 시간(첫 발은 0초, 재장전 포함).
  double timeToKill(int hp) {
    final n = (hp / hitDamage).ceil();
    return (n - 1) * fireInterval + ((n - 1) ~/ mag) * reload;
  }

  /// 사거리를 짧은 말로.
  String get rangeLabel => range >= 700
      ? '멀리'
      : range >= 420
          ? '보통'
          : '가까이';
}

enum EnemyAttack { melee, ranged }

class EnemyDef {
  const EnemyDef({
    required this.name,
    required this.hp,
    required this.speed,
    required this.radius,
    required this.damage,
    required this.attack,
    required this.attackInterval,
    required this.reach,
    required this.sight,
    required this.keepDistance,
    required this.bulletSpeed,
  });

  final String name;
  final int hp;
  final double speed;
  final double radius;
  final int damage;
  final EnemyAttack attack;
  final double attackInterval;
  final double reach;
  final double sight;
  final double keepDistance;
  final double bulletSpeed;
}

class UpgradeDef {
  const UpgradeDef(this.name, this.effect, this.values, this.costs);

  final String name;
  final String effect;

  /// values[단계] 가 그 단계의 효과 값
  final List<int> values;

  /// costs[단계] 가 다음 단계로 올리는 비용(코인)
  final List<int> costs;

  int get maxLevel => costs.length;
}

class GameData {
  GameData._();

  static const rarityNames = ['흔함', '귀함', '희귀'];
  static const rarityColors = [
    Color(0xFFD9D9D9),
    Color(0xFF73BFFF),
    Color(0xFFFFC74D),
  ];
  static const rarityWeights = [60, 30, 10];
  static const richRarityWeights = [20, 45, 35];

  static const items = <String, ItemDef>{
    'scrap': ItemDef('고철 조각', 5, 0),
    'cloth': ItemDef('헝겊', 6, 0),
    'can': ItemDef('통조림', 12, 0),
    'battery': ItemDef('건전지', 25, 1),
    'gear': ItemDef('톱니바퀴', 30, 1),
    'honey': ItemDef('꿀단지', 40, 1),
    'radio': ItemDef('고장 난 라디오', 80, 2),
    'gold_acorn': ItemDef('황금 도토리', 150, 2),
  };

  /// 판 안에서만 쓰는 소모품. 가방 칸을 차지하지 않고, 탈출해도 가져가지 않는다.
  static const healId = 'berry_juice';
  static const healName = '열매 주스';
  static const healAmount = 30;
  static const healMaxCarry = 3;
  static const healStart = 1;
  static const healCrateChance = 0.3;
  static const healRichChance = 0.6;
  static const healDropChance = 0.15;

  static const defaultWeapon = 'acorn_pistol';

  static const weapons = <String, WeaponDef>{
    'acorn_pistol': WeaponDef(
      name: '도토리 권총',
      damage: 12,
      fireInterval: 0.35,
      bulletSpeed: 700,
      spreadDeg: 3,
      pellets: 1,
      range: 520,
      mag: 12,
      reload: 1.0,
      unlockWorkbench: 0,
    ),
    'pinecone_shotgun': WeaponDef(
      name: '솔방울 산탄총',
      damage: 8,
      fireInterval: 0.8,
      bulletSpeed: 650,
      spreadDeg: 16,
      pellets: 5,
      range: 320,
      mag: 5,
      reload: 1.6,
      unlockWorkbench: 1,
    ),
    'bee_smg': WeaponDef(
      name: '꿀벌 기관단총',
      damage: 7,
      fireInterval: 0.09,
      bulletSpeed: 750,
      spreadDeg: 7,
      pellets: 1,
      range: 450,
      mag: 30,
      reload: 1.4,
      unlockWorkbench: 2,
    ),
    'needle_rifle': WeaponDef(
      name: '가시 저격총',
      damage: 50,
      fireInterval: 1.0,
      bulletSpeed: 1300,
      spreadDeg: 0.5,
      pellets: 1,
      range: 900,
      mag: 4,
      reload: 2.0,
      unlockWorkbench: 3,
    ),
  };

  static const enemies = <String, EnemyDef>{
    'rat': EnemyDef(
      name: '들쥐 약탈꾼',
      hp: 30,
      speed: 150,
      radius: 14,
      damage: 10,
      attack: EnemyAttack.melee,
      attackInterval: 0.8,
      reach: 34,
      sight: 380,
      keepDistance: 0,
      bulletSpeed: 0,
    ),
    'magpie': EnemyDef(
      name: '까치 사수',
      hp: 25,
      speed: 110,
      radius: 13,
      damage: 8,
      attack: EnemyAttack.ranged,
      attackInterval: 1.4,
      reach: 0,
      sight: 520,
      keepDistance: 260,
      bulletSpeed: 420,
    ),
    'hound': EnemyDef(
      name: '들개 경비대장',
      hp: 140,
      speed: 120,
      radius: 22,
      damage: 20,
      attack: EnemyAttack.melee,
      attackInterval: 1.0,
      reach: 44,
      sight: 420,
      keepDistance: 0,
      bulletSpeed: 0,
    ),
  };

  static const upgradeKeys = ['bag', 'bed', 'workbench'];
  static const upgrades = <String, UpgradeDef>{
    'bag': UpgradeDef('가방 공방', '가방 칸', [6, 8, 10, 12], [60, 200, 450]),
    'bed': UpgradeDef('침낭', '최대 체력', [100, 120, 140, 160], [50, 160, 380]),
    'workbench': UpgradeDef('작업대', '무기 해금 단계', [0, 1, 2, 3], [80, 260, 600]),
  };

  /// 판 설정
  static const raidSeconds = 300.0;
  static const extractSeconds = 3.0;

  /// 남은 시간이 이 초 아래로 내려가는 순간 경고한다(큰 것부터).
  static const timeWarnings = [60, 30, 10];
  static const enemyDropChance = 0.6;

  /// 적이 총알에 맞으면 이 속도(픽셀/초)로 뒤로 밀렸다가 금방 멈춘다.
  static const enemyKnockback = 240.0;

  /// 터치 조작. 갤럭시 S21 의견이 오면 이 숫자만 고친다.
  /// 크기는 HUD 가상 화면(세로 720) 기준이다.
  static const stickRadius = 90.0;
  static const buttonRadius = 46.0;

  /// 이동 스틱을 이만큼(반지름 대비) 밀기 전에는 움직이지 않는다. 살짝 닿아 미끄러지는 것을 막는다.
  static const moveDeadzone = 0.12;

  /// 조준 스틱을 이만큼 밀어야 그쪽을 보고 쏜다.
  static const aimDeadzone = 0.35;

  /// 스틱을 잡을 수 있는 영역: 화면 위에서 이 비율 아래부터, 양쪽 가장자리에서 이 비율 폭까지.
  static const stickRegionTop = 0.3;
  static const stickRegionWidth = 0.45;

  static String itemName(String id) {
    if (id == healId) return healName;
    return items[id]?.name ?? id;
  }

  static int itemValue(String id) => items[id]?.value ?? 0;

  /// 등급 비율에 따라 물건 하나를 뽑는다.
  static String rollItem(bool rich, Random rng) {
    final weights = rich ? richRarityWeights : rarityWeights;
    final total = weights.fold<int>(0, (a, b) => a + b);
    var r = rng.nextInt(total) + 1;
    var rarity = 0;
    for (var i = 0; i < weights.length; i++) {
      r -= weights[i];
      if (r <= 0) {
        rarity = i;
        break;
      }
    }
    final pool = [
      for (final e in items.entries)
        if (e.value.rarity == rarity) e.key,
    ];
    if (pool.isEmpty) return 'scrap';
    return pool[rng.nextInt(pool.length)];
  }
}
