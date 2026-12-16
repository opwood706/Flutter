/// 판 하나의 결과. 은신처가 받아서 보관함과 기록에 반영한다.
class RaidResult {
  const RaidResult({
    required this.survived,
    required this.reason,
    required this.items,
    required this.kills,
    required this.seconds,
    required this.lost,
  });

  final bool survived;
  final String reason;

  /// 탈출에 성공했을 때 가져온 물건 id 목록
  final List<String> items;
  final int kills;
  final double seconds;

  /// 쓰러지거나 시간이 다 됐을 때 잃은 물건 개수
  final int lost;
}
