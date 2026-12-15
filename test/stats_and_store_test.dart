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

Future<(AppStore, VolleyMatch)> newMatch({
  Side firstServer = Side.them,
  int firstServerPosition = 1,
  MatchSettings settings = const MatchSettings(),
  int bench = 0,
}) async {
  final store = await AppStore.load();
  final team = store.addTeam(name: 'Team');
  final ids = [
    for (var i = 1; i <= settings.playersOnCourt + bench; i++)
      store.addPlayer(name: 'P$i', number: i).id,
  ];
  for (final p in store.club.players) {
    store.setTeamPlayer(team, p, member: true);
  }
  final m = store.startMatch(
    team: team,
    opponent: 'Rivals',
    settings: settings,
    lineup: ids.take(settings.playersOnCourt).toList(),
    firstServer: firstServer,
    firstServerPosition: firstServerPosition,
  );
  return (store, m);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('free version: up to 2 teams and 14 players per team', () async {
    final store = await AppStore.load();
    final team = store.addTeam(name: 'A');
    expect(store.canAddTeam, isTrue);
    store.addTeam(name: 'B');
    expect(store.canAddTeam, isFalse);
    for (var i = 1; i <= 14; i++) {
      expect(store.canAddPlayerTo(team), isTrue);
      store.setTeamPlayer(
        team,
        store.addPlayer(name: 'P$i', number: i),
        member: true,
      );
    }
    expect(store.canAddPlayerTo(team), isFalse);
  });

  test(
    'match insights pair receptions with their rally and count serve state',
    () async {
      final (store, match) = await newMatch(firstServer: Side.them);
      final receiver = store.stateOf(match).rotation.first;
      store.recordReception(match, receiver, 2);
      store.recordPoint(match, PointType.unknownWon);
      store.recordPoint(match, PointType.unknownWon);
      store.recordPoint(match, PointType.unknownLost);
      store.recordReception(match, store.stateOf(match).rotation.first, 1);
      store.recordPoint(match, PointType.unknownLost);

      final insights = computeMatchInsights(match);

      expect(insights.sideOut.opportunities, 2);
      expect(insights.sideOut.wins, 1);
      expect(insights.breakPoint.opportunities, 2);
      expect(insights.breakPoint.wins, 1);
      expect(insights.reception.attempts, [0, 1, 1, 0]);
      expect(insights.reception.wins, [0, 0, 1, 0]);
      expect(insights.rotations[1]?.wins, 1);
      expect(insights.rotations[2]?.wins, 1);
      expect(insights.rotations[2]?.losses, 2);
    },
  );

  test('category from birth year; new season re-evaluates everyone', () async {
    final store = await AppStore.load();
    final p = store.addPlayer(name: 'Ana', number: 5, birthYear: 2015);
    store.reassignCategories(year: 2026);
    expect(p.categoryId, 'alevin');
    final changed = store.reassignCategories(year: 2027);
    expect(changed, 1);
    expect(p.categoryId, 'infantil');
  });

  test(
    'player role persists and older player data defaults to no role',
    () async {
      final store = await AppStore.load();
      final player = store.addPlayer(
        name: 'Ana',
        number: 5,
        role: PlayerRole.libero,
      );

      expect(
        (await AppStore.load()).club.playerById(player.id)?.role,
        PlayerRole.libero,
      );

      store.updatePlayer(
        player,
        name: player.name,
        number: player.number,
        role: PlayerRole.setter,
      );
      expect(
        (await AppStore.load()).club.playerById(player.id)?.role,
        PlayerRole.setter,
      );
      expect(
        Player.fromJson({'id': 'old', 'name': 'Old', 'number': 1}).role,
        isNull,
      );
    },
  );

  test('players can play in their category or older, never younger', () async {
    final store = await AppStore.load();
    final alevin = store.addPlayer(name: 'Young', number: 1, birthYear: 2015);
    final infantil = store.addPlayer(name: 'Old', number: 2, birthYear: 2013);
    store.reassignCategories(year: 2026);
    final alevinTeam = store.addTeam(name: 'A', categoryId: 'alevin');
    final infantilTeam = store.addTeam(name: 'I', categoryId: 'infantil');

    store.setTeamPlayer(alevinTeam, alevin, member: true);
    store.setTeamPlayer(alevinTeam, infantil, member: true);
    store.setTeamPlayer(infantilTeam, alevin, member: true);
    store.setTeamPlayer(infantilTeam, infantil, member: true);

    expect(alevinTeam.playerIds, [alevin.id]);
    expect(infantilTeam.playerIds, [alevin.id, infantil.id]);
  });

  test('timeouts preserve match state, persist, and undo as events', () async {
    final (store, m) = await newMatch(firstServer: Side.them);
    final playerId = store.stateOf(m).rotation.first;
    store.recordReception(m, playerId, 2);
    final before = store.stateOf(m);

    store.recordTimeout(m, Side.us);

    expect(store.stateOf(m).score, before.score);
    expect(store.stateOf(m).rotation, before.rotation);
    expect(store.stateOf(m).rallyInProgress, isTrue);
    expect(timeoutHistory(m, m.currentSet), [
      (side: Side.us, score: const Score(0, 0)),
    ]);

    final loaded = (await AppStore.load()).matchById(m.id)!;
    expect(loaded.events.last.timeoutSide, Side.us);
    expect(store.undo(m)?.kind, EventKind.timeout);
    expect(store.stateOf(m).rallyInProgress, isTrue);
    expect(timeoutHistory(m, m.currentSet), isEmpty);
  });

  test(
    'timeouts are limited per team and opponent must wait for a point',
    () async {
      final (store, m) = await newMatch();

      expect(store.canRecordTimeout(m, Side.us), isTrue);
      expect(store.canRecordTimeout(m, Side.them), isTrue);
      store.recordTimeout(m, Side.us);
      expect(store.timeoutsUsed(m, Side.us), 1);
      expect(store.canRecordTimeout(m, Side.them), isFalse);
      expect(store.canRecordTimeout(m, Side.us), isFalse);
      expect(() => store.recordTimeout(m, Side.them), throwsStateError);

      store.recordPoint(m, PointType.unknownWon);
      expect(store.canRecordTimeout(m, Side.us), isTrue);
      expect(store.canRecordTimeout(m, Side.them), isTrue);
      store.recordTimeout(m, Side.us);
      expect(store.timeoutsUsed(m, Side.us), 2);
      expect(store.canRecordTimeout(m, Side.us), isFalse);
      expect(() => store.recordTimeout(m, Side.us), throwsStateError);

      store.recordPoint(m, PointType.unknownWon);
      expect(store.canRecordTimeout(m, Side.them), isTrue);
      store.recordTimeout(m, Side.them);
      expect(store.timeoutsUsed(m, Side.them), 1);
      expect(store.canRecordTimeout(m, Side.us), isFalse);

      store.endSet(m);
      store.startNextSet(
        m,
        lineup: m.currentSet.startingLineup,
        firstServer: Side.us,
      );
      expect(store.timeoutsUsed(m, Side.us), 0);
      expect(store.timeoutsUsed(m, Side.them), 0);
      expect(store.canRecordTimeout(m, Side.us), isTrue);
      expect(store.canRecordTimeout(m, Side.them), isTrue);
    },
  );

  test('red cards award a point to the other side and update serve', () async {
    final (store, m) = await newMatch(firstServer: Side.them);
    store.recordCard(m, type: CardType.red, side: Side.them);

    expect(store.stateOf(m).score, const Score(1, 0));
    expect(store.stateOf(m).serving, Side.us);
    expect(computeStats([m]).team.totalRallies, 0);
    expect(computeStats([m]).team.serves, 0);
    expect(m.events.last.pointWinner, Side.us);
    expect(cardHistory(m, m.currentSet), [
      (type: CardType.red, side: Side.them, score: const Score(1, 0)),
    ]);
    final loaded = (await AppStore.load()).matchById(m.id)!;
    expect(loaded.events.last.cardType, CardType.red);
    expect(loaded.events.last.cardSide, Side.them);

    store.recordCard(m, type: CardType.yellow, side: Side.us);
    expect(store.stateOf(m).score, const Score(1, 0));
    expect(store.stateOf(m).serving, Side.us);
    expect(cardHistory(m, m.currentSet).last.score, const Score(1, 0));

    final (otherStore, otherMatch) = await newMatch(firstServer: Side.us);
    otherStore.recordCard(otherMatch, type: CardType.red, side: Side.us);
    expect(otherStore.stateOf(otherMatch).score, const Score(0, 1));
    expect(otherStore.stateOf(otherMatch).serving, Side.them);
  });

  test(
    'expulsion replaces a player without using a normal substitution',
    () async {
      final (store, m) = await newMatch(
        firstServer: Side.them,
        settings: const MatchSettings(maxSubsPerSet: 1),
        bench: 2,
      );
      final firstState = store.stateOf(m);
      store.substitute(
        m,
        outId: firstState.rotation.last,
        inId: store.benchFor(m).first.id,
      );
      final before = store.stateOf(m);
      expect(before.substitutions, 1);
      expect(store.canSubstitute(m), isFalse);
      final expelled = before.rotation.first;
      final replacement = store.benchFor(m).first.id;

      store.recordCard(
        m,
        type: CardType.expulsion,
        side: Side.us,
        playerId: expelled,
        replacementId: replacement,
      );

      expect(store.stateOf(m).score, before.score);
      expect(store.stateOf(m).substitutions, 1);
      expect(store.canSubstitute(m), isFalse);
      expect(store.stateOf(m).rotation.first, replacement);
      expect(store.isPlayerExcluded(m, expelled), isTrue);
      expect(store.benchFor(m).map((p) => p.id), isNot(contains(expelled)));
      expect(m.events.last.disciplinarySubstitution, isTrue);

      expect(store.undo(m)?.cardType, CardType.expulsion);
      expect(store.stateOf(m).rotation, before.rotation);
      expect(store.isPlayerExcluded(m, expelled), isFalse);
    },
  );

  test(
    'disqualification prevents a player from starting another set',
    () async {
      final (store, m) = await newMatch(bench: 1);
      final disqualified = store.stateOf(m).rotation.first;
      store.recordCard(
        m,
        type: CardType.disqualification,
        side: Side.us,
        playerId: disqualified,
        replacementId: store.benchFor(m).first.id,
      );
      store.endSet(m);

      expect(
        () => store.startNextSet(
          m,
          lineup: m.currentSet.startingLineup,
          firstServer: Side.us,
        ),
        throwsArgumentError,
      );
      expect(store.isPlayerDisqualified(m, disqualified), isTrue);
    },
  );

  test(
    'players that age out stay listed but are not offered for matches',
    () async {
      final store = await AppStore.load();
      final p = store.addPlayer(name: 'Ana', number: 5, birthYear: 2015);
      store.reassignCategories(year: 2026);
      final team = store.addTeam(name: 'A', categoryId: 'alevin');
      store.setTeamPlayer(team, p, member: true);
      store.reassignCategories(year: 2028);
      expect(store.club.rosterOf(team), [p]);
      expect(store.candidatesFor(team), isEmpty);
    },
  );

  test('attack % = kills / (kills + errors + in-play attempts)', () async {
    final (store, m) = await newMatch(firstServer: Side.us);
    final hitter = store.stateOf(m).rotation[3];
    store.recordAttackAttempt(m, hitter);
    expect(store.canSubstitute(m), isFalse);
    store.recordAttackAttempt(m, hitter);
    store.recordPoint(m, PointType.attackKill, playerIds: [hitter]);
    store.recordPoint(m, PointType.attackError, playerIds: [hitter]);

    final s = computeStats([m]).player(hitter);
    expect(s.attacks, 4);
    expect(s.killPct, 25);
    expect(computeStats([m]).team.attackErrors, 1);
    expect(store.stateOf(m).score, const Score(1, 1));
  });

  test('data from the single-team version is migrated', () async {
    SharedPreferences.setMockInitialValues({
      'team': '{"id":"t1","name":"Old team","players":[{"id":"p1","name":"A","number":1}]}',
      'match_ids': ['m1'],
      'match_m1':
          '{"id":"m1","opponent":"X","setsToWin":3,"status":"completed",'
          '"createdAt":"2026-10-01T10:00:00.000","completedAt":null,"sets":[],"events":[]}',
    });
    final store = await AppStore.load();
    expect(store.club.teams.single.name, 'Old team');
    expect(store.club.teams.single.playerIds, ['p1']);
    expect(store.matches.single.teamId, 't1');
  });

  test('language choice is persisted', () async {
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.es);
    expect(S.navHome, 'Inicio');
    final reloaded = await AppStore.load();
    expect(reloaded.language, AppLanguage.es);
    reloaded.setLanguage(AppLanguage.en);
    expect(S.navHome, 'Home');
  });

  test(
    'player points = kills + aces + blocks, block point to every blocker',
    () async {
      final (store, m) = await newMatch(firstServer: Side.us);
      final rot = store.stateOf(m).rotation;
      final server = rot.first;
      store.recordPoint(m, PointType.serviceAce, playerIds: [server]);
      store.recordPoint(m, PointType.serviceAce, playerIds: [server]);
      store.recordPoint(m, PointType.attackKill, playerIds: [server]);
      store.recordPoint(m, PointType.blockPoint, playerIds: [server, rot[2]]);
      store.recordPoint(m, PointType.oppAttackError);

      final report = computeStats([m]);
      expect(report.player(server).points, 4);
      expect(report.player(rot[2]).points, 1);
      expect(report.team.blocks, 1);
    },
  );

  test('free points given and received; events filtered by player', () async {
    final (store, m) = await newMatch(firstServer: Side.us);
    final rot = store.stateOf(m).rotation;
    final server = rot.first;
    store.recordPoint(m, PointType.serviceAce, playerIds: [server]);
    store.recordPoint(m, PointType.serviceError);
    store.recordPoint(m, PointType.oppServiceError);
    store.recordPoint(m, PointType.attackError, playerIds: [rot[3]]);
    store.recordPoint(m, PointType.oppAttackError);
    store.recordPoint(m, PointType.oppOtherError);
    store.recordPoint(m, PointType.otherError, playerIds: [rot[2]]);
    store.recordPoint(m, PointType.oppAttackKill);

    final t = computeStats([m]).team;
    expect(t.pointsGiven, 3);
    expect(t.pointsReceived, 4);
    expect(t.aces, 1);
    expect(t.otherErrors, 1);
    expect(
      computeStats([m], setNumber: m.currentSet.number).team.otherErrors,
      1,
    );

    expect(m.events.where((e) => e.involves(server)).length, 2);
    expect(
      m.events.where((e) => e.involves(rot[3])).single.pointType,
      PointType.attackError,
    );
    expect(computeStats([m]).player(rot[2]).otherErrors, 1);
  });

  test('player involvement counts only rallies played on court', () async {
    final (store, match) = await newMatch(firstServer: Side.us, bench: 1);
    final startingLineup = match.currentSet.startingLineup;
    final substitute = store.benchFor(match).single.id;

    store.recordPoint(match, PointType.unknownWon);
    store.substitute(match, outId: startingLineup.first, inId: substitute);
    store.recordPoint(match, PointType.unknownWon);

    final report = computeStats([match]);
    expect(report.team.totalRallies, 2);
    expect(report.player(startingLineup.first).ralliesPlayed, 1);
    expect(
      report
          .player(startingLineup.first)
          .involvementPct(report.team.totalRallies),
      50,
    );
    expect(report.player(substitute).ralliesPlayed, 1);
    expect(
      report.player(substitute).involvementPct(report.team.totalRallies),
      50,
    );
    expect(
      report.player(startingLineup[1]).involvementPct(report.team.totalRallies),
      100,
    );
    expect(PlayerStats().involvementPct(0), isNull);
  });

  test('scoring is locked once the set is decided; undo unlocks it', () async {
    final (store, m) = await newMatch(
      firstServer: Side.us,
      settings: const MatchSettings(pointsPerSet: 5),
    );
    for (var i = 0; i < 4; i++) {
      store.recordPoint(m, PointType.unknownWon);
      store.recordPoint(m, PointType.unknownLost);
    }
    // 4–4: needs a two-point lead.
    store.recordPoint(m, PointType.unknownWon);
    expect(store.currentSetWinner(m), isNull);
    store.recordPoint(m, PointType.unknownWon);
    expect(store.currentSetWinner(m), Side.us);
    expect(store.canRecordRally(m), isFalse);
    expect(store.canSubstitute(m), isFalse);
    expect(() => store.recordPoint(m, PointType.unknownWon), throwsStateError);

    store.undo(m);
    expect(store.canRecordRally(m), isTrue);
  });

  test(
    'substitution replaces the player in the same position; undo restores',
    () async {
      final (store, m) = await newMatch(firstServer: Side.us, bench: 2);
      final before = store.stateOf(m).rotation;
      final sub = store.benchFor(m).first.id;

      store.substitute(m, outId: before.first, inId: sub);
      final after = store.stateOf(m);
      expect(after.rotation.first, sub);
      expect(after.rotation.skip(1), before.skip(1));
      expect(after.substitutions, 1);
      expect(m.participantIds(), contains(sub));

      // The substitute now serves from position 1.
      store.recordPoint(m, PointType.serviceAce, playerIds: [sub]);
      expect(computeStats([m]).player(sub).aces, 1);

      store.undo(m);
      store.undo(m);
      expect(store.stateOf(m).rotation, before);
    },
  );

  test(
    'regular substitutions return only as the original starter-substitute pair',
    () async {
      final (store, match) = await newMatch(bench: 2);
      final starter = match.currentSet.startingLineup.first;
      final firstSub = store.benchFor(match).first.id;
      final otherSub = store.benchFor(match).last.id;

      store.substitute(match, outId: starter, inId: firstSub);
      expect(
        () => store.substitute(match, outId: firstSub, inId: otherSub),
        throwsArgumentError,
      );
      store.substitute(match, outId: firstSub, inId: starter);
      expect(
        () => store.substitute(match, outId: starter, inId: otherSub),
        throwsArgumentError,
      );
    },
  );

  test(
    'libero exchanges are role-gated, back-row-only, unlimited, and undoable',
    () async {
      final (store, match) = await newMatch(
        settings: const MatchSettings(maxSubsPerSet: 1),
        bench: 2,
      );
      final lineup = match.currentSet.startingLineup;
      final libero = store.club.playerById(store.benchFor(match).first.id)!;
      store.updatePlayer(
        libero,
        name: libero.name,
        number: libero.number,
        role: PlayerRole.libero,
      );
      expect(
        store.benchFor(match).map((player) => player.id),
        isNot(contains(libero.id)),
      );
      expect(store.liberoExchangeOptions(match), hasLength(3));
      expect(
        store.liberoExchangeOptions(match).map((exchange) => exchange.outId),
        containsAll([lineup[0], lineup[4], lineup[5]]),
      );
      expect(
        () => store.liberoSubstitute(match, outId: lineup[1], inId: libero.id),
        throwsArgumentError,
      );

      final regularSub = store.benchFor(match).first;
      store.substitute(match, outId: lineup[0], inId: regularSub.id);
      expect(store.stateOf(match).substitutions, 1);
      expect(store.canSubstitute(match), isFalse);
      expect(store.canLiberoSubstitute(match), isTrue);

      store.liberoSubstitute(match, outId: lineup[5], inId: libero.id);
      expect(store.stateOf(match).rotation[5], libero.id);
      expect(store.stateOf(match).substitutions, 1);
      expect(store.canLiberoSubstitute(match), isFalse);
      expect(match.participantIds(), contains(libero.id));
      final restored = (await AppStore.load()).matchById(match.id)!;
      expect(
        computeSetState(restored.currentSet, restored.events).activeLiberoId,
        libero.id,
      );

      store.undo(match);
      expect(store.stateOf(match).rotation[5], lineup[5]);
      expect(store.stateOf(match).activeLiberoId, isNull);
      expect(store.stateOf(match).substitutions, 1);
      expect(computeStats([match]).team.substitutions, 1);

      store.liberoSubstitute(match, outId: lineup[5], inId: libero.id);
      store.recordPoint(match, PointType.unknownWon);
      store.recordPoint(match, PointType.unknownLost);
      store.recordPoint(match, PointType.unknownWon);
      expect(store.liberoMustLeaveFrontRow(match), isTrue);
      expect(store.canRecordRally(match), isFalse);
      expect(store.canLiberoSubstitute(match), isTrue);
      final exit = store.liberoExchangeOptions(match).single;
      expect(exit, (outId: libero.id, inId: lineup[5]));
      store.liberoSubstitute(match, outId: exit.outId, inId: exit.inId);
      expect(store.stateOf(match).activeLiberoId, isNull);
      expect(store.stateOf(match).substitutions, 1);
      expect(store.canLiberoSubstitute(match), isFalse);

      store.recordPoint(match, PointType.unknownLost);
      expect(store.canLiberoSubstitute(match), isTrue);
    },
  );

  test(
    'substitutions respect the per-set limit and are blocked mid-rally',
    () async {
      final (store, m) = await newMatch(
        settings: const MatchSettings(maxSubsPerSet: 1),
        bench: 2,
      );
      final rot = store.stateOf(m).rotation;
      store.recordReception(m, rot[4], 2);
      expect(store.canSubstitute(m), isFalse);
      store.recordPoint(m, PointType.unknownLost);

      store.substitute(m, outId: rot[2], inId: store.benchFor(m).first.id);
      expect(store.canSubstitute(m), isFalse);
    },
  );

  test('four-player match rotates through four positions', () async {
    final (store, m) = await newMatch(
      settings: const MatchSettings(playersOnCourt: 4),
    );
    final start = store.stateOf(m).rotation;
    expect(start, hasLength(4));
    store.recordPoint(m, PointType.unknownWon);
    final s = store.stateOf(m);
    expect(s.rotation, [start[1], start[2], start[3], start[0]]);
    expect(s.rotationNumber, 2);
  });

  test('custom points per set and deciding set', () {
    final m = VolleyMatch(
      id: 'm',
      teamId: 't',
      opponent: 'X',
      settings: const MatchSettings(
        setsToWin: 2,
        pointsPerSet: 21,
        pointsLastSet: 11,
      ),
      createdAt: DateTime(2026),
    );
    expect(m.maxSets, 3);
    expect(m.pointsToWinForSet(1), 21);
    expect(m.pointsToWinForSet(3), 11);
  });

  test('away venue puts the selected team second and is saved', () async {
    final (store, match) = await newMatch();

    store.updateMatchVenue(match, isHome: false);

    expect(store.matchTitle(match), 'Rivals vs Team');
    expect(store.scoreByVenue(match, 17, 12), (home: 12, away: 17));
    final reloaded = await AppStore.load();
    expect(reloaded.matches.single.isHome, isFalse);
    expect(reloaded.matchTitle(reloaded.matches.single), 'Rivals vs Team');
  });

  test('stats can be filtered to a single set', () async {
    final (store, m) = await newMatch(
      firstServer: Side.us,
      settings: const MatchSettings(pointsPerSet: 5),
    );
    for (var i = 0; i < 5; i++) {
      store.recordPoint(m, PointType.attackKill);
    }
    store.endSet(m);
    store.startNextSet(
      m,
      lineup: m.sets.first.startingLineup,
      firstServer: Side.them,
    );
    store.recordPoint(m, PointType.blockPoint);

    expect(computeStats([m], setNumber: 1).team.kills, 5);
    expect(computeStats([m], setNumber: 1).team.blocks, 0);
    expect(computeStats([m], setNumber: 2).team.blocks, 1);
    expect(computeStats([m], setNumber: 1).team.setsWon, 1);
    expect(computeStats([m]).team.kills, 5);
  });

  test('matches saved before match settings existed still load', () {
    final m = VolleyMatch.fromJson({
      'id': 'old',
      'opponent': 'X',
      'setsToWin': 2,
      'status': 'completed',
      'createdAt': '2026-10-16T10:00:00.000',
      'completedAt': null,
      'sets': <Object>[],
      'events': <Object>[],
    });
    expect(m.settings.setsToWin, 2);
    expect(m.settings.playersOnCourt, 6);
    expect(m.pointsToWinForSet(3), 15);
    expect(m.isHome, isTrue);
  });

  test('last used match rules become the default', () async {
    await newMatch(
      settings: const MatchSettings(playersOnCourt: 4, pointsPerSet: 15),
    );
    final reloaded = await AppStore.load();
    expect(reloaded.defaultSettings.playersOnCourt, 4);
    expect(reloaded.defaultSettings.pointsPerSet, 15);
  });
  test('reception stats: 0,0,3,3,1,2', () {
    final r = ReceptionStats();
    for (final rating in [0, 0, 3, 3, 1, 2]) {
      r.add(rating);
    }
    expect(r.total, 6);
    expect(r.sum, 9);
    expect(r.positivePct, 50);
    expect(r.perfectPct, closeTo(33.33, 0.01));
    expect(r.average, 1.5);
    expect(r.qualityPct, 50);
    expect(r.contributionScore, closeTo(3.6742346, 0.0001));
  });

  test('reception stats are null (shown as dash) without receptions', () {
    final r = ReceptionStats();
    expect(r.positivePct, isNull);
    expect(r.perfectPct, isNull);
    expect(r.average, isNull);
    expect(r.qualityPct, isNull);
    expect(r.contributionScore, isNull);
  });

  test('serve efficiency = (aces − service errors) ÷ serves', () {
    final s = PlayerStats();
    expect(s.serveEfficiencyPct, isNull);
    s
      ..serves = 30
      ..aces = 3
      ..serviceErrors = 1;
    expect(s.serveEfficiencyPct, closeTo(6.67, 0.01));
    s.serviceErrors = 5;
    expect(s.serveEfficiencyPct, closeTo(-6.67, 0.01));
  });

  test('team serve efficiency uses aggregate serves, aces, and errors', () {
    final team = TeamStats()
      ..serves = 177
      ..aces = 37
      ..serviceErrors = 19;

    expect(team.serveEfficiencyPct, closeTo(10.16949, 0.00001));
  });

  test('attack contribution score rewards production and volume', () {
    final lowVolume = PlayerStats()..kills = 1;
    final highVolume = PlayerStats()
      ..kills = 10
      ..attackAttempts = 2;

    expect(PlayerStats().attackContributionScore, isNull);
    expect(lowVolume.attackContributionScore, 1);
    expect(highVolume.attackContributionScore, closeTo(2.88675, 0.00001));
  });

  test(
    'average player contribution metrics do not use aggregate team volume',
    () {
      final firstReceiver = PlayerStats();
      for (var i = 0; i < 16; i++) {
        firstReceiver.reception.add(2);
      }
      final secondReceiver = PlayerStats();
      for (var i = 0; i < 9; i++) {
        secondReceiver.reception.add(3);
      }
      final noReception = PlayerStats();

      expect(
        averagePlayerMetric([
          firstReceiver,
          secondReceiver,
          noReception,
        ], (stats) => stats.reception.contributionScore),
        8.5,
      );
      expect(
        averagePlayerMetric([
          firstReceiver,
          secondReceiver,
          noReception,
        ], (stats) => stats.attackContributionScore),
        isNull,
      );
    },
  );

  test(
    'reception 0 gives the opponent the point and counts as a reception error',
    () async {
      final (store, m) = await newMatch();
      final receiver = store.stateOf(m).rotation[4];
      store.recordReception(m, receiver, 0);

      expect(store.stateOf(m).score, const Score(0, 1));
      final report = computeStats([m]);
      expect(report.team.receptionErrors, 1);
      expect(report.player(receiver).receptionErrors, 1);
      expect(report.player(receiver).reception.counts[0], 1);
    },
  );

  test('reception errors aggregate across matches', () async {
    final (store, first) = await newMatch();
    final rotation = store.stateOf(first).rotation;
    store.recordReception(first, rotation[4], 0);

    final team = store.teamOf(first)!;
    final lineup = first.currentSet.startingLineup;
    final second = store.startMatch(
      team: team,
      opponent: 'Another rival',
      settings: first.settings,
      lineup: lineup,
      firstServer: Side.them,
    );
    store.recordReception(second, store.stateOf(second).rotation[3], 0);

    final report = computeStats([first, second]);
    expect(report.team.receptionErrors, 2);
    expect(report.team.reception.counts[0], 2);
    expect(report.player(rotation[4]).receptionErrors, 1);
    expect(report.player(store.stateOf(second).rotation[3]).receptionErrors, 1);
  });

  test('opponent aces are separate from our reception errors', () async {
    final (store, match) = await newMatch(firstServer: Side.them);
    final receiver = store.stateOf(match).rotation[4];
    store.recordReception(match, receiver, 0);
    store.recordPoint(match, PointType.oppServiceAce);

    final team = computeStats([match]).team;
    expect(team.receptionErrors, 1);
    expect(team.oppAces, 1);
    expect(team.pointsGiven, 2);
    expect(team.reception.counts[0], 1);
  });

  test('reception then rally outcome; serves credited to position 1', () async {
    final (store, m) = await newMatch();
    final st = store.stateOf(m);
    store.recordReception(m, st.rotation[4], 3);
    expect(store.stateOf(m).canRecordReception, isFalse);
    store.recordPoint(m, PointType.attackKill, playerIds: [st.rotation[3]]);

    // We side-out: rotated, now serving; the new P1 serves an ace.
    final after = store.stateOf(m);
    expect(after.serving, Side.us);
    expect(after.rotation.first, st.rotation[1]);
    store.recordPoint(
      m,
      PointType.serviceAce,
      playerIds: [after.rotation.first],
    );

    final report = computeStats([m]);
    expect(report.team.kills, 1);
    expect(report.team.aces, 1);
    expect(report.team.serves, 1);
    expect(report.player(after.rotation.first).aces, 1);
    expect(report.player(after.rotation.first).serves, 1);
    expect(report.player(st.rotation[4]).reception.perfectPct, 100);
  });

  test(
    'nonstandard first server is marked and credited to the selected player',
    () async {
      final (store, match) = await newMatch(
        firstServer: Side.us,
        firstServerPosition: 4,
        settings: const MatchSettings(playersOnCourt: 4),
      );
      final state = store.stateOf(match);

      expect(state.serverPosition, 4);
      expect(state.serverId, state.rotation[3]);
      store.recordPoint(match, PointType.serviceAce);

      final report = computeStats([match]);
      expect(report.player(state.serverId).aces, 1);
      expect(report.player(state.serverId).serves, 1);
    },
  );

  test(
    'selected server is credited after the opponent starts serving',
    () async {
      final (store, match) = await newMatch(
        firstServer: Side.them,
        firstServerPosition: 4,
        settings: const MatchSettings(playersOnCourt: 4),
      );
      store.recordPoint(match, PointType.unknownWon);
      final state = store.stateOf(match);

      expect(state.serverPosition, 3);
      expect(state.serverId, match.currentSet.startingLineup[3]);
      store.recordPoint(match, PointType.serviceAce);

      final report = computeStats([match]);
      expect(report.player(state.serverId).aces, 1);
      expect(report.player(state.serverId).serves, 1);
    },
  );

  test(
    'block point credits every blocker but counts once for the team',
    () async {
      final (store, m) = await newMatch(firstServer: Side.us);
      final rot = store.stateOf(m).rotation;
      store.recordPoint(m, PointType.blockPoint, playerIds: [rot[1], rot[2]]);
      final report = computeStats([m]);
      expect(report.team.blocks, 1);
      expect(report.player(rot[1]).blocks, 1);
      expect(report.player(rot[2]).blocks, 1);
    },
  );

  test('undo restores score, serve, rotation and statistics', () async {
    final (store, m) = await newMatch();
    final initial = store.stateOf(m);
    store.recordPoint(
      m,
      PointType.attackKill,
      playerIds: [initial.rotation[3]],
    );
    expect(store.stateOf(m).rotation, isNot(initial.rotation));

    store.undo(m);
    final s = store.stateOf(m);
    expect(s.score, const Score(0, 0));
    expect(s.serving, Side.them);
    expect(s.rotation, initial.rotation);
    expect(computeStats([m]).team.kills, 0);
  });

  test('undo after ending a set reopens it', () async {
    final (store, m) = await newMatch();
    store.recordPoint(m, PointType.unknownWon);
    store.endSet(m);
    expect(store.canRecord(m), isFalse);
    store.undo(m);
    expect(store.canRecord(m), isTrue);
    expect(store.stateOf(m).score, const Score(1, 0));
  });

  test(
    'set duration runs from the first point to End set; reopening clears it',
    () async {
      final (store, m) = await newMatch();
      final set = m.currentSet;
      store.recordReception(m, store.stateOf(m).rotation.first, 2);
      store.endSet(m);
      expect(setDuration(m, set), isNull);
      store.undo(m);

      store.recordPoint(m, PointType.unknownWon);
      expect(setDuration(m, set), isNull);
      store.endSet(m);
      expect(set.endedAt, isNotNull);
      expect(setDuration(m, set), isNotNull);

      store.undo(m);
      expect(set.endedAt, isNull);
      expect(setDuration(m, set), isNull);
    },
  );

  test('light and dark themes use the CourtPulse palette', () {
    final light = buildTheme(AppThemeKind.light);
    final dark = buildTheme(AppThemeKind.dark);
    expect(AppThemeKind.values, [AppThemeKind.light, AppThemeKind.dark]);
    expect(light.colorScheme.surface, const Color(0xFFF5F6FA));
    expect(light.colorScheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(light.colorScheme.primary, const Color(0xFF0037B0));
    expect(light.colorScheme.primaryContainer, const Color(0xFF1D4ED8));
    expect(light.colorScheme.secondary, const Color(0xFFF59E0B));
    expect(light.colorScheme.error, const Color(0xFFBA1A1A));
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(dark.colorScheme.surface, const Color(0xFF0B0F19));
    expect(dark.colorScheme.surfaceContainerLowest, const Color(0xFF131926));
    expect(dark.colorScheme.primary, const Color(0xFFB7C4FF));
    expect(dark.colorScheme.primaryContainer, const Color(0xFF2563EB));
    expect(dark.colorScheme.secondaryContainer, const Color(0xFF004C6E));
    expect(dark.colorScheme.error, const Color(0xFFFF897D));
    expect(light.extension<StatColors>()!.usContainer, const Color(0xFFDCFCE7));
    expect(dark.extension<StatColors>()!.usContainer, const Color(0xFF14532D));
  });

  test('set duration is shown rounded to whole minutes', () {
    expect(fmtMinutes(const Duration(minutes: 25, seconds: 40)), '26 min');
    expect(fmtMinutes(const Duration(minutes: 26, seconds: 29)), '26 min');
    expect(fmtMinutes(const Duration(seconds: 20)), '<1 min');
    expect(fmtMinutes(null), S.dash);
  });

  test('set end time survives an app restart', () async {
    final (store, m) = await newMatch();
    store.recordPoint(m, PointType.unknownWon);
    store.endSet(m);
    await Future<void>.delayed(Duration.zero);
    final reloaded = (await AppStore.load()).matchById(m.id)!;
    expect(reloaded.currentSet.endedAt, m.currentSet.endedAt);
  });

  test(
    'position swap fixes the lineup, survives a restart and can be undone',
    () async {
      final (store, m) = await newMatch(firstServer: Side.us);
      final before = store.stateOf(m).rotation;
      final (p1, p4) = (before[0], before[3]);

      store.swapPositions(m, p1, p4);
      final after = store.stateOf(m);
      expect(after.rotation[0], p4);
      expect(after.rotation[3], p1);
      expect(after.substitutions, 0);
      expect(() => store.swapPositions(m, p1, p1), throwsArgumentError);

      // The new P1 serves from now on.
      store.recordPoint(m, PointType.serviceAce);
      expect(computeStats([m]).player(p4).aces, 1);
      await Future<void>.delayed(Duration.zero);
      final reloaded = (await AppStore.load()).matchById(m.id)!;
      expect(store.stateOf(reloaded).rotation, store.stateOf(m).rotation);

      store.undo(m);
      store.undo(m);
      expect(store.stateOf(m).rotation, before);
    },
  );

  test('completed matches cannot be changed', () async {
    final (store, m) = await newMatch();
    store.finishMatch(m);
    expect(store.canUndo(m), isFalse);
    expect(() => store.recordPoint(m, PointType.unknownWon), throwsStateError);
  });

  test('match in progress survives an app restart', () async {
    final (store, m) = await newMatch();
    store.recordPoint(m, PointType.attackKill);
    store.recordPoint(m, PointType.attackError);
    await Future<void>.delayed(Duration.zero);

    final reloaded = await AppStore.load();
    final again = reloaded.matchById(m.id)!;
    expect(reloaded.activeMatches.single.id, m.id);
    expect(reloaded.stateOf(again).score, const Score(1, 1));
    expect(reloaded.stateOf(again).rotation, store.stateOf(m).rotation);
    expect(reloaded.club.activePlayers, hasLength(6));
    expect(reloaded.teamOf(again)?.name, 'Team');
  });
}
