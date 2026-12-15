/// 게임 이름과 문구를 한곳에서 관리한다.
///
/// 게임 이름이 정해지면 이 파일만 바꾸면 인트로 화면 전체에 반영된다.
class GameConfig {
  const GameConfig._();

  /// 인트로 화면에 크게 보이는 게임 이름.
  static const String title = 'Hello world';

  /// 제목 아래 부제. 비워 두면 화면에 나오지 않는다.
  static const String subtitle = '';

  /// 시작 버튼 문구.
  static const String startLabel = '게임 시작';

  /// 화면 아래쪽 안내 문구.
  static const String tapHint = '화면을 터치해도 시작돼요';

  /// 화면 맨 아래 버전 표시.
  static const String versionLabel = 'v1.0.0';

  /// 디자인 기준 화면(갤럭시 S21 세로, 논리 크기 360x800dp).
  static const double designWidth = 360;
  static const double designHeight = 800;
}
