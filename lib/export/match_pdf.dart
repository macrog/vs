import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/app_store.dart';
import '../l10n/strings.dart';
import '../logic/match_engine.dart';
import '../logic/player_awards.dart';
import '../logic/stats.dart';
import '../models/enums.dart';
import '../models/match.dart';
import '../ui/theme.dart';
import '../ui/widgets/stats_widgets.dart' show teamStatItems;

const _ink = PdfColor.fromInt(0xFF1C1B1F);
const _muted = PdfColor.fromInt(0xFF49454F);
const _line = PdfColor.fromInt(0xFFCAC4D0);
const _tile = PdfColor.fromInt(0xFFF3EDF7);

/// PDFs always use the standard palette, whatever theme is active in the app.
PdfColor _pdfColor(Side? side) =>
    PdfColor.fromInt(StatColors.standard.side(side).toARGB32());

pw.Widget _pdfCardMarker(CardType type, Side side) {
  const yellow = PdfColor.fromInt(0xFFD59A00);
  const red = PdfColor.fromInt(0xFFC62828);
  final cardColors = switch (type) {
    CardType.yellow => [yellow],
    CardType.red => [red],
    CardType.expulsion || CardType.disqualification => [yellow, red],
  };
  return pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      for (final (i, color) in cardColors.indexed)
        pw.Container(
          width: 6,
          height: 9,
          margin: pw.EdgeInsets.only(
            right: type == CardType.expulsion && i == 0 ? 1.5 : 0,
          ),
          decoration: pw.BoxDecoration(
            color: color,
            border: type == CardType.disqualification
                ? pw.Border.all(color: _pdfColor(side), width: 0.3)
                : null,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(0.5)),
          ),
        ),
    ],
  );
}

pw.Widget _pdfTimeoutMarker(Side side) => pw.SizedBox(
  width: 10,
  height: 10,
  child: pw.Stack(
    children: [
      pw.Container(
        width: 10,
        height: 10,
        decoration: pw.BoxDecoration(
          shape: pw.BoxShape.circle,
          border: pw.Border.all(color: _pdfColor(side), width: 0.8),
        ),
      ),
      pw.Positioned(
        left: 4.6,
        top: 2,
        child: pw.Container(width: 0.8, height: 3.2, color: _pdfColor(side)),
      ),
      pw.Positioned(
        left: 4.6,
        top: 5,
        child: pw.Container(width: 3.1, height: 0.8, color: _pdfColor(side)),
      ),
    ],
  ),
);

