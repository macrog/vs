import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../models/enums.dart';
import '../../models/team.dart';
import '../theme.dart';

/// The set point by point on one scrolling line: our running score on the top
/// row, theirs below. Runs of 3+ in a row get a tinted band.
class PointHistory extends StatelessWidget {
  const PointHistory({
    super.key,
    required this.points,
    required this.teamName,
    required this.opponent,
  });

  final List<SetPoint> points;
  final String teamName;
  final String opponent;

  static const _cell = 22.0;
  static const _row = 24.0;
  static const _gutter = 64.0;
  static const _minRun = 3;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return Text(S.noEvents);
    final theme = Theme.of(context);
    final colors = StatColors.of(context);

    final inRun = List<bool>.filled(points.length, false);
    var start = 0;
    for (var i = 1; i <= points.length; i++) {
      if (i == points.length || points[i].winner != points[start].winner) {
        if (i - start >= _minRun) inRun.fillRange(start, i, true);
        start = i;
      }
    }

    final divider = theme.colorScheme.outlineVariant;

    Widget name(Side side, String text) => SizedBox(
          height: _row,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: colors.side(side), fontWeight: FontWeight.bold),
            ),
          ),
        );

    Widget cells(Side side) {
      final color = colors.side(side);
      return Row(
        children: [
          for (final (i, p) in points.indexed)
            Container(
              width: _cell,
              height: _row,
              alignment: Alignment.center,
              color: p.winner == side && inRun[i] ? color.withValues(alpha: 0.15) : null,
              child: p.winner == side
                  ? Text(
                      '${side == Side.us ? p.score.us : p.score.them}',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: color, fontWeight: FontWeight.bold),
                    )
                  : null,
            ),
        ],
      );
    }

    final runs = longestRuns(points);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Team names stay put; the points scroll sideways on one line.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: _gutter,
              padding: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(border: Border(right: BorderSide(color: divider))),
              child: Column(children: [name(Side.us, teamName), name(Side.them, opponent)]),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [cells(Side.us), cells(Side.them)],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(S.longestRuns(teamName, runs.us, opponent, runs.them),
            style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Points won and lost per rotation, with the best and worst called out.
class RotationSummary extends StatelessWidget {
  const RotationSummary({super.key, required this.points, required this.club});

  final List<SetPoint> points;
  final Club club;

  @override
  Widget build(BuildContext context) {
    final records = rotationRecords(points);
    if (records.isEmpty) return Text(S.noEvents);
    final theme = Theme.of(context);
    final colors = StatColors.of(context);
    String p1(RotationRecord r) => '#${club.playerById(r.p1)?.number ?? '?'}';

    // Ranked by won − lost; ties go to more won (best) or more lost (worst).
    int diff(RotationRecord r) => r.won - r.lost;
    final best = records.reduce((a, b) =>
        diff(b) > diff(a) || diff(b) == diff(a) && b.won > a.won ? b : a);
    final losing = records.where((r) => r.lost > 0).toList();
    final worst = losing.isEmpty
        ? null
        : losing.reduce((a, b) =>
            diff(b) < diff(a) || diff(b) == diff(a) && b.lost > a.lost ? b : a);

    Widget highlight(String title, RotationRecord r, IconData icon, Color color) => Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.labelMedium),
                      Text(S.rotationN(r.rotation),
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      Text(S.atP1(p1(r)), style: theme.textTheme.bodySmall),
                      Text(S.wonLost(r.won, r.lost), style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    DataColumn num(String label) => DataColumn(label: Text(label), numeric: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: highlight(S.bestRotation, best, Icons.trending_up, colors.us)),
            const SizedBox(width: 8),
            Expanded(
              child: worst == null || worst == best
                  ? const SizedBox.shrink()
                  : highlight(S.worstRotation, worst, Icons.trending_down, colors.them),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DataTable(
          columnSpacing: 16,
          horizontalMargin: 12,
          headingRowHeight: 40,
          dataRowMinHeight: 40,
          dataRowMaxHeight: 40,
          columns: [
            DataColumn(label: Text(S.colRot)),
            DataColumn(label: Text(S.colP1)),
            num(S.colWon),
            num(S.colLost),
            num(S.colDiff),
          ],
          rows: [
            for (final r in records)
              DataRow(
                color: r == best
                    ? WidgetStatePropertyAll(colors.us.withValues(alpha: 0.10))
                    : r == worst
                        ? WidgetStatePropertyAll(colors.them.withValues(alpha: 0.10))
                        : null,
                cells: [
                  DataCell(Text('${r.rotation}')),
                  DataCell(Text(p1(r))),
                  DataCell(Text('${r.won}')),
                  DataCell(Text('${r.lost}')),
                  DataCell(Text(
                    '${r.won - r.lost > 0 ? '+' : ''}${r.won - r.lost}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: r.won == r.lost ? null : colors.side(r.won > r.lost ? Side.us : Side.them),
                    ),
                  )),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
