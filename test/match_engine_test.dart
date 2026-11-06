import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_stats/logic/match_engine.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/models/match.dart';
import 'package:volleyball_stats/models/match_event.dart';

const lineup = ['p1', 'p2', 'p3', 'p4', 'p5', 'p6'];

SetState start(Side firstServer) => SetState.initial(SetInfo(
      number: 1,
      startingLineup: lineup,
      firstServer: firstServer,
      pointsToWin: 25,
    ));

void main() {
  test('clockwise rotation moves P2 to P1 and P1 to P6', () {
    expect(rotateClockwise(lineup), ['p2', 'p3', 'p4', 'p5', 'p6', 'p1']);
  });

  test('winning a rally while receiving scores, rotates and gains serve', () {
    final s = start(Side.them).applyPoint(Side.us);
    expect(s.score, const Score(1, 0));
    expect(s.serving, Side.us);
    expect(s.rotation, ['p2', 'p3', 'p4', 'p5', 'p6', 'p1']);
    expect(s.rotationNumber, 2);
  });

  test('winning a rally while serving scores without rotating', () {
    final s = start(Side.us).applyPoint(Side.us);
    expect(s.score, const Score(1, 0));
    expect(s.serving, Side.us);
    expect(s.rotation, lineup);
  });

  test('losing a rally gives opponent the point and serve, no rotation', () {
    for (final first in Side.values) {
      final s = start(first).applyPoint(Side.them);
      expect(s.score, const Score(0, 1));
      expect(s.serving, Side.them);
      expect(s.rotation, lineup);
    }
  });

  test('six side-outs return to the starting rotation', () {
    var s = start(Side.them);
    for (var i = 0; i < 6; i++) {
      s = s.applyPoint(Side.us).applyPoint(Side.them);
    }
    expect(s.rotation, lineup);
    expect(s.rotationNumber, 1);
  });

  test('set requires target score and a two-point lead', () {
    expect(setWinner(const Score(25, 23), 25), Side.us);
    expect(setWinner(const Score(25, 24), 25), isNull);
    expect(setWinner(const Score(24, 26), 25), Side.them);
    expect(setWinner(const Score(30, 28), 25), Side.us);
    expect(setWinner(const Score(15, 13), 15), Side.us);
    expect(setWinner(const Score(15, 14), 15), isNull);
  });

  test('deciding set is played to 15', () {
    final m = VolleyMatch(
        id: 'm',
        teamId: 't',
        opponent: 'X',
        settings: const MatchSettings(),
        createdAt: DateTime(2026));
    expect(m.pointsToWinForSet(4), 25);
    expect(m.pointsToWinForSet(5), 15);
  });
}
