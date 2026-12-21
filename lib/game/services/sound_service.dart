import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

/// 효과음. 소리 파일은 tools/make_sounds.py 로 직접 만든 것(assets/audio/).
///
/// 소리는 없어도 게임이 돌아가야 하므로 모든 오류를 삼킨다.
/// [enabled] 가 false 면 아무 소리도 내지 않는다(은신처 "소리" 버튼, 테스트).
class GameSounds {
  GameSounds._();

  static const shoot = 'shoot.wav';
  static const enemyShoot = 'enemy-shoot.wav';
  static const hit = 'hit.wav';
  static const hurt = 'hurt.wav';
  static const enemyDown = 'enemy-down.wav';
  static const pickup = 'pickup.wav';
  static const heal = 'heal.wav';
  static const reload = 'reload.wav';
  static const dodge = 'dodge.wav';
  static const extract = 'extract.wav';
  static const fail = 'fail.wav';
  static const warning = 'warning.wav';

  static const all = [
    shoot,
    enemyShoot,
    hit,
    hurt,
    enemyDown,
    pickup,
    heal,
    reload,
    dodge,
    extract,
    fail,
    warning,
  ];

  /// 소리를 낼지. 은신처 설정이 바꾼다.
  static bool enabled = true;

  /// 크기 단계별 배율(작게·보통·크게). 효과음마다 정한 크기에 곱한다.
  static const levelScales = [0.5, 1.0, 1.35];

  /// 지금 배율. 은신처 설정이 바꾼다.
  static double volumeScale = 1.0;

  /// 실제로 쓸 크기(1을 넘지 않게).
  static double scaled(double volume) => (volume * volumeScale).clamp(0.0, 1.0);

  /// 테스트처럼 소리 장치가 없는 곳에서는 true 로 두어 아예 부르지 않는다.
  static bool disabledForTests = false;

  static bool _loading = false;
  static bool _ready = false;
  static AudioPool? _shootPool;
  static AudioPool? _enemyShootPool;

  /// 판이 시작될 때 한 번 부른다(이미 불렀으면 아무것도 안 함).
  static Future<void> preload() async {
    if (disabledForTests || _ready || _loading) return;
    _loading = true;
    try {
      await FlameAudio.audioCache.loadAll(all);
      // 자주 나는 총소리는 미리 플레이어를 만들어 두고 돌려 쓴다.
      _shootPool = await FlameAudio.createPool(shoot, maxPlayers: 4);
      _enemyShootPool = await FlameAudio.createPool(enemyShoot, maxPlayers: 3);
      _ready = true;
    } catch (e) {
      debugPrint('효과음을 불러오지 못했어요(소리 없이 계속): $e');
    } finally {
      _loading = false;
    }
  }

  static void play(String name, {double volume = 0.7}) {
    if (!enabled || disabledForTests || !_ready) return;
    volume = scaled(volume);
    try {
      final Future<Object?> started;
      if (name == shoot && _shootPool != null) {
        started = _shootPool!.start(volume: volume);
      } else if (name == enemyShoot && _enemyShootPool != null) {
        started = _enemyShootPool!.start(volume: volume);
      } else {
        started = FlameAudio.play(name, volume: volume);
      }
      started.then((_) {}, onError: (Object e) {
        debugPrint('효과음 재생 실패: $e');
      });
    } catch (e) {
      debugPrint('효과음 재생 실패: $e');
    }
  }
}
