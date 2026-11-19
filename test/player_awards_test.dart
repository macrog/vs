import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_stats/logic/player_awards.dart';
import 'package:volleyball_stats/logic/stats.dart';
import 'package:volleyball_stats/models/team.dart';

Player _player(String id, int number) =>
    Player(id: id, name: 'Player $number', number: number);

PlayerStats _stats({
  int kills = 0,
  int blocks = 0,
  int aces = 0,
  int attackAttempts = 0,
  int serves = 0,
  int serviceErrors = 0,
  int ralliesPlayed = 0,
  int otherErrors = 0,
  List<int> receptions = const [],
}) {
  final stats = PlayerStats()
    ..kills = kills
    ..blocks = blocks
    ..aces = aces
    ..attackAttempts = attackAttempts
    ..serves = serves
    ..serviceErrors = serviceErrors
    ..ralliesPlayed = ralliesPlayed;
  stats.otherErrors = otherErrors;
  for (final rating in receptions) {
    stats.reception.add(rating);
  }
  return stats;
}

void main() {
  test('MVP goes to the unique player leading the most categories', () {
    final leader = _player('leader', 7);
    final other = _player('other', 8);
    final statsById = {
      leader.id: _stats(
        kills: 4,
        blocks: 2,
        aces: 2,
        attackAttempts: 4,
        serves: 5,
        serviceErrors: 0,
        ralliesPlayed: 20,
        receptions: [3, 3],
      ),
      other.id: _stats(
        kills: 1,
        blocks: 1,
        attackAttempts: 4,
        serves: 5,
        ralliesPlayed: 10,
        receptions: [2, 1],
      ),
    };

    final awards = calculatePlayerAwardLeaders(
      players: [leader, other],
      statsFor: (player) => statsById[player.id]!,
      totalRallies: 30,
      teamOtherErrors: 0,
    );

    expect(awards.mostPoints, [leader]);
    expect(awards.bestAttacker, [leader]);
    expect(awards.bestBlock, [leader]);
    expect(awards.bestService, [leader]);
    expect(awards.bestReceiver, [leader]);
    expect(awards.mostReliable, [leader]);
    expect(awards.mvp, leader);
  });

  test('a category tie does not prevent a unique MVP', () {
    final first = _player('first', 7);
    final second = _player('second', 8);
    final statsById = {
      first.id: _stats(
        kills: 4,
        blocks: 2,
        aces: 2,
        attackAttempts: 4,
        serves: 5,
        ralliesPlayed: 20,
        receptions: [3, 3],
      ),
      second.id: _stats(
        kills: 1,
        blocks: 2,
        attackAttempts: 4,
        serves: 5,
        ralliesPlayed: 10,
        receptions: [2, 1],
      ),
    };

    final tied = calculatePlayerAwardLeaders(
      players: [first, second],
      statsFor: (player) => statsById[player.id]!,
      totalRallies: 30,
      teamOtherErrors: 0,
    );
    expect(tied.bestBlock, [first, second]);
    expect(tied.mvp, first);

    statsById[second.id] = _stats(
      kills: 1,
      blocks: 3,
      attackAttempts: 4,
      serves: 5,
      ralliesPlayed: 10,
      receptions: [2, 1],
    );
    final split = calculatePlayerAwardLeaders(
      players: [first, second],
      statsFor: (player) => statsById[player.id]!,
      totalRallies: 30,
      teamOtherErrors: 0,
    );
    expect(split.bestBlock, [second]);
    expect(split.mvp, first);
  });

  test(
    'no MVP is selected when players lead the same number of categories',
    () {
      final first = _player('first', 7);
      final second = _player('second', 8);
      final statsById = {
        first.id: _stats(
          kills: 5,
          blocks: 1,
          serves: 5,
          ralliesPlayed: 10,
          receptions: [3, 3],
        ),
        second.id: _stats(
          blocks: 2,
          aces: 3,
          serves: 3,
          ralliesPlayed: 20,
          receptions: [1],
        ),
      };

      final awards = calculatePlayerAwardLeaders(
        players: [first, second],
        statsFor: (player) => statsById[player.id]!,
        totalRallies: 30,
        teamOtherErrors: 0,
      );

      expect(awards.mostPoints, [first]);
      expect(awards.bestAttacker, [first]);
      expect(awards.bestBlock, [second]);
      expect(awards.bestService, [second]);
      expect(awards.bestReceiver, [first]);
      expect(awards.mostReliable, [second]);
      expect(awards.mvp, isNull);
    },
  );

  test('reliability score rewards involvement and penalizes error share', () {
    final highlyInvolved = _player('involved', 7);
    final reliable = _player('reliable', 8);
    final statsById = {
      highlyInvolved.id: _stats(ralliesPlayed: 90, otherErrors: 9),
      reliable.id: _stats(ralliesPlayed: 60, otherErrors: 1),
    };

    final awards = calculatePlayerAwardLeaders(
      players: [highlyInvolved, reliable],
      statsFor: (player) => statsById[player.id]!,
      totalRallies: 100,
      teamOtherErrors: 10,
    );

    expect(
      reliabilityScore(
        statsById[highlyInvolved.id]!,
        totalRallies: 100,
        teamOtherErrors: 10,
      ),
      closeTo(9, 1e-10),
    );
    expect(
      reliabilityScore(
        statsById[reliable.id]!,
        totalRallies: 100,
        teamOtherErrors: 10,
      ),
      closeTo(54, 1e-10),
    );
    expect(awards.mostReliable, [reliable]);
    final noErrors = _stats(ralliesPlayed: 60);
    expect(
      reliabilityScore(noErrors, totalRallies: 100, teamOtherErrors: 0),
      60,
    );
    expect(
      reliabilityScore(
        statsById[reliable.id]!,
        totalRallies: 0,
        teamOtherErrors: 0,
      ),
      isNull,
    );
  });
}
