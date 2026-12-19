/// 첫 판 안내. 한 번에 한 줄만 보여 주고, 해 보면 다음 줄로 넘어간다.
/// 하지 않고 지나가도 [stepTimeout] 초가 지나면 넘어가서 판을 막지 않는다.
class RaidTutorial {
  static const steps = [
    '왼쪽 화면을 끌어서 움직여 보세요',
    '오른쪽 화면을 끌면 그쪽으로 쏴요',
    '상자 옆에서 줍기를 눌러 물건을 담아요',
    '초록 화살표를 따라가 초록 원에 3초 서 있으면 탈출!',
  ];

  /// 이만큼 움직이면 이동을 해 본 것으로 친다(월드 픽셀).
  static const moveDistance = 120.0;

  /// 이만큼 조준을 끌고 있으면 사격을 해 본 것으로 친다(초).
  static const aimSeconds = 0.4;

  /// 한 줄을 하지 않고 기다리는 최대 시간(초).
  static const stepTimeout = 20.0;

  /// 마지막 줄을 보여 주는 시간(초).
  static const lastSeconds = 6.0;

  int _step = -1;
  double _stepTime = 0;
  double _aimTime = 0;

  bool get active => _step >= 0 && _step < steps.length;
  int get step => _step;
  String? get text => active ? steps[_step] : null;

  /// 줄이 바뀐 뒤 흐른 시간. 글씨가 서서히 나타나게 할 때 쓴다.
  double get stepTime => _stepTime;

  void start() {
    _step = 0;
    _stepTime = 0;
    _aimTime = 0;
  }

  void stop() => _step = -1;

  /// [moved]: 판 시작 위치에서 떨어진 거리, [aiming]: 지금 조준 중인지,
  /// [bagCount]: 가방에 든 물건 수.
  void update(
    double dt, {
    required double moved,
    required bool aiming,
    required int bagCount,
  }) {
    if (!active) return;
    _stepTime += dt;
    if (aiming) _aimTime += dt;
    final done = switch (_step) {
      0 => moved >= moveDistance,
      1 => _aimTime >= aimSeconds,
      2 => bagCount > 0,
      _ => _stepTime >= lastSeconds,
    };
    if (done || (_step < steps.length - 1 && _stepTime >= stepTimeout)) {
      _step += 1;
      _stepTime = 0;
    }
  }
}
