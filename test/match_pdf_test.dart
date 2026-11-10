import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/export/match_pdf.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/models/enums.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('builds a PDF for the whole match and for one set, in Spanish', () async {
    final store = await AppStore.load();
    store.setLanguage(AppLanguage.es);
    final team = store.addTeam(name: 'Infantil Ñ');
    final ids = [for (var i = 1; i <= 6; i++) store.addPlayer(name: 'Jugadora $i', number: i).id];
    for (final p in store.club.players) {
      store.setTeamPlayer(team, p, member: true);
    }
    final m = store.startMatch(
      team: team,
      opponent: 'Rivales – CV',
      settings: store.defaultSettings,
      lineup: ids,
      firstServer: Side.us,
    );
    store.recordTimeout(m, Side.us);
    store.recordCard(m, type: CardType.red, side: Side.them);
    store.recordCard(m, type: CardType.expulsion, side: Side.them);
    store.recordPoint(m, PointType.serviceAce, playerIds: [ids.first]);
    store.recordPoint(m, PointType.attackError, playerIds: [ids[3]]);
    store.endSet(m);
    // A second set so the By set table and its point history are rendered;
    // 40 points make the history wrap onto a second line.
    store.startNextSet(m, lineup: ids, firstServer: Side.them);
    for (var i = 0; i < 40; i++) {
      store.recordPoint(
        m,
        i % 5 < 3 ? PointType.attackKill : PointType.oppAttackKill,
        playerIds: i % 5 < 3 ? [ids[2]] : const [],
      );
    }
    store.endSet(m);

    for (final set in [null, 1]) {
      final bytes = await buildMatchPdf(store, m, setNumber: set);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    }
    expect(matchPdfFileName(store, m, setNumber: 1), endsWith('_set1.pdf'));
    expect(matchPdfFileName(store, m), startsWith('Infantil_Ñ_vs_Rivales_CV_'));
  });
}
