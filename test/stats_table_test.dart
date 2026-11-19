import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/logic/match_engine.dart';
import 'package:volleyball_stats/logic/stats.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/models/match.dart';
import 'package:volleyball_stats/models/match_event.dart';
import 'package:volleyball_stats/models/team.dart';
import 'package:volleyball_stats/ui/theme.dart';
import 'package:volleyball_stats/ui/widgets/set_analysis.dart';
import 'package:volleyball_stats/ui/widgets/stats_widgets.dart';

DataTable _numberHeaderTable(WidgetTester tester) => tester
    .widgetList<DataTable>(find.byType(DataTable))
    .firstWhere((table) => table.columns.length > 1 && table.rows.isEmpty);

DataTable _numberRowsTable(WidgetTester tester) => tester
    .widgetList<DataTable>(find.byType(DataTable))
    .firstWhere((table) => table.columns.length > 1 && table.rows.isNotEmpty);

void main() {
  test('team statistics omit reception contribution score', () {
    final items = teamStatItems(TeamStats());

    expect(
      items.map((item) => item.$1),
      isNot(contains(S.receptionContributionScore)),
    );
  });

  testWidgets('player column stays visible while the stats scroll sideways', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final players = [
      Player(id: 'a', name: 'Ana', number: 7, role: PlayerRole.setter),
      Player(id: 'b', name: 'Eva', number: 12, role: PlayerRole.libero),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlayerStatsTable(players: players, report: StatsReport()),
          ),
        ),
      ),
    );

    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(-2000, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('#7').hitTestable(), findsOneWidget);
    expect(
      find.text(S.playerRoleAbbreviation(PlayerRole.setter)).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.text(S.playerRoleAbbreviation(PlayerRole.libero)).hitTestable(),
      findsOneWidget,
    );
    expect(find.text('Eva').hitTestable(), findsOneWidget);
    expect(find.text(S.colInv).hitTestable(), findsOneWidget);
  });

  testWidgets('table headings stay fixed while its rows scroll', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final players = [
      for (var number = 1; number <= 20; number++)
        Player(id: '$number', name: 'Player $number', number: number),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlayerStatsTable(players: players, report: StatsReport()),
          ),
        ),
      ),
    );

    final header = find.text(S.colPlayer);
    final pointsHeader = find.text(S.colPts);
    final headerTop = tester.getTopLeft(header).dy;
    final pointsHeaderTop = tester.getTopLeft(pointsHeader).dy;
    final firstRowTop = tester.getTopLeft(find.text('#1')).dy;
    final rowsScroll = find
        .descendant(
          of: find.byType(PlayerStatsTable),
          matching: find.byType(SingleChildScrollView),
        )
        .at(1);

    await tester.drag(rowsScroll, const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(header).dy, headerTop);
    expect(tester.getTopLeft(pointsHeader).dy, pointsHeaderTop);
    expect(tester.getTopLeft(find.text('#1')).dy, lessThan(firstRowTop));
    expect(header.hitTestable(), findsOneWidget);
    expect(pointsHeader.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('role palettes use distinct colors in every app theme', () {
    for (final kind in AppThemeKind.values) {
      final palette = buildTheme(kind).extension<PlayerRolePalette>()!;
      expect(
        PlayerRole.values.map(palette.color).toSet(),
        hasLength(PlayerRole.values.length),
      );
    }
  });

  testWidgets(
    'tapping a header sorts ascending, tapping again sorts descending',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await AppStore.load();
      final team = store.addTeam(name: 'Lions');
      final ids = [
        for (var i = 1; i <= 6; i++) store.addPlayer(name: 'P$i', number: i).id,
      ];
      for (final p in store.club.players) {
        store.setTeamPlayer(team, p, member: true);
      }
      final m = store.startMatch(
        team: team,
        opponent: 'Rivals',
        settings: store.defaultSettings,
        lineup: ids,
        firstServer: Side.us,
      );
      // Points: #3 scores 2, #5 scores 1, the rest 0.
      store.recordPoint(m, PointType.attackKill, playerIds: [ids[2]]);
      store.recordPoint(m, PointType.attackKill, playerIds: [ids[2]]);
      store.recordPoint(m, PointType.attackKill, playerIds: [ids[4]]);
      final players = store.club.players.toList();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlayerStatsTable(
                players: players,
                report: computeStats([m]),
              ),
            ),
          ),
        ),
      );

      List<String> order() {
        final tops = {
          for (final n in [1, 2, 3, 4, 5, 6])
            n: tester.getTopLeft(find.text('#$n')).dy,
        };
        return (tops.keys.toList()
              ..sort((a, b) => tops[a]!.compareTo(tops[b]!)))
            .map((n) => '#$n')
            .toList();
      }

      await tester.tap(find.text(S.colPts));
      await tester.pumpAndSettle();
      expect(order().take(1), ['#1']);
      expect(order().skip(4), ['#5', '#3']);

      await tester.tap(find.text(S.colPts));
      await tester.pumpAndSettle();
      expect(order().take(2), ['#3', '#5']);

      await tester.tap(find.text(S.colPlayer));
      await tester.pumpAndSettle();
      expect(order(), ['#1', '#2', '#3', '#4', '#5', '#6']);

      await tester.tap(find.text(S.colPlayer));
      await tester.pumpAndSettle();
      expect(order(), ['#6', '#5', '#4', '#3', '#2', '#1']);
    },
  );

  testWidgets('other-error columns come last and show share of team errors', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    final team = store.addTeam(name: 'Lions');
    final players = [
      for (var i = 1; i <= 6; i++) store.addPlayer(name: 'P$i', number: i),
    ];
    for (final player in players) {
      store.setTeamPlayer(team, player, member: true);
    }
    final match = store.startMatch(
      team: team,
      opponent: 'Rivals',
      settings: const MatchSettings(pointsPerSet: 50),
      lineup: [for (final player in players) player.id],
      firstServer: Side.them,
    );
    final receiverId = store.stateOf(match).rotation[4];
    store.recordReception(match, receiverId, 0);
    for (var i = 0; i < 8; i++) {
      store.recordPoint(
        match,
        PointType.otherError,
        playerIds: [players[0].id],
      );
    }
    for (var i = 0; i < 24; i++) {
      store.recordPoint(
        match,
        PointType.otherError,
        playerIds: [players[1].id],
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlayerStatsTable(
              players: players,
              report: computeStats([match]),
            ),
          ),
        ),
      ),
    );

    final numberTable = _numberRowsTable(tester);
    final labels = [
      for (final column in _numberHeaderTable(tester).columns)
        (column.label as Text).data,
    ];
    final receptionColumn = labels.indexOf(S.colRec);
    final errorColumn = labels.indexOf(S.colRE);
    final qualityColumn = labels.indexOf(S.colQ);
    final rcsColumn = labels.indexOf(S.colRcs);
    final otherErrorColumn = labels.indexOf(S.colOE);
    final otherErrorPctColumn = labels.indexOf(S.colOEPct);
    final involvementColumn = labels.indexOf(S.colInv);
    final reliabilityColumn = labels.indexOf(S.colReliability);
    final playerWith8ErrorsRow = players.indexWhere(
      (player) => player.id == players[0].id,
    );
    final playerWith24ErrorsRow = players.indexWhere(
      (player) => player.id == players[1].id,
    );
    final zeroErrorRow = players.indexWhere(
      (player) => player.id == players[2].id,
    );
    final receiverRow = players.indexWhere((player) => player.id == receiverId);
    expect(errorColumn, receptionColumn + 1);
    expect(rcsColumn, qualityColumn + 1);
    expect(otherErrorColumn, rcsColumn + 1);
    expect(otherErrorColumn, numberTable.columns.length - 4);
    expect(otherErrorPctColumn, numberTable.columns.length - 3);
    expect(involvementColumn, numberTable.columns.length - 2);
    expect(reliabilityColumn, numberTable.columns.length - 1);
    expect(labels.last, S.colReliability);
    expect(
      (numberTable.rows[playerWith8ErrorsRow].cells[otherErrorColumn].child
              as Text)
          .data,
      '8',
    );
    expect(
      (numberTable.rows[playerWith8ErrorsRow].cells[otherErrorPctColumn].child
              as Text)
          .data,
      '25.0%',
    );
    expect(
      (numberTable.rows[playerWith8ErrorsRow].cells[reliabilityColumn].child
              as Text)
          .data,
      '75.0%',
    );
    expect(
      (numberTable.rows[playerWith24ErrorsRow].cells[reliabilityColumn].child
              as Text)
          .data,
      '25.0%',
    );
    expect(
      (numberTable.rows[receiverRow].cells[errorColumn].child as Text).data,
      '1',
    );
    expect(
      (numberTable.rows[receiverRow].cells[rcsColumn].child as Text).data,
      '0.00',
    );
    expect(
      (numberTable.rows[zeroErrorRow].cells[otherErrorColumn].child as Text)
          .data,
      '0',
    );
    expect(
      (numberTable.rows[zeroErrorRow].cells[reliabilityColumn].child as Text)
          .data,
      '100.0%',
    );
  });

  testWidgets('player table displays and sorts by attack contribution score', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    final team = store.addTeam(name: 'Lions');
    final players = [
      for (var i = 1; i <= 6; i++)
        store.addPlayer(name: 'Player $i', number: i),
    ];
    for (final player in players) {
      store.setTeamPlayer(team, player, member: true);
    }
    final match = store.startMatch(
      team: team,
      opponent: 'Rivals',
      settings: const MatchSettings(pointsPerSet: 50),
      lineup: [for (final player in players) player.id],
      firstServer: Side.us,
    );
    store.recordPoint(match, PointType.attackKill, playerIds: [players[0].id]);
    for (var i = 0; i < 10; i++) {
      store.recordPoint(
        match,
        PointType.attackKill,
        playerIds: [players[1].id],
      );
    }
    for (var i = 0; i < 2; i++) {
      store.recordAttackAttempt(match, players[1].id);
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlayerStatsTable(
              players: players,
              report: computeStats([match]),
            ),
          ),
        ),
      ),
    );

    DataTable table() => _numberRowsTable(tester);
    final acsColumn = _numberHeaderTable(tester).columns
        .indexWhere((column) => (column.label as Text).data == S.colAcs);
    expect(acsColumn, greaterThan(0));
    expect((table().rows[1].cells[acsColumn].child as Text).data, '2.89');

    await tester.tap(find.text(S.colAcs));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.colAcs));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('#2')).dy,
      lessThan(tester.getTopLeft(find.text('#1')).dy),
    );
  });

  testWidgets(
    'player table shows involvement by recorded rally participation',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await AppStore.load();
      final team = store.addTeam(name: 'Lions');
      final players = [
        for (var i = 1; i <= 7; i++) store.addPlayer(name: 'P$i', number: i),
      ];
      for (final player in players) {
        store.setTeamPlayer(team, player, member: true);
      }
      final match = store.startMatch(
        team: team,
        opponent: 'Rivals',
        settings: store.defaultSettings,
        lineup: [for (final player in players.take(6)) player.id],
        firstServer: Side.us,
      );
      final replaced = match.currentSet.startingLineup.first;
      final substitute = players.last.id;
      store.recordPoint(match, PointType.unknownWon);
      store.substitute(match, outId: replaced, inId: substitute);
      store.recordPoint(match, PointType.unknownWon);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlayerStatsTable(
                players: players,
                report: computeStats([match]),
              ),
            ),
          ),
        ),
      );

      final table = _numberRowsTable(tester);
      final labels = [
        for (final column in _numberHeaderTable(tester).columns)
          (column.label as Text).data,
      ];
      expect(labels[labels.length - 2], S.colInv);
      expect(labels.last, S.colReliability);
      final involvementColumn = labels.indexOf(S.colInv);
      Text cellFor(String playerId) {
        final row = players.indexWhere((player) => player.id == playerId);
        return table.rows[row].cells[involvementColumn].child as Text;
      }

      expect(cellFor(replaced).data, '50.0%');
      expect(cellFor(substitute).data, '50.0%');
      expect(cellFor(match.currentSet.startingLineup[1]).data, '100.0%');
      expect(cellFor(players[5].id).data, '100.0%');
    },
  );

  testWidgets('point history is one line that scrolls under fixed team names', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // 45 alternating points, ending 23-22.
    var us = 0, them = 0;
    final points = <SetPoint>[
      for (var i = 0; i < 45; i++)
        if (i.isEven)
          (winner: Side.us, score: Score(++us, them), rotation: 1, p1: 'a')
        else
          (winner: Side.them, score: Score(us, ++them), rotation: 1, p1: 'a'),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PointHistory(
            points: points,
            timeouts: [
              (side: Side.us, score: const Score(0, 0)),
              (side: Side.them, score: const Score(1, 0)),
            ],
            cards: [
              (type: CardType.yellow, side: Side.us, score: const Score(1, 0)),
              (type: CardType.red, side: Side.them, score: const Score(1, 0)),
              (
                type: CardType.expulsion,
                side: Side.us,
                score: const Score(1, 0),
              ),
              (
                type: CardType.disqualification,
                side: Side.them,
                score: const Score(1, 0),
              ),
            ],
            teamName: 'Lions',
            opponent: 'Rivals',
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.access_time), findsNWidgets(2));
    expect(find.text('T'), findsNothing);
    expect(find.text('R'), findsNothing);
    expect(find.text(S.timeouts), findsNothing);
    expect(find.text(S.cardMarkers), findsNothing);
    final timeoutIcons = find.byIcon(Icons.access_time);
    expect(tester.widget<Icon>(timeoutIcons.first).size, 16);
    expect(
      tester.getCenter(timeoutIcons.first).dy,
      closeTo(tester.getCenter(find.text('Lions')).dy, 0.1),
    );
    expect(
      tester.getCenter(timeoutIcons.last).dy,
      closeTo(tester.getCenter(find.text('Rivals')).dy, 0.1),
    );
    for (final card in [
      'Yellow card',
      'Red card',
      'Expulsion',
      'Disqualification',
    ]) {
      expect(
        find.byTooltip(
          '$card: ${card == 'Yellow card' || card == 'Expulsion' ? 'Lions' : 'Rivals'}',
        ),
        findsOneWidget,
      );
    }
    for (final card in ['Expulsion: Lions', 'Disqualification: Rivals']) {
      expect(
        find.descendant(
          of: find.byTooltip(card),
          matching: find.byType(Container),
        ),
        findsNWidgets(2),
      );
    }
    // One line: every running score appears exactly once per side.
    expect(find.text('1'), findsNWidgets(2));
    expect(find.text('23').hitTestable(), findsNothing);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-2000, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lions').hitTestable(), findsOneWidget);
    expect(find.text('Rivals').hitTestable(), findsOneWidget);
    expect(find.text('23').hitTestable(), findsOneWidget);
  });

  testWidgets('point history gives each timeout and card its own column', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PointHistory(
            points: [
              (winner: Side.us, score: const Score(1, 0), rotation: 1, p1: 'a'),
            ],
            timeouts: [(side: Side.us, score: const Score(1, 0))],
            cards: [
              (type: CardType.yellow, side: Side.us, score: const Score(1, 0)),
            ],
            teamName: 'Lions',
            opponent: 'Rivals',
          ),
        ),
      ),
    );

    final pointX = tester.getCenter(find.text('1')).dx;
    final timeoutX = tester.getCenter(find.byIcon(Icons.access_time)).dx;
    final cardX = tester.getCenter(find.byTooltip('Yellow card: Lions')).dx;
    expect(timeoutX - pointX, closeTo(40, 0.1));
    expect(cardX - timeoutX, closeTo(40, 0.1));
  });
}
