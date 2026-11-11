import 'dart:math';

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/stats.dart';
import '../../models/team.dart';
import '../theme.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// Responsive grid of label/value summary cards.
class StatGrid extends StatelessWidget {
  const StatGrid(this.items, {super.key, this.valueColors = const {}});

  final List<(String label, String value)> items;

  /// Optional value colour per label.
  final Map<String, Color> valueColors;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, c) {
        final cols = max(2, (c.maxWidth / 160).floor());
        final width = (c.maxWidth - (cols - 1) * 8) / cols;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, value) in items)
              SizedBox(
                width: width,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          value,
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: valueColors[label],
                          ),
                        ),
                        Text(label, style: text.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

List<(String, String)> teamStatItems(TeamStats t, {bool includeMatches = true}) => [
  if (includeMatches) ...[
    (S.matchesPlayed, '${t.matchesPlayed}'),
    (S.matchesWL, '${t.matchesWon}–${t.matchesLost}'),
  ],
  (S.setsWL, '${t.setsWon}–${t.setsLost}'),
  (S.pointsWL, '${t.pointsWon}–${t.pointsLost}'),
  (S.kills, '${t.kills}'),
  (S.attacks, '${t.attacks}'),
  (S.attackErrors, '${t.attackErrors}'),
  (S.killPct, fmtPct(t.killPct)),
  (S.blocks, '${t.blocks}'),
  (S.aces, '${t.aces}'),
  (S.serviceErrors, '${t.serviceErrors}'),
  (S.receptionErrors, '${t.receptionErrors}'),
  (S.receptions, '${t.reception.total}'),
  (S.positivePct, fmtPct(t.reception.positivePct)),
  (S.perfectPct, fmtPct(t.reception.perfectPct)),
  (S.avgRating, fmtAvg(t.reception.average)),
  (S.qualityPct, fmtPct(t.reception.qualityPct)),
];

/// Points given away through errors, by us and by the opponent.
class FreePointsSections extends StatelessWidget {
  const FreePointsSections(this.team, {super.key});

  final TeamStats team;

  @override
  Widget build(BuildContext context) {
    final t = team;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(S.pointsGivenTitle),
        StatGrid([
          (S.totalFreePoints, '${t.pointsGiven}'),
          (S.serviceErrors, '${t.serviceErrors}'),
          (S.attackErrors, '${t.attackErrors}'),
          (S.receptionErrors, '${t.receptionErrors}'),
          (S.otherErrors, '${t.otherErrors}'),
        ]),
        SectionTitle(S.pointsReceivedTitle),
        StatGrid([
          (S.totalFreePoints, '${t.pointsReceived}'),
          (S.serviceErrors, '${t.oppServiceErrors}'),
          (S.attackErrors, '${t.oppAttackErrors}'),
          (S.otherErrors, '${t.oppOtherErrors}'),
        ]),
      ],
    );
  }
}

/// Green when positive, red when negative, default otherwise.
Color? serveEfficiencyColor(BuildContext context, double? v) {
  if (v == null || v == 0) return null;
  final colors = StatColors.of(context);
  return v > 0 ? colors.us : colors.them;
}

/// Serve efficiency in green when positive and red when negative.
class ServeEfficiencyText extends StatelessWidget {
  const ServeEfficiencyText(this.value, {super.key});

  final double? value;

  @override
  Widget build(BuildContext context) {
    final color = serveEfficiencyColor(context, value);
    return Text(
      fmtPct(value),
      style: TextStyle(color: color, fontWeight: color == null ? null : FontWeight.w600),
    );
  }
}

/// A numeric player-table column: header, sort value and cell.
typedef _StatColumn = ({
  String label,
  num? Function(PlayerStats s) value,
  Widget Function(PlayerStats s) cell,
});

