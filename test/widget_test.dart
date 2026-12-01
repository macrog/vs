import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/logic/stats.dart';
import 'package:volleyball_stats/main.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/models/match.dart';
import 'package:volleyball_stats/models/team.dart';
import 'package:volleyball_stats/ui/screens/dashboard_screen.dart';
import 'package:volleyball_stats/ui/screens/guide_screen.dart';
import 'package:volleyball_stats/ui/screens/live_match_screen.dart';
import 'package:volleyball_stats/ui/screens/match_history_screen.dart';
import 'package:volleyball_stats/ui/screens/player_stats_screen.dart';
import 'package:volleyball_stats/ui/screens/settings_screen.dart';
import 'package:volleyball_stats/ui/screens/setup_screen.dart';
import 'package:volleyball_stats/ui/screens/team_screen.dart';
import 'package:volleyball_stats/ui/screens/teams_screen.dart';
import 'package:volleyball_stats/ui/store_scope.dart';
import 'package:volleyball_stats/ui/theme.dart';
import 'package:volleyball_stats/ui/widgets/match_insights.dart';
import 'package:volleyball_stats/ui/widgets/player_skills_radar.dart';
import 'package:volleyball_stats/ui/widgets/stats_widgets.dart';
import 'package:volleyball_stats/voice/voice_button.dart';

Finder _listOf(Type screen) => find
    .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
    .first;

