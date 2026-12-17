import 'package:material_ui/material_ui.dart';

/// 만든 이와 라이선스. 은신처의 "만든 이" 버튼으로 연다.
/// 외부 에셋을 새로 넣으면 docs/credits.md 와 이 화면의 목록을 함께 고친다.
class CreditsPage extends StatelessWidget {
  const CreditsPage({super.key});

  static const appName = '털뭉치 탐험대';
  static const appVersion = '1.0.0';

  /// (무엇, 설명). docs/credits.md 와 같은 내용을 짧게.
  static const madeHere = <(String, String)>[
    ('게임 기획·코드', '이 프로젝트에서 직접 만듦'),
    ('캐릭터·맵 그림', '코드로 그린 도형'),
    ('앱 아이콘·스토어 그림', '직접 그림 (tools/make_icon.py, tools/make_store_art.py)'),
    ('효과음 11개', '직접 만듦 (tools/make_sounds.py)'),
  ];

  static const engines = <(String, String)>[
    ('Flutter', 'The Flutter Authors · BSD-3-Clause'),
    ('Flame · flame_audio', 'Blue Fire · MIT'),
    ('audioplayers', 'Blue Fire · MIT'),
    ('shared_preferences · material_ui', 'The Flutter Authors · BSD-3-Clause'),
  ];

  static const _background = Color(0xFF2B2A33);
  static const _heading = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  static const _name = TextStyle(fontSize: 15, color: Colors.white);
  static const _dim = TextStyle(fontSize: 13, color: Colors.white70);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        title: const Text('만든 이'),
        // 가로 휴대폰은 세로가 짧아 목록 아래 버튼이 안 보일 수 있어 위에 둔다.
        actions: [
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: appName,
              applicationVersion: appVersion,
            ),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('오픈소스 라이선스 전문 보기'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            const Text('$appName  $appVersion', style: _heading),
            const SizedBox(height: 4),
            const Text('광고·인앱 결제·개인정보 수집이 없는 무료 게임이에요.', style: _dim),
            const SizedBox(height: 16),
            const Text('직접 만든 것', style: _heading),
            for (final (what, note) in madeHere) _row(what, note),
            const SizedBox(height: 16),
            const Text('쓴 오픈소스', style: _heading),
            for (final (what, note) in engines) _row(what, note),
          ],
        ),
      ),
    );
  }

  Widget _row(String what, String note) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 220, child: Text(what, style: _name)),
          Expanded(child: Text(note, style: _dim)),
        ],
      ),
    );
  }
}
