import 'game_data.dart';

/// 판과 판 사이에 남는 모든 것(코인, 보관함, 은신처 단계, 장착 무기, 기록).
class GameProgress {
  GameProgress({
    this.coins = 0,
    Map<String, int>? stash,
    Map<String, int>? upgrades,
    this.equippedWeapon = GameData.defaultWeapon,
    this.raidsPlayed = 0,
    this.raidsSurvived = 0,
    this.activeRaidItems,
    this.soundOn = true,
    this.soundLevel = 1,
    this.bestHaulValue = 0,
    this.fastestEscapeSeconds = 0,
  })  : stash = stash ?? {},
        upgrades = upgrades ?? {for (final k in GameData.upgradeKeys) k: 0};

  static const saveVersion = 1;

  int coins;

  /// 물건 id -> 개수
  final Map<String, int> stash;

  /// 시설 id -> 단계
  final Map<String, int> upgrades;
  String equippedWeapon;
  int raidsPlayed;
  int raidsSurvived;

  /// 최고 기록: 한 판에 가져온 물건 값의 최댓값(0이면 아직 없음).
  int bestHaulValue;

  /// 최고 기록: 가장 빨리 탈출한 초(0이면 아직 없음).
  int fastestEscapeSeconds;

  /// 탈출한 판 하나를 기록과 비교해 고친다. 새 기록이 나왔으면 true.
  bool recordEscape({required int haulValue, required int seconds}) {
    var newRecord = false;
    if (haulValue > bestHaulValue) {
      bestHaulValue = haulValue;
      newRecord = true;
    }
    if (seconds > 0 &&
        (fastestEscapeSeconds == 0 || seconds < fastestEscapeSeconds)) {
      fastestEscapeSeconds = seconds;
      newRecord = true;
    }
    return newRecord;
  }

  /// 효과음 크기 단계: 0 작게, 1 보통, 2 크게(소리가 켜져 있을 때).
  int soundLevel;

  static const soundLevelNames = ['작게', '보통', '크게'];

  /// 소리 버튼 글자: 소리 끔 / 소리 작게 / 소리 보통 / 소리 크게.
  String get soundLabel =>
      soundOn ? '소리 ${soundLevelNames[soundLevel]}' : '소리 끔';

  /// 소리 버튼 한 번: 작게 → 보통 → 크게 → 끔 → 작게.
  void cycleSound() {
    if (!soundOn) {
      soundOn = true;
      soundLevel = 0;
    } else if (soundLevel < soundLevelNames.length - 1) {
      soundLevel++;
    } else {
      soundOn = false;
    }
  }

  /// 효과음을 낼지(은신처 "소리" 버튼).
  bool soundOn;

  /// 끝나지 않은 판의 가방 물건 개수. 판 중이 아니면 null.
  /// 저장을 읽었을 때 값이 있으면 판 도중에 앱이 꺼진 것이다.
  int? activeRaidItems;

  int upgradeLevel(String key) => upgrades[key] ?? 0;

  int upgradeValue(String key) =>
      GameData.upgrades[key]!.values[upgradeLevel(key)];

  /// 다음 단계 비용. 이미 최대 단계면 -1
  int upgradeCost(String key) {
    final costs = GameData.upgrades[key]!.costs;
    final level = upgradeLevel(key);
    return level >= costs.length ? -1 : costs[level];
  }

  int get maxHp => upgradeValue('bed');
  int get bagSlots => upgradeValue('bag');

  bool isWeaponUnlocked(String id) {
    final w = GameData.weapons[id];
    if (w == null) return false;
    return upgradeLevel('workbench') >= w.unlockWorkbench;
  }

  int get stashCount => stash.values.fold(0, (a, b) => a + b);

  int get stashValue => stash.entries.fold(
        0,
        (sum, e) => sum + GameData.itemValue(e.key) * e.value,
      );

  Map<String, dynamic> toJson() => {
        'version': saveVersion,
        'coins': coins,
        'stash': stash,
        'upgrades': upgrades,
        'equipped_weapon': equippedWeapon,
        'raids_played': raidsPlayed,
        'raids_survived': raidsSurvived,
        if (activeRaidItems != null) 'active_raid_items': activeRaidItems,
        'sound_on': soundOn,
        'sound_level': soundLevel,
        'best_haul_value': bestHaulValue,
        'fastest_escape_seconds': fastestEscapeSeconds,
      };

  /// 저장 파일을 읽는다. 이상한 값은 버리고 기본값으로 채운다.
  factory GameProgress.fromJson(Map<String, dynamic> data) {
    int asInt(Object? v) => v is num ? v.toInt() : 0;

    final p = GameProgress(coins: asInt(data['coins']).clamp(0, 1 << 30));
    final savedStash = data['stash'];
    if (savedStash is Map) {
      for (final e in savedStash.entries) {
        final id = e.key.toString();
        final n = asInt(e.value);
        if (GameData.items.containsKey(id) && n > 0) p.stash[id] = n;
      }
    }
    final savedUpgrades = data['upgrades'];
    if (savedUpgrades is Map) {
      for (final key in GameData.upgradeKeys) {
        final max = GameData.upgrades[key]!.maxLevel;
        p.upgrades[key] = asInt(savedUpgrades[key]).clamp(0, max);
      }
    }
    final weapon =
        data['equipped_weapon']?.toString() ?? GameData.defaultWeapon;
    p.equippedWeapon =
        p.isWeaponUnlocked(weapon) ? weapon : GameData.defaultWeapon;
    p.raidsPlayed = asInt(data['raids_played']).clamp(0, 1 << 30);
    p.raidsSurvived = asInt(data['raids_survived']).clamp(0, 1 << 30);
    p.soundOn = data['sound_on'] != false;
    // 12/22에 더한 칸. 옛 저장에는 없으므로 보통(1)으로 읽힌다.
    final level = data['sound_level'];
    p.soundLevel = level is num ? level.toInt().clamp(0, 2) : 1;
    // 12/20에 더한 칸. 옛 저장에는 없으므로 0(기록 없음)으로 읽힌다.
    p.bestHaulValue = asInt(data['best_haul_value']).clamp(0, 1 << 30);
    p.fastestEscapeSeconds =
        asInt(data['fastest_escape_seconds']).clamp(0, 24 * 3600);
    final activeItems = data['active_raid_items'];
    if (activeItems is num) {
      p.activeRaidItems = asInt(activeItems).clamp(0, 1 << 30);
    }
    return p;
  }
}