void main() {
  testWidgets('rotation heatmap fills the available width', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: MatchInsightsSection(
              insights: MatchInsights(),
              club: Club(),
              rotationCount: 6,
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(Table)).width, 368);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reception quality metrics are grouped in one card', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(311, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final reception = ReceptionStats()
      ..add(3)
      ..add(2)
      ..add(1)
      ..add(1)
      ..add(0);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ReceptionBreakdownCard(reception))),
    );

    expect(find.byType(Card), findsOneWidget);
    expect(find.text(S.receptionQualityBreakdown), findsOneWidget);
    expect(find.text('5 ${S.totalFreePoints}'), findsOneWidget);
    expect(find.text('40.0%'), findsOneWidget);
    expect(find.text('20.0%'), findsNWidgets(2));
    expect(find.text('(1)'), findsNWidgets(2));
    expect(find.text('(2)'), findsOneWidget);
    expect(find.text(S.receptionRatingErrors), findsOneWidget);
    expect(find.text('1.40'), findsNothing);
    final receptionCard = find.byType(ReceptionBreakdownCard);
    final metricLabels = [S.perfectPct, S.positivePct, S.receptionRatingErrors]
        .map(
          (label) => tester
              .getTopLeft(
                find.descendant(of: receptionCard, matching: find.text(label)),
              )
              .dy,
        );
    expect(metricLabels.toSet(), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('attack and service breakdowns show shares and totals', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(311, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final team = TeamStats()
      ..kills = 4
      ..attackErrors = 2
      ..attackAttempts = 4
      ..serves = 10
      ..aces = 2
      ..serviceErrors = 1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AttackQualityBreakdownCard(team),
              const SizedBox(height: 8),
              ServiceBreakdownCard(team),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(S.attackQualityBreakdown), findsOneWidget);
    expect(find.text(S.serviceBreakdown), findsOneWidget);
    expect(find.text('10 ${S.attacks}'), findsOneWidget);
    expect(find.text('10 ${S.serves}'), findsOneWidget);
    expect(find.text('40.0%'), findsNWidgets(2));
    expect(find.text('20.0%'), findsNWidgets(2));
    expect(find.text('10.0%'), findsOneWidget);
    expect(find.text('70.0%'), findsOneWidget);
    expect(find.text('(4)'), findsNWidgets(2));
    expect(find.text('(2)'), findsNWidgets(2));
    expect(find.text('(1)'), findsOneWidget);
    expect(find.text('(7)'), findsOneWidget);
    final attackCard = find.byType(AttackQualityBreakdownCard);
    final attackMetricLabels = [S.kills, S.attackErrors, S.inPlay].map(
      (label) => tester
          .getTopLeft(
            find.descendant(of: attackCard, matching: find.text(label)),
          )
          .dy,
    );
    expect(attackMetricLabels.toSet(), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('attack rate is shown as a badge on attack kills', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatGrid([(S.kills, '12')], badges: {S.kills: '60.0%'}),
        ),
      ),
    );

    expect(find.text('12'), findsOneWidget);
    expect(find.text(S.kills), findsOneWidget);
    expect(find.text('60.0%'), findsOneWidget);
    expect(find.byTooltip(S.killPct), findsOneWidget);
  });

  testWidgets('free points show both error breakdowns in one card', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final team = TeamStats()
      ..serviceErrors = 10
      ..attackErrors = 34
      ..otherErrors = 40
      ..receptionErrors = 18
      ..aces = 3
      ..oppAces = 11
      ..oppServiceErrors = 21
      ..oppAttackErrors = 39
      ..oppOtherErrors = 21;

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: FreePointsComparisonCard(team))),
    );

    expect(find.byType(Card), findsOneWidget);
    expect(find.text(S.ourErrors), findsOneWidget);
    expect(find.text(S.theirErrors), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text(S.serviceErrors), findsOneWidget);
    expect(find.text(S.attackErrors), findsOneWidget);
    expect(find.text(S.otherErrors), findsOneWidget);
    expect(find.text(S.receptionErrors), findsOneWidget);
    expect(find.text('18 + 11'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('21'), findsNWidgets(2));
    expect(find.text(S.dash), findsNothing);
    expect(find.text('113 · 57.4%'), findsOneWidget);
    expect(find.text('84 · 42.6%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard renders with both app themes', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'Team One');
    final players = [
      for (var number = 1; number <= 6; number++)
        store.addPlayer(name: 'Player $number', number: number),
    ];
    for (final player in players) {
      store.setTeamPlayer(team, player, member: true);
    }
    final match = store.startMatch(
      team: team,
      opponent: 'Opponent',
      settings: const MatchSettings(),
      lineup: [for (final player in players) player.id],
      firstServer: Side.us,
    );
    store.finishMatch(match);

    for (final theme in AppThemeKind.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(theme),
          home: StoreScope(store: store, child: const DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.navHome), findsNothing);
      expect(find.text(S.currentForm.toUpperCase()), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(S.pointsWL)).textAlign,
        TextAlign.end,
      );
      expect(find.text(S.teamStats), findsNothing);
      expect(find.text(S.errorComparison), findsOneWidget);
      expect(find.text(S.ourErrors), findsOneWidget);
      expect(find.text(S.theirErrors), findsOneWidget);
      expect(find.text(S.pointsGivenTitle), findsNothing);
      expect(find.text(S.pointsReceivedTitle), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text(S.bestPlayers),
        300,
        scrollable: _listOf(DashboardScreen),
      );
      expect(find.text(S.bestPlayers), findsOneWidget);
      expect(find.text(S.mostReliable), findsOneWidget);
      expect(find.text(S.mvp), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.drag(_listOf(DashboardScreen), const Offset(0, 5000));
      await tester.pumpAndSettle();
    }

    final legendTitle = find.text(S.statsLegendTitle);
    await tester.ensureVisible(legendTitle);
    await tester.pumpAndSettle();
    expect(find.text(S.statsLegend.first.$2), findsNothing);
    await tester.tap(legendTitle);
    await tester.pumpAndSettle();
    expect(find.textContaining(S.statsLegend.first.$2), findsOneWidget);
  });

  testWidgets('home shows one empty state until a match is completed', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'Team One');
    final players = [
      for (var number = 1; number <= 6; number++)
        store.addPlayer(name: 'Player $number', number: number),
    ];
    for (final player in players) {
      store.setTeamPlayer(team, player, member: true);
    }
    final match = store.startMatch(
      team: team,
      opponent: 'Opponent',
      settings: const MatchSettings(),
      lineup: [for (final player in players) player.id],
      firstServer: Side.us,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(store: store, child: const DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-stats-empty-state')), findsOneWidget);
    expect(find.text(S.homeStatsEmptyTitle), findsOneWidget);
    expect(find.text(S.homeStatsEmptyBody), findsOneWidget);
    final emptyStateIcon = find.byIcon(Icons.query_stats_rounded);
    expect(tester.widget<Icon>(emptyStateIcon).size, greaterThan(52));
    expect(
      tester.getTopLeft(emptyStateIcon).dy,
      greaterThan(tester.getBottomLeft(find.text(S.homeStatsEmptyBody)).dy),
    );
    expect(find.text(S.currentForm), findsNothing);
    expect(find.text(S.errorComparison), findsNothing);
    expect(find.textContaining(S.playedCount), findsNothing);
    expect(find.text(S.team), findsNothing);
    expect(find.text(S.filterMatch), findsNothing);

    store.finishMatch(match);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-stats-empty-state')), findsNothing);
    expect(find.text(S.currentForm.toUpperCase()), findsOneWidget);
    expect(find.text(S.team), findsOneWidget);
    expect(find.text(S.filterMatch), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'home offers the quick guide until a team has two eligible players',
    (tester) async {
      tester.view
        ..physicalSize = const Size(360, 1400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final store = await AppStore.load();
      store.setLanguage(AppLanguage.en);

      await tester.pumpWidget(
        MaterialApp(
          home: StoreScope(store: store, child: const DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(S.homeGuideButton), findsOneWidget);
      expect(find.text(S.homeGuideHint), findsOneWidget);
      await tester.tap(find.text(S.homeGuideButton));
      await tester.pumpAndSettle();
      expect(find.byType(GuideScreen), findsOneWidget);
      expect(find.text(S.guide), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      final team = store.addTeam(name: 'Team One');
      final players = [
        for (var number = 1; number <= 6; number++)
          store.addPlayer(name: 'Player $number', number: number),
      ];
      for (final player in players.take(1)) {
        store.setTeamPlayer(team, player, member: true);
      }
      await tester.pumpAndSettle();
      expect(find.text(S.homeGuideButton), findsOneWidget);

      store.setTeamPlayer(team, players[1], member: true);
      await tester.pumpAndSettle();
      expect(find.text(S.homeGuideButton), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('home match filter shows the full fixture and opponent', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'Home Team Academy');
    final players = [
      for (var number = 1; number <= 6; number++)
        store.addPlayer(name: 'Player $number', number: number),
    ];
    for (final player in players) {
      store.setTeamPlayer(team, player, member: true);
    }
    final completedMatch = store.startMatch(
      team: team,
      opponent: 'First Match',
      settings: const MatchSettings(),
      lineup: [for (final player in players) player.id],
      firstServer: Side.them,
    );
    store.finishMatch(completedMatch);
    final match = store.startMatch(
      team: team,
      opponent: 'Visiting United',
      settings: const MatchSettings(),
      lineup: [for (final player in players) player.id],
      firstServer: Side.them,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(store: store, child: const DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(S.allCompletedMatches), findsOneWidget);
    final teamField = find.ancestor(
      of: find.text(S.team).first,
      matching: find.byType(InputDecorator),
    );
    final matchField = find.ancestor(
      of: find.text(S.filterMatch).first,
      matching: find.byType(InputDecorator),
    );
    expect(tester.getSize(teamField).height, tester.getSize(matchField).height);

    await tester.tap(find.text(S.allCompletedMatches));
    await tester.pumpAndSettle();
    expect(find.text(store.matchTitle(match)), findsOneWidget);
    expect(find.textContaining(S.inProgress), findsOneWidget);
    await tester.tap(find.text(store.matchTitle(match)));
    await tester.pumpAndSettle();

    expect(find.text(store.matchTitle(match)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('player details stay within the selected team', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final firstTeam = store.addTeam(name: 'Alevin');
    final secondTeam = store.addTeam(name: 'Infantil');
    final players = [
      for (var number = 1; number <= 6; number++)
        store.addPlayer(name: 'Player $number', number: number),
    ];
    for (final player in players) {
      store.setTeamPlayer(firstTeam, player, member: true);
      store.setTeamPlayer(secondTeam, player, member: true);
    }

    for (final team in [firstTeam, secondTeam]) {
      final match = store.startMatch(
        team: team,
        opponent: 'Rivals',
        settings: const MatchSettings(setsToWin: 1, pointsPerSet: 1),
        lineup: [for (final player in players) player.id],
        firstServer: Side.them,
      );
      store.recordPoint(
        match,
        PointType.attackKill,
        playerIds: [players.first.id],
      );
      store.endSet(match);
      store.finishMatch(match);
    }

    await tester.pumpWidget(
      StoreScope(
        store: store,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String?>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alevin').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Player 1'),
      300,
      scrollable: _listOf(DashboardScreen),
    );
    await tester.tap(find.text('Player 1'));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerSkillsRadar), findsOneWidget);
    final playerStatsList = find
        .descendant(
          of: find.byType(PlayerStatsScreen),
          matching: find.byType(ListView),
        )
        .last;
    await tester.scrollUntilVisible(
      find.text(S.playerProgress),
      200,
      scrollable: find
          .descendant(of: playerStatsList, matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text(S.playerProgress), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(S.matchesPlayed),
      200,
      scrollable: find
          .descendant(
            of: find.byType(PlayerStatsScreen),
            matching: find.byType(Scrollable),
          )
          .last,
    );
    final metricsTable = tester.widget<Table>(
      find
          .ancestor(
            of: find.text(S.matchesPlayed),
            matching: find.byType(Table),
          )
          .first,
    );
    final matchesPlayedRow = metricsTable.children.firstWhere((row) {
      final label = (row.children.first as Padding).child as Text;
      return label.data == S.matchesPlayed;
    });
    expect(((matchesPlayedRow.children[1] as Padding).child as Text).data, '1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('teams screen matches each app theme', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    store.addTeam(name: 'Team One');

    for (final theme in AppThemeKind.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(theme),
          home: StoreScope(store: store, child: const TeamsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.navTeams), findsNothing);
      expect(find.text(S.teamsSubtitle), findsOneWidget);
      expect(find.text('Team One'), findsOneWidget);
      expect(find.text(S.teamPlayersCount(0)), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('match history shows compact cards and venue menu', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'A very long home team name');
    final players = [
      for (var i = 1; i <= 6; i++)
        store.addPlayer(name: 'Player $i', number: i),
    ];
    for (final player in players) {
      store.setTeamPlayer(team, player, member: true);
    }
    final match = store.startMatch(
      team: team,
      opponent: 'An equally long opponent name',
      settings: const MatchSettings(setsToWin: 1, pointsPerSet: 1),
      lineup: [for (final player in players) player.id],
      firstServer: Side.them,
    );
    store.recordPoint(match, PointType.unknownWon);
    store.endSet(match);
    store.finishMatch(match);

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(store: store, child: const MatchHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(S.navMatches), findsNothing);
    final card = find.byKey(ValueKey('match-card-${match.id}'));
    expect(find.text('1 ${S.playedCount}'), findsOneWidget);
    expect(find.text(S.newMatch), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('W')), findsOneWidget);
    for (final name in [
      'A very long home team name',
      'An equally long opponent name',
    ]) {
      final teamName = tester.widget<Text>(
        find.descendant(of: card, matching: find.text(name)),
      );
      expect(teamName.maxLines, 1);
      expect(teamName.overflow, TextOverflow.ellipsis);
    }
    expect(find.text(S.setBreakdown.toUpperCase()), findsOneWidget);
    expect(find.textContaining(S.totalPoints), findsOneWidget);

    await tester.tap(
      find.descendant(of: card, matching: find.byTooltip(S.matchActions)),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.text(S.away).last));
    await tester.pumpAndSettle();

    expect(match.isHome, isFalse);
    expect(
      tester.getTopLeft(find.text('An equally long opponent name')).dx,
      lessThan(tester.getTopLeft(find.text('A very long home team name')).dx),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(AppThemeKind.dark),
        home: StoreScope(store: store, child: const MatchHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('match-card-${match.id}')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('players can select a role shown under their default position', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(store: store, child: const PlayersScreen()),
      ),
    );
    expect(find.text(S.navPlayers), findsNothing);
    expect(find.text('0 ${S.navPlayers}'), findsOneWidget);
    await tester.tap(find.text(S.addPlayer));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Jordan');
    await tester.enterText(find.byType(TextFormField).at(1), '12');
    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.positionName(2)).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<PlayerRole?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.playerRoleName(PlayerRole.libero)).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.save));
    await tester.pumpAndSettle();

    final player = store.club.activePlayers.single;
    expect(player.role, PlayerRole.libero);
    expect(find.text(S.noCategory), findsOneWidget);
    expect(find.text('P2 · ${S.defaultPositionTag}'), findsOneWidget);
    expect(find.text(S.playerRoleName(PlayerRole.libero)), findsOneWidget);
    expect(find.text(S.perfectPct), findsOneWidget);
    expect(find.text(S.receptions), findsOneWidget);
    expect(find.text(S.receptionErrors), findsOneWidget);
    expect(find.text('0 ${S.navMatches}'), findsOneWidget);

    store.addPlayer(name: 'Alex', number: 5);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.searchPlayers));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '12');
    await tester.pumpAndSettle();
    expect(find.text('Jordan'), findsOneWidget);
    expect(find.text('Alex'), findsNothing);
  });

  testWidgets('player roster filters by role, team, and jersey number', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final lions = store.addTeam(name: 'Lions');
    final tigers = store.addTeam(name: 'Tigers');
    final libero = store.addPlayer(
      name: 'Mia',
      number: 4,
      birthYear: DateTime.now().year - 13,
      role: PlayerRole.libero,
    );
    final setter = store.addPlayer(
      name: 'Eva',
      number: 8,
      birthYear: DateTime.now().year - 11,
      role: PlayerRole.setter,
    );
    store.setTeamPlayer(lions, libero, member: true);
    store.setTeamPlayer(tigers, setter, member: true);

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(store: store, child: const PlayersScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('${S.playerRoleAbbreviation(PlayerRole.libero)} (1)'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mia'), findsOneWidget);
    expect(find.text('Eva'), findsNothing);

    await tester.tap(find.byTooltip(S.team));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tigers (1)').last);
    await tester.pumpAndSettle();
    expect(find.text('Eva'), findsOneWidget);
    expect(find.text('Mia'), findsNothing);

    await tester.tap(find.byTooltip(S.team));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${S.allTeams} (2)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.searchPlayers));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '4');
    await tester.pumpAndSettle();
    expect(find.text('Mia'), findsOneWidget);
    expect(find.text('Eva'), findsNothing);
  });

  testWidgets(
    'game-scoped player stats hide charts and use selected match totals',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await AppStore.load();
      store.setLanguage(AppLanguage.en);
      final team = store.addTeam(name: 'Lions');
      final players = [
        for (var i = 1; i <= 6; i++)
          store.addPlayer(name: 'Player $i', number: i),
      ];
      for (final player in players) {
        store.setTeamPlayer(team, player, member: true);
      }

      Future<String> createCompletedMatch(String receiver, int rating) async {
        final match = store.startMatch(
          team: team,
          opponent: 'Rivals',
          settings: const MatchSettings(setsToWin: 1, pointsPerSet: 1),
          lineup: [for (final player in players) player.id],
          firstServer: Side.them,
        );
        store.recordReception(match, receiver, rating);
        store.recordPoint(match, PointType.attackKill, playerIds: [receiver]);
        store.endSet(match);
        store.finishMatch(match);
        return match.id;
      }

      final firstMatchId = await createCompletedMatch(players[0].id, 3);
      final secondMatchId = await createCompletedMatch(players[1].id, 1);
      await tester.pumpWidget(
        MaterialApp(
          home: StoreScope(
            store: store,
            child: PlayerStatsScreen(
              playerId: players[0].id,
              playerIds: [players[0].id, players[1].id],
              statsMatchIds: [firstMatchId],
              comparisonMatchIds: [firstMatchId, secondMatchId],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PlayerSkillsRadar), findsNothing);
      expect(find.text(S.skillComparison), findsNothing);
      expect(find.text(S.playerProgress), findsNothing);
      expect(find.text(S.playerProgressLockedTitle), findsNothing);

      await tester.scrollUntilVisible(
        find.text(S.matchesPlayed),
        200,
        scrollable: find
            .descendant(
              of: find.byType(PlayerStatsScreen),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.pumpAndSettle();
      final metricsTable = tester.widget<Table>(
        find
            .ancestor(
              of: find.text(S.matchesPlayed),
              matching: find.byType(Table),
            )
            .first,
      );
      final matchesPlayedRow = metricsTable.children.firstWhere((row) {
        final label = (row.children.first as Padding).child as Text;
        return label.data == S.matchesPlayed;
      });
      expect(
        ((matchesPlayedRow.children[1] as Padding).child as Text).data,
        '1',
      );
      await tester.scrollUntilVisible(
        find.text(S.perMatch),
        200,
        scrollable: find
            .descendant(
              of: find.byType(PlayerStatsScreen),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<DataTable>(find.byType(DataTable)).rows,
        hasLength(1),
      );
    },
  );

  testWidgets('player stats swipe to adjacent dashboard players', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final players = [
      for (var i = 1; i <= 3; i++)
        store.addPlayer(
          name: 'Player $i',
          number: i,
          role: i == 2 ? PlayerRole.setter : null,
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(
          store: store,
          child: PlayerStatsScreen(
            playerId: players[1].id,
            playerIds: [for (final player in players) player.id],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#2 Player 2'), findsNWidgets(2));
    expect(find.text(S.skillComparison), findsOneWidget);
    expect(find.text(S.teamAverage), findsOneWidget);
    expect(find.text(S.playerRoleName(PlayerRole.setter)), findsOneWidget);
    expect(find.byType(PlayerSkillsRadar), findsWidgets);
    expect(find.byType(StatGrid), findsNothing);
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('#3 Player 3'), findsNWidgets(2));
    expect(find.text(S.playerRoleName(PlayerRole.setter)), findsNothing);
    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('#2 Player 2'), findsNWidgets(2));
    expect(find.text(S.playerRoleName(PlayerRole.setter)), findsOneWidget);
  });

  testWidgets('tapping a radar point shows player and team values', (
    tester,
  ) async {
    const skills = [
      (
        label: 'Reception average',
        player: 8.0,
        average: 4.0,
        playerText: '2.00',
        averageText: '1.00',
      ),
      (
        label: 'RCS',
        player: 5.0,
        average: 5.0,
        playerText: '5.00',
        averageText: '5.00',
      ),
      (
        label: 'Quality',
        player: 60.0,
        average: 60.0,
        playerText: '60%',
        averageText: '60%',
      ),
      (
        label: 'Serve efficiency',
        player: 10.0,
        average: 10.0,
        playerText: '10%',
        averageText: '10%',
      ),
      (
        label: 'ACS',
        player: 3.0,
        average: 3.0,
        playerText: '3.00',
        averageText: '3.00',
      ),
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlayerSkillsRadar(
            skills: skills,
            playerName: 'Player A',
            averageLabel: 'Team average',
          ),
        ),
      ),
    );

    final radar = find.byType(PlayerSkillsRadar);
    final origin = tester.getTopLeft(radar);
    final size = tester.getSize(radar);
    final radius = math.min(size.width * 0.32, 340 * 0.32);
    await tester.tapAt(
      Offset(origin.dx + size.width / 2, origin.dy + 5 + 340 / 2 - radius),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reception average'), findsOneWidget);
    expect(find.text('2.00'), findsOneWidget);
    expect(find.text('1.00'), findsOneWidget);
  });

  testWidgets('radar player color follows each app theme', (tester) async {
    const skills = [
      (
        label: 'Reception',
        player: 2.0,
        average: 1.0,
        playerText: '2.00',
        averageText: '1.00',
      ),
      (
        label: 'Quality',
        player: 2.0,
        average: 1.0,
        playerText: '2.00',
        averageText: '1.00',
      ),
      (
        label: 'Serve',
        player: 2.0,
        average: 1.0,
        playerText: '2.00',
        averageText: '1.00',
      ),
    ];

    for (final kind in AppThemeKind.values) {
      final theme = buildTheme(kind);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: PlayerSkillsRadar(
              skills: skills,
              playerName: 'Player A',
              averageLabel: 'Team average',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final legendRow = find
          .ancestor(of: find.text('Player A'), matching: find.byType(Row))
          .first;
      final swatch = tester.widget<Container>(
        find.descendant(of: legendRow, matching: find.byType(Container)).first,
      );
      final decoration = swatch.decoration! as BoxDecoration;
      expect(decoration.color, theme.colorScheme.primary);
    }
  });

  testWidgets('free points use totals and aligned error breakdowns', (
    tester,
  ) async {
    final team = TeamStats()
      ..serviceErrors = 2
      ..attackErrors = 3
      ..receptionErrors = 1
      ..otherErrors = 4
      ..oppAces = 11
      ..oppServiceErrors = 2
      ..oppAttackErrors = 3
      ..oppOtherErrors = 1;

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: FreePointsSections(team))),
    );

    expect(find.byType(Card), findsNWidgets(2));
    expect(find.text(S.pointsGivenTitle), findsOneWidget);
    expect(find.text(S.pointsReceivedTitle), findsOneWidget);
    expect(find.text(S.totalFreePoints), findsNWidgets(2));
    expect(find.text('21'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);

    final givenCard = find.ancestor(
      of: find.text(S.pointsGivenTitle),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: givenCard, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: givenCard, matching: find.text('3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: givenCard, matching: find.text('1 + 11')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: givenCard, matching: find.text('4')),
      findsOneWidget,
    );

    final receivedCard = find.ancestor(
      of: find.text(S.pointsReceivedTitle),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: receivedCard, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: receivedCard, matching: find.text('3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: receivedCard, matching: find.text('1')),
      findsOneWidget,
    );
  });

  testWidgets('away live match keeps our team and controls on the left', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1236, 2100)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'Team A');
    final lineup = [
      for (var i = 1; i <= 6; i++)
        store.addPlayer(name: 'Player $i', number: i, defaultPosition: i).id,
    ];
    for (final player in store.club.players) {
      store.setTeamPlayer(team, player, member: true);
    }
    final match = store.startMatch(
      team: team,
      opponent: 'Opponent',
      settings: store.defaultSettings,
      lineup: lineup,
      firstServer: Side.them,
      isHome: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(
          store: store,
          child: LiveMatchScreen(matchId: match.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getCenter(find.text('Team A').first).dx,
      lessThan(tester.getCenter(find.text('Opponent').first).dx),
    );
    expect(
      tester.getCenter(find.text(S.ourPoint)).dx,
      lessThan(tester.getCenter(find.text(S.theirPoint)).dx),
    );
  });

  testWidgets('live match: recording a point updates the scoreboard', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1236, 2100)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'Team A');
    for (var i = 1; i <= 6; i++) {
      final p = store.addPlayer(
        name: 'Player $i',
        number: i,
        defaultPosition: i,
      );
      store.setTeamPlayer(team, p, member: true);
    }

    await tester.pumpWidget(VolleyStatsApp(store: store));
    await tester.tap(find.text('New match'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Start match'),
      200,
      scrollable: _listOf(SetupScreen),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start match'));
    await tester.pumpAndSettle();

    expect(find.text('Set 1 · Rotation 1'), findsOneWidget);
    expect(find.byType(VoiceButton), findsNothing);
    final m = store.activeMatches.single;

    await tester.scrollUntilVisible(
      find.text('Substitution (0/6)'),
      200,
      scrollable: _listOf(LiveMatchScreen),
    );
    await tester.scrollUntilVisible(
      find.byTooltip('Record timeout for Team A'),
      200,
      scrollable: _listOf(LiveMatchScreen),
    );
    await tester.ensureVisible(find.byTooltip('Record timeout for Team A'));
    await tester.pumpAndSettle();
    final timeoutLabels = find.text(S.timeoutWithRemaining(2));
    expect(timeoutLabels, findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text(S.cards)).dy,
      greaterThan(tester.getBottomRight(timeoutLabels.at(1)).dy),
    );
    await tester.tap(find.byTooltip('Record timeout for Team A'));
    await tester.pumpAndSettle();
    expect(m.events.last.kind, EventKind.timeout);
    expect(m.events.last.timeoutSide, Side.us);
    expect(store.stateOf(m).score.us, 0);
    OutlinedButton timeoutButton(String label) => tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(find.text(S.timeoutWithRemaining(1)), findsOneWidget);
    expect(find.text(S.timeoutWithRemaining(2)), findsOneWidget);
    expect(timeoutButton(S.timeoutWithRemaining(1)).onPressed, isNull);
    expect(timeoutButton(S.timeoutWithRemaining(2)).onPressed, isNull);

    store.recordPoint(m, PointType.unknownWon);
    await tester.pumpAndSettle();
    expect(timeoutButton(S.timeoutWithRemaining(1)).onPressed, isNotNull);
    expect(timeoutButton(S.timeoutWithRemaining(2)).onPressed, isNotNull);
    store.undo(m);
    await tester.pumpAndSettle();
    expect(timeoutButton(S.timeoutWithRemaining(1)).onPressed, isNull);
    expect(timeoutButton(S.timeoutWithRemaining(2)).onPressed, isNull);

    await tester.scrollUntilVisible(
      find.text(S.cards),
      200,
      scrollable: _listOf(LiveMatchScreen),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.cards));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Yellow card · Opponent player'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Yellow card · Opponent player'));
    await tester.pumpAndSettle();
    expect(m.events.last.cardType, CardType.yellow);
    expect(m.events.last.cardSide, Side.them);
    expect(m.events.last.cardIsPlayer, isTrue);

    await tester.scrollUntilVisible(
      find.text('Opp block out'),
      200,
      scrollable: _listOf(LiveMatchScreen),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Opp att. err'));
    await tester.pumpAndSettle();

    expect(store.stateOf(store.activeMatches.single).score.us, 1);
    expect(
      store.activeMatches.single.events.last.pointType,
      PointType.oppAttackError,
    );

    await tester.tap(find.text('Opp block out'));
    await tester.pumpAndSettle();
    expect(store.stateOf(m).score.them, 1);
    expect(m.events.last.pointType, PointType.blockOut);
    expect(find.text('Recent events'), findsNothing);

    await tester.drag(_listOf(LiveMatchScreen), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Set 1 · 0–0').hitTestable(), findsNothing);
    await tester.drag(_listOf(LiveMatchScreen), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Set 1 · 0–0').hitTestable(), findsOneWidget);
  });

  testWidgets('voice is a paid feature: switched off and locked until bought', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);

    await tester.pumpWidget(VolleyStatsApp(store: store));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Voice recognition'),
      200,
      scrollable: _listOf(SettingsScreen),
    );

    final voice = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Voice recognition'),
    );
    expect(voice.value, isFalse);
    expect(voice.onChanged, isNull);
    expect(find.text('Allow online voice recognition'), findsNothing);
  });

  testWidgets('settings highlights the selected theme in both appearances', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);

    for (final kind in AppThemeKind.values) {
      store.setTheme(kind);
      final theme = buildTheme(kind);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: StoreScope(store: store, child: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final selectedThemeTile = tester.widget<ListTile>(
        find.ancestor(
          of: find.text(S.themeName(kind)),
          matching: find.byType(ListTile),
        ),
      );
      expect(selectedThemeTile.selected, isTrue);
      expect(
        selectedThemeTile.selectedTileColor,
        theme.colorScheme.secondaryContainer,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('settings lists the configured Premium benefits', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);

    await tester.pumpWidget(VolleyStatsApp(store: store));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(
        S.premiumTeams(AppStore.freeTeams, AppStore.freePlayersPerTeam),
      ),
      200,
      scrollable: _listOf(SettingsScreen),
    );

    if (voiceSupported) expect(find.text(S.premiumVoice), findsOneWidget);
    expect(find.text(S.premiumProgress), findsOneWidget);
    expect(
      find.text(
        S.premiumTeams(AppStore.freeTeams, AppStore.freePlayersPerTeam),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
