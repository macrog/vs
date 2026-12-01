import 'dart:math' as math;

import '../models/enums.dart';
import '../models/match.dart';
import 'match_engine.dart';

class ReceptionStats {
  /// counts[r] = number of receptions rated r (0-3).
  final List<int> counts = [0, 0, 0, 0];

  void add(int rating) => counts[rating]++;

  int get total => counts.fold(0, (a, b) => a + b);
  int get sum => counts[1] + 2 * counts[2] + 3 * counts[3];
  int get perfect => counts[3];
  int get positive => counts[2] + counts[3];
  int get errors => counts[0];

  double? get perfectPct => total == 0 ? null : perfect * 100 / total;
  double? get positivePct => total == 0 ? null : positive * 100 / total;
  double? get average => total == 0 ? null : sum / total;

  /// Sum of ratings as a share of the maximum possible (3 per reception).
  double? get qualityPct => total == 0 ? null : sum * 100 / (3 * total);

  /// Average reception rating weighted by the square root of reception volume.
  double? get contributionScore =>
      total == 0 ? null : sum / total * math.sqrt(total);
}

/// Kills, attack errors and in-play attempts all count as attacks.
mixin AttackStats {
  int kills = 0;
  int attackErrors = 0;
  int attackAttempts = 0;

  int get attacks => kills + attackErrors + attackAttempts;
  double? get killPct => attacks == 0 ? null : kills * 100 / attacks;

  /// Attack kill rate weighted by the square root of attack volume.
  double? get attackContributionScore =>
      attacks == 0 ? null : kills / attacks * math.sqrt(attacks);
}

class PlayerStats with AttackStats {
  int blocks = 0;
  int aces = 0;
  int serves = 0;
  int serviceErrors = 0;
  int otherErrors = 0;
  int ralliesPlayed = 0;
  final ReceptionStats reception = ReceptionStats();

  int get receptionErrors => reception.errors;

  double? involvementPct(int totalRallies) =>
      totalRallies == 0 ? null : ralliesPlayed * 100 / totalRallies;

  /// (aces − service errors) ÷ serves; positive means more aces than errors.
  double? get serveEfficiencyPct =>
      serves == 0 ? null : (aces - serviceErrors) * 100 / serves;

  /// Points won directly by the player; each blocker gets the block point.
  int get points => kills + blocks + aces;
}

double? averagePlayerMetric(
  Iterable<PlayerStats> players,
  double? Function(PlayerStats) metric,
) {
  var total = 0.0;
  var count = 0;
  for (final player in players) {
    final value = metric(player);
    if (value == null) continue;
    total += value;
    count++;
  }
  return count == 0 ? null : total / count;
}

class TeamStats with AttackStats {
  int matchesPlayed = 0;
  int matchesWon = 0;
  int matchesLost = 0;
  int setsWon = 0;
  int setsLost = 0;
  int pointsWon = 0;
  int pointsLost = 0;
  int totalRallies = 0;
  int blocks = 0;
  int aces = 0;
  int oppAces = 0;
  int serves = 0;
  int serviceErrors = 0;
  int receptionErrors = 0;
  int otherErrors = 0;
  int substitutions = 0;
  final ReceptionStats reception = ReceptionStats();

  int oppServiceErrors = 0;
  int oppAttackErrors = 0;
  int oppOtherErrors = 0;

  /// (team aces − team service errors) ÷ team serves.
  double? get serveEfficiencyPct =>
      serves == 0 ? null : (aces - serviceErrors) * 100 / serves;

  /// Points handed to the opponent through errors and their service aces.
  int get pointsGiven =>
      serviceErrors + attackErrors + receptionErrors + oppAces + otherErrors;

  /// Points the opponent handed to us through errors, including our service aces.
  int get pointsReceived =>
      oppServiceErrors + oppAttackErrors + oppOtherErrors + aces;
}

class StatsReport {
  final TeamStats team = TeamStats();
  final Map<String, PlayerStats> _players = {};

  PlayerStats player(String id) => _players[id] ?? PlayerStats();
  PlayerStats _mut(String id) => _players.putIfAbsent(id, PlayerStats.new);
}

class RallyOutcomeStats {
  int opportunities = 0;
  int wins = 0;

  double? get winPct => opportunities == 0 ? null : wins * 100 / opportunities;
}

class ReceptionOutcomeStats {
  final List<int> attempts = List.filled(4, 0);
  final List<int> wins = List.filled(4, 0);

  double? winPct(int rating) =>
      attempts[rating] == 0 ? null : wins[rating] * 100 / attempts[rating];
}

class RotationInsight {
  RotationInsight({required this.rotation});

  final int rotation;
  final playersAtPositionOne = <String>{};
  int wins = 0;
  int losses = 0;

  int get rallies => wins + losses;
  double? get winPct => rallies == 0 ? null : wins * 100 / rallies;
}