List<_StatColumn> _statColumns(int teamOtherErrors, int totalRallies) {
  _StatColumn count(String label, int Function(PlayerStats s) v) =>
      (label: label, value: v, cell: (s) => Text('${v(s)}'));
  _StatColumn pct(String label, double? Function(PlayerStats s) v) =>
      (label: label, value: v, cell: (s) => Text(fmtPct(v(s))));
  return [
    (
      label: S.colPts,
      value: (s) => s.points,
      cell: (s) => Text('${s.points}', style: const TextStyle(fontWeight: FontWeight.bold)),
    ),
    count(S.colK, (s) => s.kills),
    count(S.colAtt, (s) => s.attacks),
    count(S.colAE, (s) => s.attackErrors),
    pct(S.colKPct, (s) => s.killPct),
    (
      label: S.colAcs,
      value: (s) => s.attackContributionScore,
      cell: (s) => Text(fmtAvg(s.attackContributionScore)),
    ),
    count(S.colB, (s) => s.blocks),
    count(S.colSrv, (s) => s.serves),
    count(S.colA, (s) => s.aces),
    count(S.colSE, (s) => s.serviceErrors),
    (
      label: S.colEff,
      value: (s) => s.serveEfficiencyPct,
      cell: (s) => ServeEfficiencyText(s.serveEfficiencyPct),
    ),
    count(S.colRec, (s) => s.reception.total),
    count(S.colRE, (s) => s.receptionErrors),
    pct(S.colPerf, (s) => s.reception.perfectPct),
    pct(S.colPos, (s) => s.reception.positivePct),
    (
      label: S.colAvg,
      value: (s) => s.reception.average,
      cell: (s) => Text(fmtAvg(s.reception.average)),
    ),
    pct(S.colQ, (s) => s.reception.qualityPct),
    (
      label: S.colRcs,
      value: (s) => s.reception.contributionScore,
      cell: (s) => Text(fmtAvg(s.reception.contributionScore)),
    ),
    count(S.colOE, (s) => s.otherErrors),
    pct(S.colOEPct, (s) => teamOtherErrors == 0 ? null : s.otherErrors * 100 / teamOtherErrors),
    pct(S.colInv, (s) => s.involvementPct(totalRallies)),
  ];
}

/// Tap a header to sort ascending, tap again for descending.
class PlayerStatsTable extends StatefulWidget {
  const PlayerStatsTable({super.key, required this.players, required this.report, this.onTap});

  final List<Player> players;
  final StatsReport report;
  final ValueChanged<Player>? onTap;

  @override
  State<PlayerStatsTable> createState() => _PlayerStatsTableState();
}

class _PlayerStatsTableState extends State<PlayerStatsTable> {
  /// 0 is the player column, 1.. the stat columns; null keeps the given order.
  int? _sortColumn;
  bool _ascending = true;

  void _sort(int column, bool ascending) => setState(() {
    _sortColumn = column;
    _ascending = ascending;
  });

  /// Players in sort order; blank values (–) stay last, ties go by shirt number.
  List<Player> _sorted(List<_StatColumn> columns) {
    final players = [...widget.players];
    final col = _sortColumn;
    if (col == null) return players;
    num? key(Player p) => col == 0 ? p.number : columns[col - 1].value(widget.report.player(p.id));
    players.sort((a, b) {
      final ka = key(a), kb = key(b);
      if (ka == null || kb == null) {
        if (ka != kb) return ka == null ? 1 : -1;
      } else {
        final c = ka.compareTo(kb);
        if (c != 0) return _ascending ? c : -c;
      }
      return a.number.compareTo(b.number);
    });
    return players;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onTap = widget.onTap;
    final columns = _statColumns(widget.report.team.otherErrors, widget.report.team.totalRallies);
    final players = _sorted(columns);
    ValueChanged<bool?>? select(Player p) => onTap == null ? null : (_) => onTap(p);
    // Both tables share row heights so their rows line up.
    const headingHeight = 40.0;
    const rowHeight = 48.0;

    // The player column stays put while the numbers scroll sideways.
    final playerColumn = DecoratedBox(
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: DataTable(
        showCheckboxColumn: false,
        horizontalMargin: 12,
        columnSpacing: 0,
        headingRowHeight: headingHeight,
        dataRowMinHeight: rowHeight,
        dataRowMaxHeight: rowHeight,
        sortColumnIndex: _sortColumn == 0 ? 0 : null,
        sortAscending: _ascending,
        columns: [DataColumn(label: Text(S.colPlayer), onSort: (_, asc) => _sort(0, asc))],
        rows: [
          for (final p in players)
            DataRow(
              onSelectChanged: select(p),
              cells: [
                DataCell(
                  SizedBox(
                    width: 64,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#${p.number}',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );

    final numbers = DataTable(
      showCheckboxColumn: false,
      columnSpacing: 16,
      horizontalMargin: 12,
      headingRowHeight: headingHeight,
      dataRowMinHeight: rowHeight,
      dataRowMaxHeight: rowHeight,
      sortColumnIndex: (_sortColumn ?? 0) > 0 ? _sortColumn! - 1 : null,
      sortAscending: _ascending,
      columns: [
        for (final (i, c) in columns.indexed)
          DataColumn(label: Text(c.label), numeric: true, onSort: (_, asc) => _sort(i + 1, asc)),
      ],
      rows: [
        for (final p in players)
          () {
            final s = widget.report.player(p.id);
            return DataRow(
              onSelectChanged: select(p),
              cells: [for (final c in columns) DataCell(c.cell(s))],
            );
          }(),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            playerColumn,
            Expanded(
              child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: numbers),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (col, meaning) in S.statsLegend)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: col,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: '  $meaning'),
                      ],
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
