import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/main.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/ui/screens/live_match_screen.dart';
import 'package:volleyball_stats/ui/screens/player_stats_screen.dart';
import 'package:volleyball_stats/ui/screens/settings_screen.dart';
import 'package:volleyball_stats/ui/screens/setup_screen.dart';
import 'package:volleyball_stats/ui/store_scope.dart';
import 'package:volleyball_stats/voice/voice_button.dart';

Finder _listOf(Type screen) =>
    find.descendant(of: find.byType(screen), matching: find.byType(Scrollable)).first;

void main() {
  testWidgets('player stats swipe to adjacent dashboard players', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final players = [for (var i = 1; i <= 3; i++) store.addPlayer(name: 'Player $i', number: i)];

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

    expect(find.text('#2 Player 2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('#3 Player 3'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('#2 Player 2'), findsOneWidget);
  });

  testWidgets('away live match keeps our team and controls on the left', (tester) async {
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

  testWidgets('live match: recording a point updates the scoreboard', (tester) async {
    tester.view
      ..physicalSize = const Size(1236, 2100)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);
    final team = store.addTeam(name: 'Team A');
    for (var i = 1; i <= 6; i++) {
      final p = store.addPlayer(name: 'Player $i', number: i, defaultPosition: i);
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
      find.ancestor(of: find.text(label), matching: find.byType(OutlinedButton)),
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

    await tester.scrollUntilVisible(find.text(S.cards), 200, scrollable: _listOf(LiveMatchScreen));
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
    expect(store.activeMatches.single.events.last.pointType, PointType.oppAttackError);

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

  testWidgets('voice is a paid feature: switched off and locked until bought', (tester) async {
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
}
