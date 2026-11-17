import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/logic/match_engine.dart';
import 'package:volleyball_stats/logic/stats.dart';
import 'package:volleyball_stats/models/enums.dart';
import 'package:volleyball_stats/models/match.dart';
import 'package:volleyball_stats/voice/voice_command.dart';
import 'package:volleyball_stats/voice/voice_executor.dart';

/// The 25-10 set from voice-test.md, one entry per rally, recorded by voice
/// only. Each string is one press of the mic; "say » 3" is a press finished by
/// tapping rating 3 on the sheet it opens.
const rallies = <({List<String> en, List<String> es, int us, int them})>[
  (en: ['ace'], es: ['ace'], us: 1, them: 0),
  (en: ['9 in play 11 kill'], es: ['9 sigue 11 punto'], us: 2, them: 0),
  (en: ['serve error'], es: ['error de saque'], us: 2, them: 1),
  (en: ['15 value 3 9 kill'], es: ['15 valor 3 9 punto'], us: 3, them: 1),
  (en: ['11 block'], es: ['11 bloqueo'], us: 4, them: 1),
  (en: ['ace'], es: ['ace'], us: 5, them: 1),
  (en: ['their kill'], es: ['punto rival'], us: 5, them: 2),
  (en: ['ace'], es: ['ace'], us: 5, them: 3),
  (en: ['3 error'], es: ['3 error'], us: 5, them: 4),
  (
    en: ['10 value 2 9 in play 15 in play', '9 kill'],
    es: ['10 valor 2 9 sigue 15 sigue', '9 punto'],
    us: 6,
    them: 4
  ),
  (en: ['their error'], es: ['error rival'], us: 7, them: 4),
  (en: ['9 15 block'], es: ['9 15 bloqueo'], us: 8, them: 4),
  (en: ['3 error'], es: ['3 error'], us: 8, them: 5),
  (en: ['serve error'], es: ['error de saque'], us: 9, them: 5),
  (en: ['ace'], es: ['ace'], us: 10, them: 5),
  (en: ['3 in play their fault'], es: ['3 sigue falta rival'], us: 11, them: 5),
  (en: ['block out'], es: ['bloqueo fuera'], us: 11, them: 6),
  (en: ['5 value 3 10 kill'], es: ['5 valor 3 10 punto'], us: 12, them: 6),
  (en: ['10 fault'], es: ['10 falta'], us: 12, them: 7),
  (
    en: ['9 value 1 10 in play their block'],
    es: ['9 valor 1 10 sigue bloqueo rival'],
    us: 12,
    them: 8
  ),
  (en: ['reception 11 value 2', '3 kill'], es: ['recepción 11 valor 2', '3 punto'], us: 13, them: 8),
  (
    en: ['swap 15 9', 'swap 15 9', '5 kill', 'undo', 'ace'],
    es: ['intercambio 15 9', 'intercambio 15 9', '5 punto', 'deshacer', 'ace'],
    us: 14,
    them: 8
  ),
  (en: ['5 in play 11 in play 10 kill'], es: ['5 sigue 11 sigue 10 punto'], us: 15, them: 8),
  (en: ['their error'], es: ['error rival'], us: 16, them: 8),
  (en: ['serve error'], es: ['error de saque'], us: 16, them: 9),
  (en: ['15 value » 3', '11 kill'], es: ['15 valor » 3', '11 punto'], us: 17, them: 9),
  (en: ['9 kill'], es: ['9 punto'], us: 18, them: 9),
  (en: ['5 11 block'], es: ['5 11 bloqueo'], us: 19, them: 9),
  (en: ['ace'], es: ['ace'], us: 20, them: 9),
  (en: ['their kill'], es: ['punto rival'], us: 20, them: 10),
  (en: ['3 good 9 in play 5 kill'], es: ['3 buena 9 sigue 5 punto'], us: 21, them: 10),
  (en: ['11 kill'], es: ['11 punto'], us: 22, them: 10),
  (en: ['change 3 for 23', 'ace'], es: ['cambio 3 por 23', 'ace'], us: 23, them: 10),
  (
    en: ['player 23 attack no point 9 kill'],
    es: ['jugador 23 ataque sin punto 9 punto'],
    us: 24,
    them: 10
  ),
  (en: ['9 kill'], es: ['9 punto'], us: 25, them: 10),
];

