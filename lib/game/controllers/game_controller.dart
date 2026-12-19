import 'package:flutter/foundation.dart';

import '../models/game_data.dart';
import '../models/game_progress.dart';
import '../models/raid_result.dart';
import '../services/save_service.dart';
import '../services/sound_service.dart';

enum GameScreen { loading, hideout, raid }

/// 은신처와 판 사이의 흐름, 진행 상황 저장을 맡는다.
class GameController extends ChangeNotifier {
  GameController({SaveService? service}) : _service = service ?? SaveService();

  final SaveService _service;

  GameProgress _progress = GameProgress();
  GameScreen _screen = GameScreen.loading;
  RaidResult? _lastResult;
  String _message = '';

  GameProgress get progress => _progress;
  GameScreen get screen => _screen;
  RaidResult? get lastResult => _lastResult;
  String get message => _message;

  Future<void> initialize() async {
    _progress = await _service.load();
    GameSounds.enabled = _progress.soundOn;
    final lost = _progress.activeRaidItems;
    if (lost != null) {
      // 지난번 판 도중에 앱이 꺼졌다. 탐험 포기처럼 실패한 판으로 마무리한다.
      finishRaid(RaidResult(
        survived: false,
        reason: '탐험 도중 앱이 꺼짐',
        items: const [],
        kills: 0,
        seconds: 0,
        lost: lost,
      ));
      return;
    }
    _screen = GameScreen.hideout;
    notifyListeners();
  }

  void _saveAndNotify() {
    _service.save(_progress);
    notifyListeners();
  }

  void sellAll() {
    final total = _progress.stashValue;
    _progress.coins += total;
    _progress.stash.clear();
    _message = '$total코인을 벌었어요.';
    _saveAndNotify();
  }

  void tryUpgrade(String key) {
    final cost = _progress.upgradeCost(key);
    if (cost < 0) return;
    if (_progress.coins < cost) {
      _message = '코인이 모자라요.';
      notifyListeners();
      return;
    }
    _progress.coins -= cost;
    _progress.upgrades[key] = _progress.upgradeLevel(key) + 1;
    _message = '${GameData.upgrades[key]!.name}을(를) 올렸어요.';
    _saveAndNotify();
  }

  void equipWeapon(String id) {
    if (!_progress.isWeaponUnlocked(id)) return;
    _progress.equippedWeapon = id;
    _message = '${GameData.weapons[id]!.name}을(를) 장착했어요.';
    _saveAndNotify();
  }

  void resetSave() {
    _progress = GameProgress();
    _lastResult = null;
    _message = '처음부터 다시 시작해요.';
    _saveAndNotify();
  }

  /// 효과음을 켜고 끈다.
  void toggleSound() {
    _progress.soundOn = !_progress.soundOn;
    GameSounds.enabled = _progress.soundOn;
    _message = _progress.soundOn ? '소리를 켰어요.' : '소리를 껐어요.';
    _saveAndNotify();
  }

  void startRaid() {
    _message = '';
    _screen = GameScreen.raid;
    _progress.activeRaidItems = 0;
    _saveAndNotify();
  }

  /// 판 도중 가방 물건 수가 바뀌면 부른다. 앱이 꺼져도 몇 개를 잃었는지 알 수 있게 적어 둔다.
  void updateRaidItems(int count) {
    if (_progress.activeRaidItems == null) return;
    _progress.activeRaidItems = count;
    _service.save(_progress);
  }

  /// 판이 끝나면 부른다. 결과를 반영하고 은신처로 돌아간다.
  void finishRaid(RaidResult result) {
    _progress.activeRaidItems = null;
    _progress.raidsPlayed += 1;
    if (result.survived) {
      _progress.raidsSurvived += 1;
      for (final id in result.items) {
        _progress.stash[id] = (_progress.stash[id] ?? 0) + 1;
      }
    }
    _lastResult = result;
    _screen = GameScreen.hideout;
    _saveAndNotify();
  }

  /// 은신처 위쪽 첫 줄. 판을 한 적이 없으면 게임 설명.
  String get resultText {
    final r = _lastResult;
    if (r == null) {
      return '상자를 뒤져 물건을 모으고, 초록 원에서 탈출하면 물건을 가져올 수 있어요.';
    }
    if (r.survived) return '지난 탐험: 탈출 성공!';
    return '지난 탐험: ${r.reason}. 가방 속 물건 ${r.lost}개를 잃었어요.';
  }

  /// 지난 판 숫자 한 줄: 걸린 시간, 물리친 적, 가져온 물건과 그 값.
  String? get resultStats {
    final r = _lastResult;
    if (r == null) return null;
    final secs = r.seconds.round().clamp(0, 5999);
    final time = '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
    final parts = ['$time 걸림', '물리친 적 ${r.kills}마리'];
    if (r.survived) {
      final value = r.items.fold<int>(0, (s, id) => s + GameData.itemValue(id));
      parts.add('물건 ${r.items.length}개 $value코인');
    }
    return parts.join(' · ');
  }

  /// 지난 판에 가져온 것 중 가장 값진 물건 id. 없으면 null.
  String? get resultBestItem {
    final r = _lastResult;
    if (r == null || !r.survived || r.items.isEmpty) return null;
    return r.items.reduce(
        (a, b) => GameData.itemValue(b) > GameData.itemValue(a) ? b : a);
  }
}
