import 'package:flutter/material.dart';

import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/data/store_backend.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/models/match.dart';
import 'package:volleyball_stats/ui/screens/live_match_screen.dart';
import 'package:volleyball_stats/ui/store_scope.dart';
import 'package:volleyball_stats/ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  S.lang = AppLanguage.es;

  final backend = await PrefsBackend.open();
  await backend.clear();
  final store = await AppStore.load(backend);
  store.setLanguage(AppLanguage.es);

  final team = store.addTeam(name: 'Halcones');
  final players = [
    for (var number = 1; number <= 6; number++)
      store.addPlayer(
        name: 'Jugador $number',
        number: number,
        defaultPosition: number,
      ),
  ];
  for (final player in players) {
    store.setTeamPlayer(team, player, member: true);
  }
  final match = store.startMatch(
    team: team,
    opponent: 'Cuervos',
    settings: const MatchSettings(),
    lineup: [for (final player in players) player.id],
    firstServer: Side.them,
  );

  runApp(
    StoreScope(
      store: store,
      child: MaterialApp(
        theme: buildTheme(AppThemeKind.classic),
        home: LiveMatchScreen(matchId: match.id),
      ),
    ),
  );
}
