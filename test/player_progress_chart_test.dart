import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/models/match.dart';
import 'package:volleyball_stats/ui/screens/player_stats_screen.dart';
import 'package:volleyball_stats/ui/store_scope.dart';
import 'package:volleyball_stats/ui/theme.dart';
import 'package:volleyball_stats/ui/widgets/player_progress_chart.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('premium progress chart swipes metrics and shows game values', (
    tester,
  ) async {
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'Team');
    final players = [
      for (var i = 1; i <= 6; i++)
        store.addPlayer(name: 'Player $i', number: i),
    ];
    for (final player in players) {
      store.setTeamPlayer(team, player, member: true);
    }

    VolleyMatch createMatch({required int points, required int rating}) {
      final match = store.startMatch(
        team: team,
        opponent: 'Rivals',
        settings: const MatchSettings(setsToWin: 1, pointsPerSet: 3),
        lineup: [for (final player in players) player.id],
        firstServer: Side.them,
      );
      store.recordReception(match, players.first.id, rating);
      for (var i = 0; i < points; i++) {
        store.recordPoint(
          match,
          PointType.attackKill,
          playerIds: [players.first.id],
        );
      }
      store.endSet(match);
      store.finishMatch(match);
      return match;
    }

    createMatch(points: 1, rating: 1);
    createMatch(points: 2, rating: 3);
    final matches = store.matches.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlayerProgressChart(
              playerId: players.first.id,
              matches: matches,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FilterChip), findsNothing);
    expect(find.text(S.progressPoints), findsOneWidget);
    expect(find.text(S.progressPointsDescription), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    final plot = find.byKey(const ValueKey('playerProgressPlot-points'));
    final origin = tester.getTopLeft(plot);
    await tester.tapAt(Offset(origin.dx + 58, origin.dy + 80));
    await tester.pumpAndSettle();
    expect(
      find.text('${S.gameNumber(1)} · ${fmtDate(matches.first.createdAt)}'),
      findsOneWidget,
    );
    expect(find.text('1'), findsOneWidget);

    final metrics = [
      (S.progressKillPct, S.progressKillPctDescription),
      (S.progressAcs, S.progressAcsDescription),
      (S.progressServeEfficiency, S.progressServeEfficiencyDescription),
      (S.progressReceptionQuality, S.progressReceptionQualityDescription),
      (S.progressRcs, S.progressRcsDescription),
    ];
    for (final (label, description) in metrics) {
      await tester.drag(
        find.byKey(const ValueKey('playerProgressPages')),
        const Offset(-700, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(find.text(description), findsOneWidget);
    }
  });

  testWidgets('non-premium player stats shows the locked progress feature', (
    tester,
  ) async {
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final player = store.addPlayer(name: 'Player', number: 1);

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(
          store: store,
          child: PlayerStatsScreen(playerId: player.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(store.premium, isFalse);
    final statsList = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text(S.playerProgressLockedTitle),
      250,
      scrollable: statsList,
    );
    await tester.pumpAndSettle();
    expect(find.text(S.playerProgressLockedTitle), findsOneWidget);
    expect(find.text(S.playerProgressLockedHint), findsOneWidget);
    expect(find.byType(PlayerProgressChart), findsNothing);
  });
}