/// Expected player statistics after the set, keyed by jersey number.
const expected = <int, ({int pts, int k, int att, int ae, int b, int a, int srv, int se, int oe, List<int> rec})>{
  9: (pts: 7, k: 5, att: 8, ae: 0, b: 1, a: 1, srv: 3, se: 0, oe: 0, rec: [0, 1, 0, 0]),
  11: (pts: 5, k: 3, att: 4, ae: 0, b: 2, a: 0, srv: 3, se: 0, oe: 0, rec: [0, 0, 1, 0]),
  10: (pts: 4, k: 2, att: 3, ae: 0, b: 0, a: 2, srv: 7, se: 1, oe: 1, rec: [0, 0, 1, 0]),
  5: (pts: 4, k: 1, att: 2, ae: 0, b: 1, a: 2, srv: 7, se: 0, oe: 0, rec: [0, 0, 0, 1]),
  3: (pts: 2, k: 1, att: 3, ae: 1, b: 0, a: 1, srv: 4, se: 1, oe: 0, rec: [1, 0, 1, 0]),
  15: (pts: 1, k: 0, att: 1, ae: 0, b: 1, a: 0, srv: 1, se: 0, oe: 0, rec: [0, 0, 0, 2]),
  23: (pts: 0, k: 0, att: 1, ae: 0, b: 0, a: 0, srv: 0, se: 0, oe: 0, rec: [0, 0, 0, 0]),
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final language in AppLanguage.values) {
    test('voice-test.md scenario reaches 25-10 with the documented stats (${language.name})',
        () async {
      final store = await AppStore.load();
      store.setLanguage(language);
      final team = store.addTeam(name: 'Team');
      final ids = <int, String>{};
      for (final n in [10, 5, 11, 9, 15, 3, 23]) {
        final p = store.addPlayer(name: 'Player $n', number: n);
        ids[n] = p.id;
        store.setTeamPlayer(team, p, member: true);
      }
      final m = store.startMatch(
        team: team,
        opponent: 'Rivals',
        settings: const MatchSettings(),
        lineup: [for (final n in [10, 5, 11, 9, 15, 3]) ids[n]!],
        firstServer: Side.us,
      );

      for (final (i, rally) in rallies.indexed) {
        for (final entry in language == AppLanguage.en ? rally.en : rally.es) {
          final [press, ...sheet] = entry.split(' » ');
          final onCourt = {
            for (final id in store.stateOf(m).rotation) ?store.club.playerById(id)?.number,
          };
          final commands = parseBestVoiceCommands([press], onCourt: onCourt).commands;
          expect(commands, isNotEmpty, reason: 'rally ${i + 1}: "$press"');
          for (final c in commands) {
            final outcome = runVoiceCommand(store, m, c);
            final reason = 'rally ${i + 1}: "$press" -> ${outcome.message}';
            switch (outcome.followUp) {
              case null:
                expect(sheet, isEmpty, reason: '$reason: expected a sheet to open');
                expect(outcome.ok, isTrue, reason: reason);
              case PickReception(:final playerId?):
                store.recordReception(m, playerId, int.parse(sheet.single));
              case final f:
                fail('$reason: unexpected sheet $f');
            }
          }
        }
        final score = store.stateOf(m).score;
        expect((score.us, score.them), (rally.us, rally.them), reason: 'after rally ${i + 1}');
      }

      expect(store.currentSetWinner(m), Side.us);
      final endSet = parseVoiceCommands(language == AppLanguage.en ? 'end set' : 'fin de set');
      expect(runVoiceCommand(store, m, endSet.single).ok, isTrue);
      expect(m.currentSet.completed, isTrue);
      final report = computeStats([m]);
      final t = report.team;
      expect(
        (t.kills, t.attacks, t.attackErrors, t.blocks, t.aces, t.serves, t.serviceErrors),
        (12, 22, 1, 3, 6, 25, 2),
      );
      expect((t.reception.total, t.reception.counts.join(',')), (8, '1,1,3,3'));
      expect((t.pointsGiven, t.pointsReceived, t.substitutions), (6, 10, 1));

      final points = pointHistory(m, m.currentSet);
      expect(longestRuns(points), (us: 5, them: 3));
      expect(
        [for (final r in rotationRecords(points)) (r.rotation, r.p1, r.won, r.lost)],
        [
          (1, ids[10], 7, 2),
          (2, ids[5], 7, 3),
          (3, ids[11], 3, 1),
          (4, ids[9], 3, 1),
          (5, ids[15], 1, 2),
          (6, ids[3], 4, 1),
        ],
      );

      for (final MapEntry(key: number, value: e) in expected.entries) {
        final s = report.player(ids[number]!);
        expect(
          (s.points, s.kills, s.attacks, s.attackErrors, s.blocks, s.aces, s.serves,
              s.serviceErrors, s.otherErrors, s.reception.counts.join(',')),
          (e.pts, e.k, e.att, e.ae, e.b, e.a, e.srv, e.se, e.oe, e.rec.join(',')),
          reason: '#$number',
        );
      }
    });
  }
}
