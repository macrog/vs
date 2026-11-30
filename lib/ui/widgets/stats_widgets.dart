import 'dart:math';

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/player_awards.dart';
import '../../logic/stats.dart';
import '../../models/team.dart';
import '../theme.dart';
import 'player_role_badge.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: courtAmber,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    ),
  );
}

/// Responsive grid of label/value summary cards.
class StatGrid extends StatelessWidget {
  const StatGrid(
    this.items, {
    super.key,
    this.valueColors = const {},
    this.badges = const {},
  });

  final List<(String label, String value)> items;

  /// Optional value colour per label.
  final Map<String, Color> valueColors;
  final Map<String, String> badges;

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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                value,
                                overflow: TextOverflow.ellipsis,
                                style: text.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: valueColors[label],
                                ),
                              ),
                            ),
                            if (badges[label] case final badge?)
                              Tooltip(
                                message: label == S.kills ? S.killPct : label,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                    child: Text(
                                      badge,
                                      style: text.labelSmall?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSecondaryContainer,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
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

List<(String, String)> teamStatItems(
  TeamStats t, {
  bool includeMatches = true,
  bool includeReception = true,
  bool includeKillPct = true,
}) => [
  if (includeMatches) ...[
    (S.matchesPlayed, '${t.matchesPlayed}'),
    (S.matchesWL, '${t.matchesWon}–${t.matchesLost}'),
  ],
  (S.setsWL, '${t.setsWon}–${t.setsLost}'),
  (S.pointsWL, '${t.pointsWon}–${t.pointsLost}'),
  (S.kills, '${t.kills}'),
  (S.attacks, '${t.attacks}'),
  (S.attackErrors, '${t.attackErrors}'),
  if (includeKillPct) (S.killPct, fmtPct(t.killPct)),
  (S.blocks, '${t.blocks}'),
  (S.aces, '${t.aces}'),
  (S.serviceErrors, '${t.serviceErrors}'),
  if (includeReception) ...[
    (S.receptionErrors, '${t.receptionErrors}'),
    (S.receptions, '${t.reception.total}'),
    (S.positivePct, fmtPct(t.reception.positivePct)),
    (S.perfectPct, fmtPct(t.reception.perfectPct)),
    (S.avgRating, fmtAvg(t.reception.average)),
    (S.qualityPct, fmtPct(t.reception.qualityPct)),
  ],
];

class ReceptionBreakdownCard extends StatelessWidget {
  const ReceptionBreakdownCard(this.reception, {super.key});

  final ReceptionStats reception;

  @override
  Widget build(BuildContext context) {
    final colors = StatColors.of(context);
    final errorPct = reception.total == 0
        ? null
        : reception.errors * 100 / reception.total;
    final metrics = <(String, String, String, Color)>[
      (
        S.perfectPct,
        fmtPct(reception.perfectPct),
        '(${reception.perfect})',
        colors.attack,
      ),
      (
        S.positivePct,
        fmtPct(reception.positivePct),
        '(${reception.positive})',
        colors.us,
      ),
      (
        S.receptionRatingErrors,
        fmtPct(errorPct),
        '(${reception.errors})',
        colors.them,
      ),
    ];

    return _QualityBreakdownCard(
      title: S.receptionQualityBreakdown,
      totalLabel: '${reception.total} ${S.totalFreePoints}',
      metrics: metrics,
    );
  }
}

class AttackQualityBreakdownCard extends StatelessWidget {
  const AttackQualityBreakdownCard(this.team, {super.key});

  final TeamStats team;

  @override
  Widget build(BuildContext context) {
    final colors = StatColors.of(context);
    final total = team.attacks;
    return _QualityBreakdownCard(
      title: S.attackQualityBreakdown,
      totalLabel: '$total ${S.attacks}',
      metrics: [
        (
          S.kills,
          _percentageOf(team.kills, total),
          '(${team.kills})',
          colors.us,
        ),
        (
          S.attackErrors,
          _percentageOf(team.attackErrors, total),
          '(${team.attackErrors})',
          colors.them,
        ),
        (
          S.inPlay,
          _percentageOf(team.attackAttempts, total),
          '(${team.attackAttempts})',
          colors.attack,
        ),
      ],
    );
  }
}

class ServiceBreakdownCard extends StatelessWidget {
  const ServiceBreakdownCard(this.team, {super.key});

  final TeamStats team;

  @override
  Widget build(BuildContext context) {
    final colors = StatColors.of(context);
    final inPlay = team.serves - team.aces - team.serviceErrors;
    return _QualityBreakdownCard(
      title: S.serviceBreakdown,
      totalLabel: '${team.serves} ${S.serves}',
      metrics: [
        (
          S.aces,
          _percentageOf(team.aces, team.serves),
          '(${team.aces})',
          colors.us,
        ),
        (
          S.serviceErrors,
          _percentageOf(team.serviceErrors, team.serves),
          '(${team.serviceErrors})',
          colors.them,
        ),
        (
          S.inPlay,
          _percentageOf(inPlay, team.serves),
          '($inPlay)',
          colors.attack,
        ),
      ],
    );
  }
}

String _percentageOf(int value, int total) =>
    fmtPct(total == 0 ? null : value * 100 / total);

typedef _BreakdownMetric = (String, String, String, Color);

class _QualityBreakdownCard extends StatelessWidget {
  const _QualityBreakdownCard({
    required this.title,
    required this.totalLabel,
    required this.metrics,
  });

  final String title;
  final String totalLabel;
  final List<_BreakdownMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 5,
                  height: 20,
                  decoration: BoxDecoration(
                    color: scheme.secondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(totalLabel),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = metrics.length == 3
                    ? 3
                    : constraints.maxWidth >= 420
                    ? min(metrics.length, 4)
                    : 2;
                final width =
                    (constraints.maxWidth - (columns - 1) * 8) / columns;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, value, detail, color) in metrics)
                      SizedBox(
                        width: width,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            border: Border.all(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  value,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  detail,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Points given away through errors, by us and by the opponent.
class FreePointsSections extends StatelessWidget {
  const FreePointsSections(this.team, {super.key});

  final TeamStats team;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        _FreePointsCard(
          title: S.pointsGivenTitle,
          total: team.pointsGiven,
          color: StatColors.of(context).them,
          rows: [
            (S.serviceErrors, '${team.serviceErrors}'),
            (S.attackErrors, '${team.attackErrors}'),
            (S.receptionErrors, '${team.receptionErrors} + ${team.oppAces}'),
            (S.otherErrors, '${team.otherErrors}'),
          ],
        ),
        const SizedBox(height: 12),
        _FreePointsCard(
          title: S.pointsReceivedTitle,
          total: team.pointsReceived,
          color: StatColors.of(context).us,
          rows: [
            (S.serviceErrors, '${team.oppServiceErrors}'),
            (S.attackErrors, '${team.oppAttackErrors}'),
            (S.receptionErrors, '${team.aces}'),
            (S.otherErrors, '${team.oppOtherErrors}'),
          ],
        ),
      ],
    );
  }
}

class FreePointsComparisonCard extends StatelessWidget {
  const FreePointsComparisonCard(this.team, {super.key});

  final TeamStats team;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatColors.of(context);
    final total = team.pointsGiven + team.pointsReceived;
    final ourShare = total == 0 ? 0.0 : team.pointsGiven * 100 / total;
    final theirShare = total == 0 ? 0.0 : team.pointsReceived * 100 / total;
    final rows = <(String, int, int?)>[
      (S.serviceErrors, team.serviceErrors, team.oppServiceErrors),
      (S.attackErrors, team.attackErrors, team.oppAttackErrors),
      (S.otherErrors, team.otherErrors, team.oppOtherErrors),
      (S.receptionErrors, team.receptionErrors, team.aces),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _ErrorTotal(
                    label: S.ourErrors,
                    total: team.pointsGiven,
                    share: ourShare,
                    color: colors.them,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ErrorTotal(
                    label: S.theirErrors,
                    total: team.pointsReceived,
                    share: theirShare,
                    color: colors.us,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              label:
                  '${S.ourErrors} ${ourShare.toStringAsFixed(1)}%, '
                  '${S.theirErrors} ${theirShare.toStringAsFixed(1)}%',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 10,
                  child: total == 0
                      ? ColoredBox(
                          color: theme.colorScheme.surfaceContainerHighest,
                        )
                      : Row(
                          children: [
                            if (team.pointsGiven > 0)
                              Expanded(
                                flex: team.pointsGiven,
                                child: ColoredBox(color: colors.them),
                              ),
                            if (team.pointsReceived > 0)
                              Expanded(
                                flex: team.pointsReceived,
                                child: ColoredBox(color: colors.us),
                              ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            for (final (index, (label, ourValue, theirValue)) in rows.indexed)
              _ErrorComparisonRow(
                label: label,
                ourValue: label == S.receptionErrors
                    ? '$ourValue + ${team.oppAces}'
                    : '$ourValue',
                theirValue: theirValue,
                ourColor: colors.them,
                theirColor: colors.us,
                showDivider: index < rows.length - 1,
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorTotal extends StatelessWidget {
  const _ErrorTotal({
    required this.label,
    required this.total,
    required this.share,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final int total;
  final double share;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: text.bodySmall,
        ),
        Text(
          '$total · ${share.toStringAsFixed(1)}%',
          style: text.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _ErrorComparisonRow extends StatelessWidget {
  const _ErrorComparisonRow({
    required this.label,
    required this.ourValue,
    required this.theirValue,
    required this.ourColor,
    required this.theirColor,
    required this.showDivider,
  });

  final String label;
  final String ourValue;
  final int? theirValue;
  final Color ourColor;
  final Color theirColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  ourValue,
                  textAlign: TextAlign.right,
                  style: text.bodyMedium?.copyWith(
                    color: ourColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Text(
                  theirValue?.toString() ?? S.dash,
                  textAlign: TextAlign.left,
                  style: text.bodyMedium?.copyWith(
                    color: theirValue == null
                        ? theme.colorScheme.onSurfaceVariant
                        : theirColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
      ],
    );
  }
}

class _FreePointsCard extends StatelessWidget {
  const _FreePointsCard({
    required this.title,
    required this.total,
    required this.color,
    required this.rows,
  });

  final String title;
  final int total;
  final Color color;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final dividerColor = Theme.of(context).colorScheme.outlineVariant;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(S.totalFreePoints, style: text.bodyMedium),
                Text(
                  '$total',
                  style: text.headlineSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Divider(height: 16, color: dividerColor),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: dividerColor),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(rows[i].$1, style: text.bodyMedium)),
                    const SizedBox(width: 16),
                    Text(
                      rows[i].$2,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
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
      style: TextStyle(
        color: color,
        fontWeight: color == null ? null : FontWeight.w600,
      ),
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
      cell: (s) => Text(
        '${s.points}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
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
    pct(
      S.colOEPct,
      (s) =>
          teamOtherErrors == 0 ? null : s.otherErrors * 100 / teamOtherErrors,
    ),
    pct(S.colInv, (s) => s.involvementPct(totalRallies)),
    pct(
      S.colReliability,
      (s) => reliabilityScore(
        s,
        totalRallies: totalRallies,
        teamOtherErrors: teamOtherErrors,
      ),
    ),
  ];
}

/// Tap a header to sort ascending, tap again for descending.
class PlayerStatsTable extends StatefulWidget {
  const PlayerStatsTable({
    super.key,
    required this.players,
    required this.report,
    this.onTap,
  });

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
  final _headerScrollController = ScrollController();
  final _bodyScrollController = ScrollController();
  final _rowsScrollController = ScrollController();
  bool _syncingHorizontalScroll = false;

  @override
  void initState() {
    super.initState();
    _headerScrollController.addListener(_syncHeaderToBody);
    _bodyScrollController.addListener(_syncBodyToHeader);
  }

  @override
  void dispose() {
    _headerScrollController
      ..removeListener(_syncHeaderToBody)
      ..dispose();
    _bodyScrollController
      ..removeListener(_syncBodyToHeader)
      ..dispose();
    _rowsScrollController.dispose();
    super.dispose();
  }

  void _syncHeaderToBody() =>
      _syncHorizontalScroll(_headerScrollController, _bodyScrollController);

  void _syncBodyToHeader() =>
      _syncHorizontalScroll(_bodyScrollController, _headerScrollController);

  void _syncHorizontalScroll(ScrollController source, ScrollController target) {
    if (_syncingHorizontalScroll ||
        !source.hasClients ||
        !target.hasClients ||
        !source.position.hasContentDimensions ||
        !target.position.hasContentDimensions) {
      return;
    }
    final offset = source.offset
        .clamp(target.position.minScrollExtent, target.position.maxScrollExtent)
        .toDouble();
    if (offset == target.offset) return;

    _syncingHorizontalScroll = true;
    try {
      target.jumpTo(offset);
    } finally {
      _syncingHorizontalScroll = false;
    }
  }

  void _sort(int column, bool ascending) => setState(() {
    _sortColumn = column;
    _ascending = ascending;
  });

  /// Players in sort order; blank values (–) stay last, ties go by shirt number.
  List<Player> _sorted(List<_StatColumn> columns) {
    final players = [...widget.players];
    final col = _sortColumn;
    if (col == null) return players;
    num? key(Player p) => col == 0
        ? p.number
        : columns[col - 1].value(widget.report.player(p.id));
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
    final columns = _statColumns(
      widget.report.team.otherErrors,
      widget.report.team.totalRallies,
    );
    final players = _sorted(columns);
    ValueChanged<bool?>? select(Player p) =>
        onTap == null ? null : (_) => onTap(p);
    const headingHeight = 40.0;
    const rowHeight = 48.0;
    const playerColumnWidth = 128.0;
    const numberColumnWidth = 96.0;

    final playerHeader = DataTable(
      showCheckboxColumn: false,
      horizontalMargin: 0,
      columnSpacing: 0,
      headingRowHeight: headingHeight,
      dataRowMinHeight: rowHeight,
      dataRowMaxHeight: rowHeight,
      sortColumnIndex: _sortColumn == 0 ? 0 : null,
      sortAscending: _ascending,
      columns: [
        DataColumn(
          label: Text(S.colPlayer),
          columnWidth: const FixedColumnWidth(playerColumnWidth),
          onSort: (_, asc) => _sort(0, asc),
        ),
      ],
      rows: const [],
    );

    final numbersHeader = DataTable(
      showCheckboxColumn: false,
      columnSpacing: 0,
      horizontalMargin: 0,
      headingRowHeight: headingHeight,
      dataRowMinHeight: rowHeight,
      dataRowMaxHeight: rowHeight,
      sortColumnIndex: (_sortColumn ?? 0) > 0 ? _sortColumn! - 1 : null,
      sortAscending: _ascending,
      columns: [
        for (final (i, c) in columns.indexed)
          DataColumn(
            label: Text(c.label),
            numeric: true,
            columnWidth: const FixedColumnWidth(numberColumnWidth),
            onSort: (_, asc) => _sort(i + 1, asc),
          ),
      ],
      rows: const [],
    );

    final playerRows = DataTable(
      showCheckboxColumn: false,
      horizontalMargin: 0,
      columnSpacing: 0,
      headingRowHeight: 0,
      dataRowMinHeight: rowHeight,
      dataRowMaxHeight: rowHeight,
      columns: [
        DataColumn(
          label: Semantics(label: S.colPlayer, child: const SizedBox.shrink()),
          columnWidth: const FixedColumnWidth(playerColumnWidth),
        ),
      ],
      rows: [
        for (final p in players)
          DataRow(
            onSelectChanged: select(p),
            cells: [
              DataCell(
                SizedBox(
                  width: playerColumnWidth,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '#${p.number}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (p.role case final role?) ...[
                            const SizedBox(width: 4),
                            PlayerRoleBadge(role: role, compact: true),
                          ],
                        ],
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
    );

    final numberRows = DataTable(
      showCheckboxColumn: false,
      columnSpacing: 0,
      horizontalMargin: 0,
      headingRowHeight: 0,
      dataRowMinHeight: rowHeight,
      dataRowMaxHeight: rowHeight,
      columns: List<DataColumn>.generate(
        columns.length,
        (index) => DataColumn(
          label: Semantics(
            label: columns[index].label,
            child: const SizedBox.shrink(),
          ),
          numeric: true,
          columnWidth: const FixedColumnWidth(numberColumnWidth),
        ),
      ),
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

    const maxVisibleRows = 8;
    final visibleRows = min(players.length, maxVisibleRows);
    final rowsHeight = visibleRows * rowHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: playerHeader,
            ),
            Expanded(
              child: Scrollbar(
                controller: _headerScrollController,
                child: SingleChildScrollView(
                  controller: _headerScrollController,
                  scrollDirection: Axis.horizontal,
                  child: numbersHeader,
                ),
              ),
            ),
          ],
        ),
        SizedBox(
          height: rowsHeight,
          child: Scrollbar(
            controller: _rowsScrollController,
            child: SingleChildScrollView(
              controller: _rowsScrollController,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    child: playerRows,
                  ),
                  Expanded(
                    child: Scrollbar(
                      controller: _bodyScrollController,
                      child: SingleChildScrollView(
                        controller: _bodyScrollController,
                        scrollDirection: Axis.horizontal,
                        child: numberRows,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Card(
            margin: EdgeInsets.zero,
            child: ExpansionTile(
              title: Text(S.statsLegendTitle),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                for (final (col, meaning) in S.statsLegend)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: col,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(text: '  $meaning'),
                          ],
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
