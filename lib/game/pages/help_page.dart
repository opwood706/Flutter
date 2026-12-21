import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';

/// 도움말: 조작, 한 판의 규칙, 잃는 것과 남는 것. 은신처의 "도움말" 버튼으로 연다.
/// 숫자는 GameData 에서 읽어 밸런스를 바꿔도 이 화면이 맞게 남는다.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const _background = Color(0xFF2B2A33);
  static const _heading = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );
  static const _body =
      TextStyle(fontSize: 14, color: Colors.white, height: 1.4);

  /// (제목, 줄들)
  static List<(String, List<String>)> get sections {
    final minutes = GameData.raidSeconds ~/ 60;
    final warn = GameData.timeWarnings
        .map((s) => s >= 60 ? '${s ~/ 60}분' : '$s초')
        .join('·');
    return [
      (
        '조작',
        [
          '화면 왼쪽을 끌면 움직여요.',
          '화면 오른쪽을 끌면 그쪽을 보고 저절로 쏴요.',
          '구르기: 잠깐 무적으로 빠르게 피해요.',
          '재장전: 탄창을 채워요. 탄이 다 떨어지면 저절로 해요.',
          '줍기: 상자 가까이 가면 나타나요.',
          '주스: 열매 주스를 마셔 체력을 ${GameData.healAmount} 채워요.',
        ],
      ),
      (
        '한 판의 규칙',
        [
          '한 판은 $minutes분이에요. 남은 시간 $warn에 알려 줘요.',
          '오른쪽 위·아래 초록 원 안에 ${GameData.extractSeconds.toInt()}초 서 있으면 탈출해요.',
          '열매 주스는 가방 칸을 쓰지 않고 ${GameData.healMaxCarry}개까지 들 수 있어요.',
          '가방이 가득 차면 상자 앞 버튼이 "바꾸기"가 되어 더 값진 물건과 바꿔요.',
        ],
      ),
      (
        '잃는 것과 남는 것',
        [
          '탈출하면 가방 물건이 보관함으로 가요.',
          '쓰러지거나 시간이 끝나면 가방 물건을 잃어요.',
          '무기와 은신처 시설, 코인은 언제나 남아요.',
          '판 도중 앱이 꺼지면 다음에 켤 때 실패한 판으로 쳐요.',
        ],
      ),
      (
        '화면 표시',
        [
          '적 머리 위 "!"는 나를 봤다는 뜻, "?"는 찾고 있다는 뜻이에요.',
          '오른쪽 위 작은 지도에는 탈출구(초록)와 남은 상자가 보여요. 적은 안 보여요.',
          '초록 화살표는 가장 가까운 탈출구를 가리켜요.',
        ],
      ),
    ];
  }

  Widget _section((String, List<String>) s) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.$1, style: _heading),
            const SizedBox(height: 4),
            for (final line in s.$2) Text('· $line', style: _body),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final all = sections;
    final half = (all.length / 2).ceil();
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        title: const Text('도움말'),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          // 가로 화면이라 두 칸으로 나눠 한눈에 보이게 한다.
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final s in all.take(half)) _section(s)],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final s in all.skip(half)) _section(s)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
