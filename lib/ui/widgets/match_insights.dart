import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/stats.dart';
import '../../models/team.dart';
import '../theme.dart';
import 'stats_widgets.dart';

class MatchInsightsSection extends StatelessWidget {
  const MatchInsightsSection({
    super.key,
    required this.insights,
    required this.club,
    required this.rotationCount,
  });

  final MatchInsights insights;
  final Club club;
  final int rotationCount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(S.matchInsights),
      _RallyRateCard(
        title: S.sideOutRate,
        wins: insights.sideOut.wins,
        opportunities: insights.sideOut.opportunities,
        percentage: insights.sideOut.winPct,
      ),
      const SizedBox(height: 8),
      _RallyRateCard(
        title: S.breakPointRate,
        wins: insights.breakPoint.wins,
        opportunities: insights.breakPoint.opportunities,
        percentage: insights.breakPoint.winPct,
      ),
      const SizedBox(height: 12),
      Text(S.receptionToPoint, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 4),
      _receptionOutcomes(context),
      const SizedBox(height: 12),
      Text(S.rotationHeatmap, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 4),
      _rotationHeatmap(context),
    ],
  );

  Widget _receptionOutcomes(BuildContext context) {
    final theme = Theme.of(context);
    final outcomes = insights.reception;
    if (outcomes.attempts.every((count) => count == 0)) {
      return Text(S.noEvents, style: theme.textTheme.bodySmall);
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (var rating = 0; rating < outcomes.attempts.length; rating++)
            if (outcomes.attempts[rating] > 0)
              ListTile(
                dense: true,
                title: Text(S.ratingTitle(rating)),
                subtitle: Text(
                  S.ralliesWonOf(
                    outcomes.wins[rating],
                    outcomes.attempts[rating],
                  ),
                ),
                trailing: Text(
                  fmtPct(outcomes.winPct(rating)),
                  style: theme.textTheme.titleSmall,
                ),
              ),
        ],
      ),
    );
  }

  Widget _rotationHeatmap(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatColors.of(context);
    Widget cell(
      String text, {
      bool numeric = false,
      TextStyle? style,
      Color? background,
    }) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Align(
        alignment: numeric ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: background?.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ),
    );

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(0.8),
        1: FlexColumnWidth(3.2),
        2: FlexColumnWidth(2.2),
        3: FlexColumnWidth(1.8),
      },
      border: TableBorder(
        horizontalInside: BorderSide(color: theme.colorScheme.outlineVariant),
        bottom: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      children: [
        TableRow(
          children: [
            cell(S.colRot, style: theme.textTheme.labelSmall),
            cell(S.colP1, style: theme.textTheme.labelSmall),
            cell(
              S.colWonLost,
              numeric: true,
              style: theme.textTheme.labelSmall,
            ),
            cell(S.winRate, numeric: true, style: theme.textTheme.labelSmall),
          ],
        ),
        for (var rotation = 1; rotation <= rotationCount; rotation++)
          () {
            final record = insights.rotations[rotation];
            final winRate = record?.winPct;
            final heat = winRate == null
                ? null
                : Color.lerp(colors.them, colors.us, winRate / 100);
            final playerNumber = record == null
                ? S.dash
                : record.playersAtPositionOne
                      .map((id) => '#${club.playerById(id)?.number ?? '?'}')
                      .join(' / ');
            return TableRow(
              children: [
                cell('$rotation'),
                cell(playerNumber),
                cell(
                  record == null ? S.dash : '${record.wins} · ${record.losses}',
                  numeric: true,
                ),
                cell(
                  fmtPct(winRate),
                  numeric: true,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  background: heat,
                ),
              ],
            );
          }(),
      ],
    );
  }
}

class _RallyRateCard extends StatelessWidget {
  const _RallyRateCard({
    required this.title,
    required this.wins,
    required this.opportunities,
    required this.percentage,
  });

  final String title;
  final int wins;
  final int opportunities;
  final double? percentage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  Text(
                    S.ralliesWonOf(wins, opportunities),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Text(
              fmtPct(percentage),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
