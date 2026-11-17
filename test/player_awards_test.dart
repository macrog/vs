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
  for (final rating in receptions) {
    stats.reception.add(rating);
  }
  return stats;
}

void main() {
  test(
    'MVP is selected only when one player uniquely leads every category',
    () {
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
      );

      expect(awards.mostPoints, [leader]);
      expect(awards.bestAttacker, [leader]);
      expect(awards.bestBlock, [leader]);
      expect(awards.bestService, [leader]);
      expect(awards.bestReceiver, [leader]);
      expect(awards.mostInvolved, [leader]);
      expect(awards.mvp, leader);
    },
  );

  test('a tied or split category prevents an MVP', () {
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
    );
    expect(tied.bestBlock, [first, second]);
    expect(tied.mvp, isNull);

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
    );
    expect(split.bestBlock, [second]);
    expect(split.mvp, isNull);
  });
}