/// Statistics of the whole match, or only of set [setNumber], as an A4 PDF.
Future<Uint8List> buildMatchPdf(
  AppStore store,
  VolleyMatch m, {
  int? setNumber,
}) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
  );

  final teamName = store.teamName(m);
  final sets = setsWon(m);
  final winner = matchWinner(m);
  final results = setResults(m);
  final selected = results.where((r) => r.set.number == setNumber).firstOrNull;
  final report = computeStats([m], setNumber: setNumber);
  final participants = m.participantIds(setNumber);
  final players =
      store.club.players.where((p) => participants.contains(p.id)).toList()
        ..sort((a, b) => a.number.compareTo(b.number));
  final s = m.settings;

  final status = !m.isCompleted
      ? S.inProgress
      : switch (winner) {
          Side.us => S.matchWon,
          Side.them => S.matchLost,
          null => S.matchCompleted,
        };

  String setLabel(SetResult r) {
    final score = store.scoreByVenue(m, r.score.us, r.score.them);
    return [
      '${S.setN(r.set.number)}: ${score.home}–${score.away}',
      if (setDuration(m, r.set) case final d?) '(${fmtMinutes(d)})',
    ].join(' ');
  }

  final displayedSets = store.scoreByVenue(m, sets.us, sets.them);

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: store.matchTitle(m),
    author: S.appTitle,
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      footer: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 12),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              '${S.appTitle} · ${fmtDate(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 8, color: _muted),
            ),
            pw.Text(
              S.pageOf(context.pageNumber, context.pagesCount),
              style: const pw.TextStyle(fontSize: 8, color: _muted),
            ),
          ],
        ),
      ),
      build: (context) => [
        pw.Text(
          '$status · ${fmtDate(m.createdAt)}',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: m.isCompleted ? _pdfColor(winner) : _muted,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          '${store.homeTeamName(m)}  ${displayedSets.home} – '
          '${displayedSets.away}  ${store.awayTeamName(m)}',
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          S.rulesSummary(
            s.setsToWin,
            s.playersOnCourt,
            s.pointsPerSet,
            s.pointsLastSet,
            s.maxSubsPerSet,
          ),
          style: const pw.TextStyle(fontSize: 9, color: _muted),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          results.map(setLabel).join('   ·   '),
          style: const pw.TextStyle(fontSize: 10, color: _ink),
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          selected == null ? S.wholeMatch : setLabel(selected),
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: selected == null ? _ink : _pdfColor(selected.winner),
          ),
        ),
        _section(S.teamStats),
        _statGrid([
          if (selected != null)
            (S.setDuration, fmtMinutes(setDuration(m, selected.set))),
          ...teamStatItems(report.team, includeMatches: false),
          (S.substitutions, '${report.team.substitutions}'),
        ]),
        _section(S.pointsGivenTitle),
        _statGrid([
          (S.totalFreePoints, '${report.team.pointsGiven}'),
          (S.serviceErrors, '${report.team.serviceErrors}'),
          (S.attackErrors, '${report.team.attackErrors}'),
          (
            S.receptionErrors,
            '${report.team.receptionErrors} + ${report.team.oppAces}',
          ),
          (S.otherErrors, '${report.team.otherErrors}'),
        ]),
        _section(S.pointsReceivedTitle),
        _statGrid([
          (S.totalFreePoints, '${report.team.pointsReceived}'),
          (S.serviceErrors, '${report.team.oppServiceErrors}'),
          (S.attackErrors, '${report.team.oppAttackErrors}'),
          (S.receptionErrors, '${report.team.aces}'),
          (S.otherErrors, '${report.team.oppOtherErrors}'),
        ]),
        if (selected == null && results.length > 1) ...[
          _section(S.bySet),
          // One table per set so its point history can sit right under its row.
          for (final (i, r) in results.indexed) ...[
            _table(
              headers: [
                S.colSet,
                S.colScore,
                S.colTime,
                S.colK,
                S.colB,
                S.colA,
                S.colSE,
                S.colRE,
                S.colPos,
                S.colAvg,
              ],
              showHeaders: i == 0,
              equalColumns: true,
              rows: [
                () {
                  final t = computeStats([m], setNumber: r.set.number).team;
                  return [
                    '${r.set.number}',
                    '${r.score.us}–${r.score.them}',
                    fmtMinutes(setDuration(m, r.set)),
                    '${t.kills}',
                    '${t.blocks}',
                    '${t.aces}',
                    '${t.serviceErrors}',
                    '${t.receptionErrors}',
                    fmtPct(t.reception.positivePct),
                    fmtAvg(t.reception.average),
                  ];
                }(),
              ],
              textColumns: 2,
            ),
            _pointStrip(
              pointHistory(m, r.set),
              timeoutHistory(m, r.set),
              cardHistory(m, r.set),
              teamName,
              m.opponent,
            ),
          ],
        ],
        _section(S.playerStats),
        _table(
          headers: [
            S.colPlayer,
            S.colPts,
            S.colK,
            S.colAtt,
            S.colAE,
            S.colKPct,
            S.colAcs,
            S.colB,
            S.colSrv,
            S.colA,
            S.colSE,
            S.colEff,
            S.colRec,
            S.colRE,
            S.colPerf,
            S.colPos,
            S.colAvg,
            S.colQ,
            S.colRcs,
            S.colOE,
            S.colOEPct,
            S.colInv,
            S.colReliability,
          ],
          rows: [
            for (final p in players)
              () {
                final ps = report.player(p.id);
                final r = ps.reception;
                return [
                  p.label,
                  '${ps.points}',
                  '${ps.kills}',
                  '${ps.attacks}',
                  '${ps.attackErrors}',
                  fmtPct(ps.killPct),
                  fmtAvg(ps.attackContributionScore),
                  '${ps.blocks}',
                  '${ps.serves}',
                  '${ps.aces}',
                  '${ps.serviceErrors}',
                  fmtPct(ps.serveEfficiencyPct),
                  '${r.total}',
                  '${ps.receptionErrors}',
                  fmtPct(r.perfectPct),
                  fmtPct(r.positivePct),
                  fmtAvg(r.average),
                  fmtPct(r.qualityPct),
                  fmtAvg(r.contributionScore),
                  '${ps.otherErrors}',
                  fmtPct(
                    report.team.otherErrors == 0
                        ? null
                        : ps.otherErrors * 100 / report.team.otherErrors,
                  ),
                  fmtPct(ps.involvementPct(report.team.totalRallies)),
                  fmtPct(
                    reliabilityScore(
                      ps,
                      totalRallies: report.team.totalRallies,
                      teamOtherErrors: report.team.otherErrors,
                    ),
                  ),
                ];
              }(),
          ],
          textColumns: 1,
          fontSize: 8,
          textStyleBuilder: (col, _, row) {
            if (col != 11 || row == 0) return null;
            final v = report.player(players[row - 1].id).serveEfficiencyPct;
            if (v == null || v == 0) return null;
            return pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _pdfColor(v > 0 ? Side.us : Side.them),
            );
          },
        ),
        pw.SizedBox(height: 6),
        for (final (col, meaning) in S.statsLegend)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 1),
            child: pw.RichText(
              text: pw.TextSpan(
                style: const pw.TextStyle(fontSize: 7, color: _muted),
                children: [
                  pw.TextSpan(
                    text: col,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.TextSpan(text: '  $meaning'),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  return doc.save();
}

pw.Widget _section(String title) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
  child: pw.Text(
    title,
    style: pw.TextStyle(
      fontSize: 12,
      fontWeight: pw.FontWeight.bold,
      color: _ink,
    ),
  ),
);

/// Mirrors the app's stat cards: bold value over a small caption, four per row.
pw.Widget _statGrid(List<(String, String)> items) => pw.LayoutBuilder(
  builder: (context, constraints) {
    final width = (constraints!.maxWidth - 3 * 6) / 4;
    return pw.Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (label, value) in items)
          pw.Container(
            width: width,
            padding: const pw.EdgeInsets.all(8),
            decoration: const pw.BoxDecoration(
              color: _tile,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.Text(
                  label,
                  style: const pw.TextStyle(fontSize: 7.5, color: _muted),
                ),
              ],
            ),
          ),
      ],
    );
  },
);