class MatchInsights {
  final RallyOutcomeStats sideOut = RallyOutcomeStats();
  final RallyOutcomeStats breakPoint = RallyOutcomeStats();
  final ReceptionOutcomeStats reception = ReceptionOutcomeStats();
  final Map<int, RotationInsight> rotations = {};
}

/// Team outcomes from the rallies in a match, optionally limited to one set.
MatchInsights computeMatchInsights(VolleyMatch match, {int? setNumber}) {
  final insights = MatchInsights();
  final pendingReceptions = <int>[];

  for (final set in match.sets) {
    if (setNumber != null && set.number != setNumber) continue;
    var state = SetState.initial(set);
    pendingReceptions.clear();

    for (final event in match.eventsForSet(set.number)) {
      if (event.receptionRating case final rating?) {
        if (event.isRallyPoint) {
          insights.reception.attempts[rating]++;
          if (event.pointWinner == Side.us) {
            insights.reception.wins[rating]++;
          }
        } else {
          pendingReceptions.add(rating);
        }
      }

      if (event.isRallyPoint) {
        final receiving = event.servingBefore == Side.them;
        final outcome = receiving ? insights.sideOut : insights.breakPoint;
        outcome.opportunities++;
        if (event.pointWinner == Side.us) outcome.wins++;

        for (final rating in pendingReceptions) {
          insights.reception.attempts[rating]++;
          if (event.pointWinner == Side.us) {
            insights.reception.wins[rating]++;
          }
        }
        pendingReceptions.clear();

        final rotation = state.rotationNumber;
        final record = insights.rotations.putIfAbsent(
          rotation,
          () => RotationInsight(rotation: rotation),
        );
        record.playersAtPositionOne.add(state.rotation.first);
        if (event.pointWinner == Side.us) {
          record.wins++;
        } else {
          record.losses++;
        }
      }

      state = state.apply(event);
    }
  }
  return insights;
}

/// Stats for the given matches, or only for set [setNumber] when provided.
StatsReport computeStats(Iterable<VolleyMatch> matches, {int? setNumber}) {
  final r = StatsReport();
  final t = r.team;

  for (final m in matches) {
    if (m.isCompleted && setNumber == null) {
      t.matchesPlayed++;
      final w = matchWinner(m);
      if (w == Side.us) t.matchesWon++;
      if (w == Side.them) t.matchesLost++;
    }
    for (final s in setResults(m)) {
      if (setNumber != null && s.set.number != setNumber) continue;
      if (s.winner == Side.us) t.setsWon++;
      if (s.winner == Side.them) t.setsLost++;
    }

    for (final e in m.events) {
      if (setNumber != null && e.setNumber != setNumber) continue;
      if (e.isRallyPoint) {
        t.totalRallies++;
        for (final id in e.rotation.toSet()) {
          r._mut(id).ralliesPlayed++;
        }
      }
      if (e.pointWinner == Side.us) t.pointsWon++;
      if (e.pointWinner == Side.them) t.pointsLost++;
      if (e.kind == EventKind.substitution) t.substitutions++;
      if (e.kind == EventKind.attack) {
        t.attackAttempts++;
        for (final p in e.playerIds) {
          r._mut(p).attackAttempts++;
        }
      }

      // Every rally we serve is one serve by the player in position 1.
      final server = e.serverId;
      if (e.isRallyPoint && server != null) {
        t.serves++;
        r._mut(server).serves++;
      }

      final rating = e.receptionRating;
      if (rating != null) {
        t.reception.add(rating);
        if (e.playerIds.isNotEmpty) {
          r._mut(e.playerIds.first).reception.add(rating);
        }
      }

      switch (e.pointType) {
        case PointType.attackKill:
          t.kills++;
          for (final p in e.playerIds) {
            r._mut(p).kills++;
          }
        case PointType.blockPoint:
          t.blocks++;
          for (final p in e.playerIds) {
            r._mut(p).blocks++;
          }
        case PointType.serviceAce:
          t.aces++;
          final p = e.playerIds.firstOrNull ?? server;
          if (p != null) r._mut(p).aces++;
        case PointType.oppServiceAce:
          t.oppAces++;
        case PointType.serviceError:
          t.serviceErrors++;
          final p = e.playerIds.firstOrNull ?? server;
          if (p != null) r._mut(p).serviceErrors++;
        case PointType.receptionError:
          t.receptionErrors++;
        case PointType.attackError:
          t.attackErrors++;
          for (final p in e.playerIds) {
            r._mut(p).attackErrors++;
          }
        case PointType.otherError:
          t.otherErrors++;
          for (final p in e.playerIds) {
            r._mut(p).otherErrors++;
          }
        case PointType.oppServiceError:
          t.oppServiceErrors++;
        case PointType.oppAttackError:
          t.oppAttackErrors++;
        case PointType.oppOtherError:
          t.oppOtherErrors++;
        default:
          break;
      }
    }
  }
  return r;
}
