import 'package:material_ui/material_ui.dart';

import '../controllers/game_controller.dart';
import '../models/game_data.dart';
import 'credits_page.dart';
import 'help_page.dart';

/// 은신처: 보관함, 팔기, 시설 업그레이드, 무기 장착, 탐험 출발.
/// 가로 휴대폰(세로 약 380)에 맞춰 두 칸으로 나눈다.
class HideoutPage extends StatelessWidget {
  const HideoutPage({super.key, required this.controller});

  final GameController controller;

  static const background = Color(0xFF2B2A33);
  static const _panel = Color(0xFF3A3945);
  static const _gold = Color(0xFFFFD95A);
  static const _white = TextStyle(fontSize: 15, color: Colors.white);
  static const _dim = TextStyle(fontSize: 13, color: Colors.white70);
  static const _heading = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: _leftColumn(context)),
              const SizedBox(width: 20),
              Expanded(flex: 6, child: _rightColumn()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _leftColumn(BuildContext context) {
    final p = controller.progress;
    final entries = p.stash.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Flexible(
              child: Text(
                '털뭉치 탐험대 은신처',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '코인 ${p.coins}',
              style: const TextStyle(fontSize: 20, color: _gold),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: Text(
                '탐험 ${p.raidsPlayed}번, 탈출 성공 ${p.raidsSurvived}번',
                style: _dim,
              ),
            ),
            TextButton(
              onPressed: controller.toggleSound,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(48, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(p.soundOn ? '소리 켬' : '소리 끔'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CreditsPage()),
              ),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(48, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('만든 이'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const HelpPage()),
              ),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(48, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('도움말'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        _lastRaid(),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('보관함', style: _heading),
            const Spacer(),
            TextButton(
              onPressed: () => _confirmReset(context),
              child: const Text('처음부터'),
            ),
            const SizedBox(width: 4),
            FilledButton(
              onPressed: p.stash.isEmpty ? null : controller.sellAll,
              child: Text('모두 팔기 +${p.stashValue}'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(12),
            ),
            child: entries.isEmpty
                ? const Text('비어 있어요.', style: _dim)
                : ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final e in entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '${GameData.itemName(e.key)} ×${e.value} '
                            '(${GameData.itemValue(e.key) * e.value}코인)',
                            style: TextStyle(
                              fontSize: 15,
                              color: GameData
                                  .rarityColors[GameData.items[e.key]!.rarity],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  /// 지난 탐험 요약: 첫 줄(성공·실패), 숫자 한 줄, 가장 값진 물건.
  Widget _lastRaid() {
    final stats = controller.resultStats;
    final best = controller.resultBestItem;
    final record = controller.recordText;
    final survived = controller.lastResult?.survived ?? true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          controller.resultText,
          style: stats == null
              ? _white
              : TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: survived
                      ? const Color(0xFF8FE3A8)
                      : const Color(0xFFFF9A8A),
                ),
        ),
        if (stats != null) Text(stats, style: _dim),
        if (best != null)
          Text(
            '가장 값진 것: ${GameData.itemName(best)} '
            '(${GameData.itemValue(best)}코인)',
            style: TextStyle(
              fontSize: 13,
              color: GameData.rarityColors[GameData.items[best]!.rarity],
            ),
          ),
        if (record != null)
          Text(record, style: const TextStyle(fontSize: 13, color: _gold)),
      ],
    );
  }

  Widget _rightColumn() {
    final p = controller.progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const Text('시설 업그레이드', style: _heading),
              for (final key in GameData.upgradeKeys) _upgradeRow(key),
              const SizedBox(height: 6),
              const Text('무기', style: _heading),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in GameData.weapons.entries)
                    _weaponButton(e.key, e.value, p.equippedWeapon == e.key),
                ],
              ),
              if (controller.message.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(controller.message, style: _dim),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF3FA96B),
            ),
            onPressed: controller.startRaid,
            child: const Text('탐험 출발!', style: TextStyle(fontSize: 22)),
          ),
        ),
      ],
    );
  }

  Widget _upgradeRow(String key) {
    final def = GameData.upgrades[key]!;
    final p = controller.progress;
    final cost = p.upgradeCost(key);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${def.name} ${p.upgradeLevel(key)}단계 · '
              '${def.effect} ${p.upgradeValue(key)}',
              style: _white,
            ),
          ),
          FilledButton.tonal(
            onPressed: cost < 0 ? null : () => controller.tryUpgrade(key),
            child: Text(cost < 0 ? '최대 단계' : '올리기 $cost코인'),
          ),
        ],
      ),
    );
  }

  Widget _weaponButton(String id, WeaponDef w, bool equipped) {
    final unlocked = controller.progress.isWeaponUnlocked(id);
    var text = w.name;
    if (!unlocked) text += ' (작업대 ${w.unlockWorkbench}단계)';
    if (equipped) text = '[장착] $text';
    final stats = '초당 피해 ${w.sustainedDps.round()} · '
        '탄창 ${w.mag} · ${w.rangeLabel}';
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        visualDensity: VisualDensity.compact,
        backgroundColor: equipped ? const Color(0x333FA96B) : null,
      ),
      onPressed:
          unlocked && !equipped ? () => controller.equipWeapon(id) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text),
            Text(stats, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('처음부터 시작'),
        content: const Text(
          '코인, 보관함, 시설, 무기, 기록을 모두 지우고 처음부터 시작할까요?\n되돌릴 수 없어요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('모두 지우기'),
          ),
        ],
      ),
    );
    if (ok == true) controller.resetSave();
  }
}