/// The app's point history for one set: our running score on the top row,
/// theirs below, runs of 3+ on a tinted band. Long sets wrap onto more lines.
pw.Widget _pointStrip(
  List<SetPoint> points,
  List<SetTimeout> timeouts,
  List<SetCard> cards,
  String teamName,
  String opponent,
) {
  const perLine = 30;
  const gutter = 64.0;
  const rowHeight = 16.0;
  const minRun = 3;

  if (points.isEmpty && timeouts.isEmpty && cards.isEmpty) {
    return pw.Padding(
      padding: const pw.EdgeInsets.fromLTRB(3, 4, 0, 10),
      child: pw.Text(
        S.noEvents,
        style: const pw.TextStyle(fontSize: 7, color: _muted),
      ),
    );
  }

  final inRun = List<bool>.filled(points.length, false);
  if (points.isNotEmpty) {
    var start = 0;
    for (var i = 1; i <= points.length; i++) {
      if (i == points.length || points[i].winner != points[start].winner) {
        if (i - start >= minRun) inRun.fillRange(start, i, true);
        start = i;
      }
    }
  }
  final entries = setHistoryEntries(points, timeouts, cards);
  final historyLength = entries.length;

  // Solid blend with white: 15% of the side colour, as in the app.
  PdfColor tint(Side side) {
    final c = StatColors.standard.side(side);
    double mix(double v) => v * 0.15 + 0.85;
    return PdfColor(mix(c.r), mix(c.g), mix(c.b));
  }

  pw.Widget name(Side side, String text) => pw.Container(
    height: rowHeight,
    alignment: pw.Alignment.centerLeft,
    child: pw.Text(
      text,
      maxLines: 1,
      style: pw.TextStyle(
        fontSize: 7,
        fontWeight: pw.FontWeight.bold,
        color: _pdfColor(side),
      ),
    ),
  );

  pw.Widget cells(Side side, int from) => pw.Row(
    children: [
      for (var i = from; i < from + perLine; i++)
        pw.Expanded(
          child: pw.Container(
            height: rowHeight,
            alignment: pw.Alignment.center,
            color:
                i < historyLength &&
                    entries[i].point != null &&
                    entries[i].point!.winner == side &&
                    inRun[entries[i].pointIndex!]
                ? tint(side)
                : null,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                if (i < historyLength &&
                    entries[i].point != null &&
                    entries[i].point!.winner == side)
                  pw.Text(
                    '${side == Side.us ? entries[i].point!.score.us : entries[i].point!.score.them}',
                    style: pw.TextStyle(
                      fontSize: 7,
                      fontWeight: pw.FontWeight.bold,
                      color: _pdfColor(side),
                    ),
                  ),
                if (i < historyLength &&
                    entries[i].timeout != null &&
                    entries[i].timeout!.side == side)
                  _pdfTimeoutMarker(entries[i].timeout!.side),
                if (i < historyLength &&
                    entries[i].card != null &&
                    entries[i].card!.side == side)
                  _pdfCardMarker(entries[i].card!.type, side),
              ],
            ),
          ),
        ),
    ],
  );

  final runs = longestRuns(points);
  return pw.Padding(
    padding: const pw.EdgeInsets.fromLTRB(3, 4, 0, 10),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (var from = 0; from < historyLength; from += perLine)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: gutter,
                  padding: const pw.EdgeInsets.only(right: 4),
                  margin: const pw.EdgeInsets.only(right: 2),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      right: pw.BorderSide(color: _line, width: 0.5),
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      name(Side.us, teamName),
                      name(Side.them, opponent),
                    ],
                  ),
                ),
                pw.Expanded(
                  child: pw.Column(
                    children: [cells(Side.us, from), cells(Side.them, from)],
                  ),
                ),
              ],
            ),
          ),
        pw.SizedBox(height: 2),
        pw.Text(
          S.longestRuns(teamName, runs.us, opponent, runs.them),
          style: const pw.TextStyle(fontSize: 7, color: _muted),
        ),
      ],
    ),
  );
}

