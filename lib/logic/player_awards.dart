import '../models/team.dart';
import 'stats.dart';

class PlayerAwardLeaders {
  const PlayerAwardLeaders({
    required this.mostPoints,
    required this.bestAttacker,
    required this.bestBlock,
    required this.bestService,
    required this.bestReceiver,
    required this.mostReliable,
  });

  final List<Player> mostPoints;
  final List<Player> bestAttacker;
  final List<Player> bestBlock;
  final List<Player> bestService;
  final List<Player> bestReceiver;
  final List<Player> mostReliable;

  Player? get mvp {
    final categories = [
      mostPoints,
      bestAttacker,
      bestBlock,
      bestService,
      bestReceiver,
      mostReliable,
    ];
    final categoryWins = <String, int>{};
    final playersById = <String, Player>{};
    for (final leaders in categories) {
      for (final player in leaders) {
        playersById[player.id] = player;
        categoryWins.update(player.id, (wins) => wins + 1, ifAbsent: () => 1);
      }
    }
    if (categoryWins.isEmpty) return null;

    final mostWins = categoryWins.values.reduce((a, b) => a > b ? a : b);
    final winners = categoryWins.entries
        .where((entry) => entry.value == mostWins)
        .toList();
    return winners.length == 1 ? playersById[winners.single.key] : null;
  }
}

PlayerAwardLeaders calculatePlayerAwardLeaders({
  required Iterable<Player> players,
  required PlayerStats Function(Player) statsFor,
  required int totalRallies,
  required int teamOtherErrors,
}) {
  final roster = players.toList();

  List<Player> leadersFor(num? Function(PlayerStats) scoreFor) {
    final scores = <({Player player, num score})>[];
    for (final player in roster) {
      final score = scoreFor(statsFor(player));
      if (score != null) scores.add((player: player, score: score));
    }
    if (scores.isEmpty) return [];
    scores.sort((a, b) {
      final scoreOrder = b.score.compareTo(a.score);
      return scoreOrder != 0
          ? scoreOrder
          : a.player.number.compareTo(b.player.number);
    });
    final best = scores.first.score;
    return [
      for (final entry in scores)
        if (entry.score == best) entry.player,
    ];
  }

  return PlayerAwardLeaders(
    mostPoints: leadersFor(
      (stats) => stats.points == 0 ? null : stats.points.toDouble(),
    ),
    bestAttacker: leadersFor((stats) => stats.attackContributionScore),
    bestBlock: leadersFor(
      (stats) => stats.blocks == 0 ? null : stats.blocks.toDouble(),
    ),
    bestService: leadersFor((stats) => stats.serveEfficiencyPct),
    bestReceiver: leadersFor((stats) => stats.reception.contributionScore),
    mostReliable: leadersFor(
      (stats) => reliabilityScore(
        stats,
        totalRallies: totalRallies,
        teamOtherErrors: teamOtherErrors,
      ),
    ),
  );
}

double? reliabilityScore(
  PlayerStats stats, {
  required int totalRallies,
  required int teamOtherErrors,
}) {
  final involvement = stats.involvementPct(totalRallies);
  if (involvement == null || involvement == 0) return null;
  final errorShare = teamOtherErrors == 0
      ? 0.0
      : stats.otherErrors / teamOtherErrors;
  return involvement * (1 - errorShare);
}
