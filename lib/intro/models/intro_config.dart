/// 인트로 화면의 이름과 문구를 한곳에서 관리한다.
///
/// 게임 이름이 바뀌면 이 파일만 고치면 인트로 화면 전체에 반영된다.
class IntroConfig {
  const IntroConfig._();

  /// 인트로 화면에 크게 보이는 게임 이름.
  static const String title = 'Hello world';

  /// 제목 아래 부제. 비워 두면 화면에 나오지 않는다.
  static const String subtitle = '';

  /// 시작 버튼 문구.
  static const String startLabel = '게임 시작';

  /// 버튼 아래 안내 문구.
  static const String tapHint = '화면을 터치해도 시작돼요';

  /// 디자인 기준 화면(갤럭시 S21 가로, 논리 크기 약 800x360dp).
  static const double designWidth = 800;
  static const double designHeight = 360;
}