/// The first [textColumns] columns are left-aligned; the rest are numbers.
/// [equalColumns] keeps separate tables with the same headers aligned.
pw.Widget _table({
  required List<String> headers,
  required List<List<String>> rows,
  required int textColumns,
  double fontSize = 9,
  pw.OnCellTextStyle? textStyleBuilder,
  bool showHeaders = true,
  bool equalColumns = false,
}) => pw.TableHelper.fromTextArray(
  headers: showHeaders ? headers : null,
  headerCount: showHeaders ? 1 : 0,
  data: rows,
  textStyleBuilder: textStyleBuilder,
  defaultColumnWidth: equalColumns
      ? const pw.FlexColumnWidth()
      : const pw.IntrinsicColumnWidth(),
  border: const pw.TableBorder(
    horizontalInside: pw.BorderSide(color: _line, width: 0.5),
  ),
  headerDecoration: const pw.BoxDecoration(color: _tile),
  headerStyle: pw.TextStyle(
    fontSize: fontSize,
    fontWeight: pw.FontWeight.bold,
    color: _ink,
  ),
  cellStyle: pw.TextStyle(fontSize: fontSize, color: _ink),
  cellPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
  headerPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
  cellAlignments: {
    for (var i = textColumns; i < headers.length; i++)
      i: pw.Alignment.centerRight,
  },
  headerAlignments: {
    for (var i = 0; i < headers.length; i++)
      i: i < textColumns ? pw.Alignment.centerLeft : pw.Alignment.centerRight,
  },
);

String matchPdfFileName(AppStore store, VolleyMatch m, {int? setNumber}) {
  String clean(String s) =>
      s.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '_');
  final scope = setNumber == null ? '' : '_set$setNumber';
  return '${clean(store.homeTeamName(m))}_vs_${clean(store.awayTeamName(m))}_'
      '${fmtDate(m.createdAt)}$scope.pdf';
}

/// Opens the system share sheet (WhatsApp, email, files…) with the PDF attached.
Future<void> shareMatchPdf(
  AppStore store,
  VolleyMatch m, {
  int? setNumber,
  Rect? origin,
}) async {
  final bytes = await buildMatchPdf(store, m, setNumber: setNumber);
  final name = matchPdfFileName(store, m, setNumber: setNumber);
  final sets = setsWon(m);
  final displayedSets = store.scoreByVenue(m, sets.us, sets.them);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: name)],
      fileNameOverrides: [name],
      text: [
        '${store.homeTeamName(m)} ${displayedSets.home}–${displayedSets.away} '
            '${store.awayTeamName(m)}',
        if (setNumber != null) S.setN(setNumber),
      ].join(' · '),
      sharePositionOrigin: origin,
    ),
  );
}
