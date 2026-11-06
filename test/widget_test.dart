import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/main.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/ui/screens/live_match_screen.dart';
import 'package:volleyball_stats/ui/screens/settings_screen.dart';
import 'package:volleyball_stats/ui/screens/setup_screen.dart';
import 'package:volleyball_stats/voice/voice_button.dart';

Finder _listOf(Type screen) =>
    find.descendant(of: find.byType(screen), matching: find.byType(Scrollable)).first;

void main() {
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
    await tester.scrollUntilVisible(find.text('Start match'), 200,
        scrollable: _listOf(SetupScreen));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start match'));
    await tester.pumpAndSettle();

    expect(find.text('Set 1 · Rotation 1'), findsOneWidget);
    expect(find.byType(VoiceButton), findsNothing);
    await tester.scrollUntilVisible(find.text('Opp block out'), 200,
        scrollable: _listOf(LiveMatchScreen));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Opp att. err'));
    await tester.pumpAndSettle();

    expect(store.stateOf(store.activeMatches.single).score.us, 1);
    expect(store.activeMatches.single.events.last.pointType, PointType.oppAttackError);

    await tester.tap(find.text('Opp block out'));
    await tester.pumpAndSettle();
    final m = store.activeMatches.single;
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
    await tester.scrollUntilVisible(find.text('Voice recognition'), 200,
        scrollable: _listOf(SettingsScreen));

    final voice = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Voice recognition'));
    expect(voice.value, isFalse);
    expect(voice.onChanged, isNull);
    expect(find.text('Allow online voice recognition'), findsNothing);
  });
}
