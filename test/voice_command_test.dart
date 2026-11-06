import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/models/match.dart';
import 'package:volleyball_stats/voice/voice_command.dart';
import 'package:volleyball_stats/voice/voice_executor.dart';

String describe(VoiceCommand c) => switch (c) {
      ReceptionCommand(:final player, :final rating) => 'rec ${player ?? '?'} ${rating ?? '?'}',
      AttackAttemptCommand(:final player) => 'play ${player ?? '?'}',
      PointCommand(:final point, :final players, :final opponent) =>
        [if (opponent) 'their', point.name, ...players.map((p) => '$p')].join(' '),
      SubstitutionCommand(:final playerOut, :final playerIn) =>
        'sub ${playerOut ?? '?'} ${playerIn ?? '?'}',
      SwapCommand(:final first, :final second) => 'swap ${first ?? '?'} ${second ?? '?'}',
      UndoCommand() => 'undo',
      EndSetCommand() => 'end set',
      UnknownCommand(:final heard) => '? $heard',
    };

List<String> parse(String text) => parseVoiceCommands(text).map(describe).toList();

void main() {
  group('English', () {
    test('reception: player, value, rating', () {
      expect(parse('10 value 1'), ['rec 10 1']);
      expect(parse('ten value one'), ['rec 10 1']);
      expect(parse('7 value to'), ['rec 7 2']);
      expect(parse('3 value 0'), ['rec 3 0']);
      expect(parse('twenty three value three'), ['rec 23 3']);
    });

    test('reception: rating as a word', () {
      expect(parse('7 perfect'), ['rec 7 3']);
      expect(parse('7 good'), ['rec 7 2']);
      expect(parse('7 poor'), ['rec 7 1']);
      // While receiving, the executor turns this into a reception rated 0.
      expect(parse('7 error'), ['error 7']);
      expect(parse('7 value good'), ['rec 7 2']);
    });

    test('attack in play', () {
      expect(parse('9 in play'), ['play 9']);
      expect(parse('nine no point'), ['play 9']);
      expect(parse('9 in-play'), ['play 9']);
    });

    test('several in one press', () {
      expect(parse('10 value 2 9 in play 15 in play'), ['rec 10 2', 'play 9', 'play 15']);
      expect(parse('3 good 9 in play'), ['rec 3 2', 'play 9']);
    });

    test('the old long forms still work: extra words are filler', () {
      expect(parse('reception 7 value 2'), ['rec 7 2']);
      expect(parse('pass 7 value 2'), ['rec 7 2']);
      expect(parse('bus 7 value 2'), ['rec 7 2']);
      expect(parse('player 3 attack no point'), ['play 3']);
    });

    test('sound-alikes', () {
      expect(parse('7 valley 2'), ['rec 7 2']);
      expect(parse('7 values 2'), ['rec 7 2']);
      expect(parse('ate in play'), ['play 8']);
      expect(parse('10 value won'), ['rec 10 1']);
    });

    test('half-heard: the missing part is tapped', () {
      expect(parse('15 value'), ['rec 15 ?']);
      expect(parse('value 2'), ['rec ? 2']);
      expect(parse('in play'), ['play ?']);
      // Above 3 is the next player, not a rating.
      expect(parse('15 value 9 in play'), ['rec 15 ?', 'play 9']);
    });

    test('how a rally ends', () {
      expect(parse('9 kill'), ['kill 9']);
      expect(parse('9 error'), ['error 9']);
      expect(parse('9 15 block'), ['block 9 15']);
      expect(parse('10 fault'), ['fault 10']);
      expect(parse('ace'), ['ace']);
      expect(parse('10 ace'), ['ace']);
      expect(parse('serve error'), ['serveError']);
      expect(parse('block out'), ['blockOut']);
      expect(parse('their kill'), ['their kill']);
      expect(parse('their block'), ['their block']);
      expect(parse('their error'), ['their error']);
      expect(parse('their fault'), ['their fault']);
      expect(parse('kill'), ['kill']);
      expect(parse('10 value 2 9 in play 4 kill'), ['rec 10 2', 'play 9', 'kill 4']);
      expect(parse('9 kill their error'), ['kill 9', 'their error']);
    });

    test('substitution, swap, undo, end set', () {
      expect(parse('change 3 for 23'), ['sub 3 23']);
      expect(parse('change 3 4 23'), ['sub 3 23']);
      expect(parse('sub 3'), ['sub 3 ?']);
      expect(parse('swap 15 9'), ['swap 15 9']);
      expect(parse('undo'), ['undo']);
      expect(parse('end set'), ['end set']);
    });

    test('a number with nothing after it is not understood', () {
      expect(parse('9'), ['? 9']);
      expect(parse('10 9 in play'), ['? 10', 'play 9']);
      expect(parse('the'), isEmpty);
    });

    test('the most complete guess wins', () {
      final best = parseBestVoiceCommands(
        ['17 value 2', '7 value 2', '7 value'],
        onCourt: {1, 2, 3, 4, 5, 7},
      );
      expect(best.heard, '7 value 2');
      expect(best.commands.map(describe), ['rec 7 2']);
      expect(parseBestVoiceCommands(['banana', '9 in play']).heard, '9 in play');
    });
  });

  group('Spanish', () {
    test('reception and attack in play', () {
      expect(parse('10 valor 1'), ['rec 10 1']);
      expect(parse('diez valor uno'), ['rec 10 1']);
      expect(parse('7 buena'), ['rec 7 2']);
      expect(parse('7 perfecta'), ['rec 7 3']);
      expect(parse('7 mala'), ['rec 7 1']);
      expect(parse('9 sigue'), ['play 9']);
      expect(parse('9 en juego'), ['play 9']);
      expect(parse('veintitrés sigue'), ['play 23']);
      expect(parse('treinta y uno sigue'), ['play 31']);
    });

    test('several in one press and the old long forms', () {
      expect(parse('10 valor 2 9 sigue 15 sigue'), ['rec 10 2', 'play 9', 'play 15']);
      expect(parse('recepción 7 valor 2'), ['rec 7 2']);
      expect(parse('jugador 3 ataque sin punto'), ['play 3']);
      expect(parse('7 balor 2'), ['rec 7 2']);
    });

    test('how a rally ends, substitutions and the rest', () {
      expect(parse('9 punto'), ['kill 9']);
      expect(parse('9 error'), ['error 9']);
      expect(parse('9 15 bloqueo'), ['block 9 15']);
      expect(parse('10 falta'), ['fault 10']);
      expect(parse('ace'), ['ace']);
      expect(parse('error de saque'), ['serveError']);
      expect(parse('bloqueo fuera'), ['blockOut']);
      expect(parse('punto rival'), ['their kill']);
      expect(parse('bloqueo rival'), ['their block']);
      expect(parse('error rival'), ['their error']);
      expect(parse('falta rival'), ['their fault']);
      expect(parse('3 sigue falta rival'), ['play 3', 'their fault']);
      expect(parse('cambio 3 por 23'), ['sub 3 23']);
      expect(parse('intercambio 15 9'), ['swap 15 9']);
      expect(parse('deshacer'), ['undo']);
      expect(parse('fin de set'), ['end set']);
    });
  });

  group('running commands', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<(AppStore, VolleyMatch)> match({required Side firstServer}) async {
      final store = await AppStore.load();
      final team = store.addTeam(name: 'Team');
      for (var i = 1; i <= 8; i++) {
        store.setTeamPlayer(team, store.addPlayer(name: 'P$i', number: i), member: true);
      }
      final m = store.startMatch(
        team: team,
        opponent: 'Rivals',
        settings: const MatchSettings(),
        lineup: [for (final p in store.club.activePlayers.take(6)) p.id],
        firstServer: firstServer,
      );
      return (store, m);
    }

    List<VoiceOutcome> run(AppStore store, VolleyMatch m, String words) =>
        [for (final c in parseVoiceCommands(words)) runVoiceCommand(store, m, c)];

    test('reception then attacks in play, as one press', () async {
      final (store, m) = await match(firstServer: Side.them);
      final out = run(store, m, '4 value 2 3 in play 2 in play');
      expect(out.map((o) => o.ok), [true, true, true]);
      expect(m.events.map((e) => e.kind),
          [EventKind.reception, EventKind.attack, EventKind.attack]);
      expect(m.events.first.receptionRating, 2);
    });

    test('reception only while the opponent serves', () async {
      final (store, m) = await match(firstServer: Side.us);
      expect(run(store, m, '4 value 2').single.ok, isFalse);
      expect(run(store, m, '3 in play').single.ok, isTrue);
      expect(m.events.single.kind, EventKind.attack);
    });

    test('half-heard commands ask for the rest instead of failing', () async {
      final (store, m) = await match(firstServer: Side.them);
      final p4 = store.club.players[3];
      final rec = run(store, m, '4 value').single;
      expect(rec.followUp, isA<PickReception>());
      expect((rec.followUp! as PickReception).playerId, p4.id);
      expect((run(store, m, '8 value 2').single.followUp! as PickReception).playerId, isNull);
      expect(run(store, m, 'in play').single.followUp, isA<PickAttacker>());
      expect(run(store, m, '8 in play').single.followUp, isA<PickAttacker>());
      expect(run(store, m, '9').single.ok, isFalse);
      expect(m.events, isEmpty);
    });

    test('ace, serve error and "error" follow who serves and the rally', () async {
      final (store, m) = await match(firstServer: Side.us);
      for (final words in [
        'ace', // we serve
        'serve error',
        '4 error', // they serve, before the reception: reception rated 0
        'ace',
        '4 value 2 3 error', // after the reception: attack error
        'their error',
        '2 5 block',
        'their kill',
        'their block',
        'their fault',
        'block out',
        '2 fault',
        'serve error', // they serve
      ]) {
        expect(run(store, m, words).every((o) => o.ok), isTrue, reason: words);
      }
      expect(m.events.where((e) => e.pointType != null).map((e) => e.pointType), [
        PointType.serviceAce,
        PointType.serviceError,
        PointType.receptionError,
        PointType.oppServiceAce,
        PointType.attackError,
        PointType.oppAttackError,
        PointType.blockPoint,
        PointType.oppAttackKill,
        PointType.oppBlockPoint,
        PointType.oppOtherError,
        PointType.blockOut,
        PointType.otherError,
        PointType.oppServiceError,
      ]);
      final block = m.events.firstWhere((e) => e.pointType == PointType.blockPoint);
      expect(block.playerIds.length, 2);
    });

    test('substitution, swap, undo and end set', () async {
      final (store, m) = await match(firstServer: Side.us);
      expect(run(store, m, 'change 3 for 7').single.ok, isTrue);
      expect(store.stateOf(m).rotation, contains(store.club.players[6].id));
      expect(run(store, m, 'swap 1 2').single.ok, isTrue);
      expect(m.events.last.kind, EventKind.positionSwap);
      expect(run(store, m, 'undo').single.ok, isTrue);
      expect(m.events.last.kind, EventKind.substitution);
      expect(run(store, m, 'change 1 for 9').single.followUp, isA<PickSubstitution>());
      expect(run(store, m, 'kill').single.followUp, isA<PickPlayers>());
      expect(run(store, m, 'end set').single.ok, isFalse);
      for (var i = 0; i < 25; i++) {
        run(store, m, 'ace');
      }
      expect(run(store, m, '2 kill').single.ok, isFalse);
      expect(run(store, m, 'end set').single.ok, isTrue);
      expect(m.currentSet.completed, isTrue);
    });

    test('a misheard teen or ten finds the only sound-alike on court', () async {
      final store = await AppStore.load();
      final team = store.addTeam(name: 'Team');
      for (final n in [1, 2, 3, 4, 5, 30]) {
        store.setTeamPlayer(team, store.addPlayer(name: 'P$n', number: n), member: true);
      }
      final m = store.startMatch(
        team: team,
        opponent: 'Rivals',
        settings: const MatchSettings(),
        lineup: [for (final p in store.club.activePlayers) p.id],
        firstServer: Side.us,
      );
      expect(run(store, m, 'thirteen in play').single.ok, isTrue);
      expect(store.club.playerById(m.events.single.playerIds.single)!.number, 30);
    });
  });
}
