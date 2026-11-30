import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/stats.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/player_progress_chart.dart';
import '../widgets/player_role_badge.dart';
import '../widgets/player_skills_radar.dart';
import '../widgets/stats_widgets.dart';
import 'match_summary_screen.dart';

/// A player's statistics across completed matches.
class PlayerStatsScreen extends StatefulWidget {
  const PlayerStatsScreen({
    super.key,
    required this.playerId,
    this.playerIds = const [],
    this.statsMatchIds,
    this.comparisonMatchIds,
    this.showCharts = false,
  });

  final String playerId;
  final List<String> playerIds;
  final List<String>? statsMatchIds;
  final List<String>? comparisonMatchIds;
  final bool showCharts;

  @override
  State<PlayerStatsScreen> createState() => _PlayerStatsScreenState();
}

class _PlayerStatsScreenState extends State<PlayerStatsScreen> {
  late final List<String> _playerIds;
  late final PageController _controller;
  late int _page;

  @override
  void initState() {
    super.initState();
    _playerIds = widget.playerIds.contains(widget.playerId)
        ? List.unmodifiable(widget.playerIds)
        : List.unmodifiable([widget.playerId, ...widget.playerIds]);
    _page = _playerIds.indexOf(widget.playerId);
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final player = store.club.playerById(_playerIds[_page]);
    if (player == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(S.notFound)),
      );
    }
    final comparisonMatches = widget.comparisonMatchIds == null
        ? store.matches.where(
            (match) =>
                match.isCompleted &&
                match.participantIds().any((id) => _playerIds.contains(id)),
          )
        : store.matches.where(
            (match) =>
                widget.comparisonMatchIds!.contains(match.id) &&
                match.isCompleted,
          );
    final comparisonReport = computeStats(comparisonMatches);
    final comparisonPlayerIds = {
      for (final match in comparisonMatches) ...match.participantIds(),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${player.label}${player.archived ? ' ${S.archived}' : ''}',
        ),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: _playerIds.length,
        onPageChanged: (page) => setState(() => _page = page),
        itemBuilder: (context, index) => _PlayerStatsPage(
          playerId: _playerIds[index],
          statsMatchIds: widget.statsMatchIds?.toSet(),
          showCharts: widget.showCharts,
          comparisonReport: comparisonReport,
          comparisonPlayerIds: comparisonPlayerIds,
        ),
      ),
    );
  }
}

class _PlayerStatsPage extends StatelessWidget {
  const _PlayerStatsPage({
    required this.playerId,
    required this.statsMatchIds,
    required this.showCharts,
    required this.comparisonReport,
    required this.comparisonPlayerIds,
  });

  final String playerId;
  final Set<String>? statsMatchIds;
  final bool showCharts;
  final StatsReport comparisonReport;
  final Set<String> comparisonPlayerIds;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final player = store.club.playerById(playerId);
    if (player == null) return Center(child: Text(S.notFound));
    final text = Theme.of(context).textTheme;
    final shouldShowCharts = statsMatchIds == null || showCharts;
    final matchIds = statsMatchIds;
    final completed = store.matches
        .where(
          (m) =>
              m.isCompleted &&
              m.participantIds().contains(playerId) &&
              (matchIds == null || matchIds.contains(m.id)),
        )
        .toList();
    final progressMatches =
        store.matches
            .where(
              (m) =>
                  m.isCompleted &&
                  m.participantIds().contains(playerId) &&
                  (matchIds == null || matchIds.contains(m.id)),
            )
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final report = computeStats(completed);
    final s = report.player(playerId);
    final r = s.reception;
    final team = comparisonReport.team;
    final teamPlayers = {
      for (final id in comparisonPlayerIds) comparisonReport.player(id),
    };
    final skills = [
      (
        label: S.avgRating,
        player: r.average,
        average: team.reception.average,
        playerText: fmtAvg(r.average),
        averageText: fmtAvg(team.reception.average),
      ),
      (
        label: S.colRcs,
        player: r.contributionScore,
        average: averagePlayerMetric(
          teamPlayers,
          (stats) => stats.reception.contributionScore,
        ),
        playerText: fmtAvg(r.contributionScore),
        averageText: fmtAvg(
          averagePlayerMetric(
            teamPlayers,
            (stats) => stats.reception.contributionScore,
          ),
        ),
      ),
      (
        label: S.qualityPct,
        player: r.qualityPct,
        average: team.reception.qualityPct,
        playerText: fmtPct(r.qualityPct),
        averageText: fmtPct(team.reception.qualityPct),
      ),
      (
        label: S.serveEfficiency,
        player: s.serveEfficiencyPct == null
            ? null
            : s.serveEfficiencyPct! + 100,
        average: team.serveEfficiencyPct == null
            ? null
            : team.serveEfficiencyPct! + 100,
        playerText: fmtPct(s.serveEfficiencyPct),
        averageText: fmtPct(team.serveEfficiencyPct),
      ),
      (
        label: S.colAcs,
        player: s.attackContributionScore,
        average: averagePlayerMetric(
          teamPlayers,
          (stats) => stats.attackContributionScore,
        ),
        playerText: fmtAvg(s.attackContributionScore),
        averageText: fmtAvg(
          averagePlayerMetric(
            teamPlayers,
            (stats) => stats.attackContributionScore,
          ),
        ),
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (player.role case final role?) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: PlayerRoleBadge(role: role),
          ),
          const SizedBox(height: 8),
        ],
        if (shouldShowCharts) ...[
          SectionTitle(S.skillComparison),
          PlayerSkillsRadar(
            skills: skills,
            playerName: player.label,
            averageLabel: S.teamAverage,
          ),
        ],
        SectionTitle(S.allCompletedMatches),
        _PlayerMetricTable(
          [
            (S.matchesPlayed, '${completed.length}'),
            (S.pointsScored, '${s.points}'),
            (S.kills, '${s.kills}'),
            (S.attacks, '${s.attacks}'),
            (S.killPct, fmtPct(s.killPct)),
            (S.attackContributionScore, fmtAvg(s.attackContributionScore)),
            (S.blocks, '${s.blocks}'),
            (S.serves, '${s.serves}'),
            (S.aces, '${s.aces}'),
            (S.serviceErrors, '${s.serviceErrors}'),
            (S.serveEfficiency, fmtPct(s.serveEfficiencyPct)),
            (S.attackErrors, '${s.attackErrors}'),
            (S.receptions, '${r.total}'),
            (S.perfectPct, fmtPct(r.perfectPct)),
            (S.positivePct, fmtPct(r.positivePct)),
            (S.avgRating, fmtAvg(r.average)),
            (S.qualityPct, fmtPct(r.qualityPct)),
            (S.receptionContributionScore, fmtAvg(r.contributionScore)),
            (S.involvement, fmtPct(s.involvementPct(report.team.totalRallies))),
          ],
          valueColors: {
            S.serveEfficiency: ?serveEfficiencyColor(
              context,
              s.serveEfficiencyPct,
            ),
          },
        ),
        SectionTitle(S.receptionBreakdown),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final rating in const [3, 2, 1, 0])
                ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: ratingColor(context, rating),
                    foregroundColor: Colors.white,
                    child: Text('$rating'),
                  ),
                  title: Text(S.ratingTitle(rating)),
                  trailing: Text(
                    '${r.counts[rating]}',
                    style: text.titleMedium,
                  ),
                ),
            ],
          ),
        ),
        SectionTitle(S.perMatch),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            showCheckboxColumn: false,
            columnSpacing: 16,
            headingRowHeight: 40,
            columns: [
              DataColumn(label: Text(S.colMatch)),
              DataColumn(label: Text(S.colPts), numeric: true),
              DataColumn(label: Text(S.colK), numeric: true),
              DataColumn(label: Text(S.colAtt), numeric: true),
              DataColumn(label: Text(S.colKPct), numeric: true),
              DataColumn(label: Text(S.colAcs), numeric: true),
              DataColumn(label: Text(S.colB), numeric: true),
              DataColumn(label: Text(S.colSrv), numeric: true),
              DataColumn(label: Text(S.colA), numeric: true),
              DataColumn(label: Text(S.colSE), numeric: true),
              DataColumn(label: Text(S.colEff), numeric: true),
              DataColumn(label: Text(S.colRec), numeric: true),
              DataColumn(label: Text(S.colRE), numeric: true),
              DataColumn(label: Text(S.colPos), numeric: true),
              DataColumn(label: Text(S.colAvg), numeric: true),
              DataColumn(label: Text(S.colQ), numeric: true),
              DataColumn(label: Text(S.colRcs), numeric: true),
              DataColumn(label: Text(S.colOE), numeric: true),
              DataColumn(label: Text(S.colOEPct), numeric: true),
              DataColumn(label: Text(S.colInv), numeric: true),
            ],
            rows: [
              for (final m in completed)
                () {
                  final matchReport = computeStats([m]);
                  final ms = matchReport.player(playerId);
                  final teamOtherErrors = matchReport.team.otherErrors;
                  return DataRow(
                    onSelectChanged: (_) => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MatchSummaryScreen(matchId: m.id),
                      ),
                    ),
                    cells: [
                      DataCell(
                        Text(
                          '${store.matchTitle(m)} · ${fmtDate(m.createdAt)}',
                        ),
                      ),
                      DataCell(
                        Text(
                          '${ms.points}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      DataCell(Text('${ms.kills}')),
                      DataCell(Text('${ms.attacks}')),
                      DataCell(Text(fmtPct(ms.killPct))),
                      DataCell(Text(fmtAvg(ms.attackContributionScore))),
                      DataCell(Text('${ms.blocks}')),
                      DataCell(Text('${ms.serves}')),
                      DataCell(Text('${ms.aces}')),
                      DataCell(Text('${ms.serviceErrors}')),
                      DataCell(ServeEfficiencyText(ms.serveEfficiencyPct)),
                      DataCell(Text('${ms.reception.total}')),
                      DataCell(Text('${ms.receptionErrors}')),
                      DataCell(Text(fmtPct(ms.reception.positivePct))),
                      DataCell(Text(fmtAvg(ms.reception.average))),
                      DataCell(Text(fmtPct(ms.reception.qualityPct))),
                      DataCell(Text(fmtAvg(ms.reception.contributionScore))),
                      DataCell(Text('${ms.otherErrors}')),
                      DataCell(
                        Text(
                          fmtPct(
                            teamOtherErrors == 0
                                ? null
                                : ms.otherErrors * 100 / teamOtherErrors,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          fmtPct(
                            ms.involvementPct(matchReport.team.totalRallies),
                          ),
                        ),
                      ),
                    ],
                  );
                }(),
            ],
          ),
        ),
        if (shouldShowCharts) ...[
          SectionTitle(S.playerProgress),
          if (store.premium)
            PlayerProgressChart(
              key: ValueKey(playerId),
              playerId: playerId,
              matches: progressMatches,
            )
          else
            const _LockedPlayerProgressCard(),
        ],
      ],
    );
  }
}

class _LockedPlayerProgressCard extends StatelessWidget {
  const _LockedPlayerProgressCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          S.playerProgressLockedTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(S.premium),
                      ),
                    ],
                  ),
                  Text(
                    S.playerProgressLockedHint,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerMetricTable extends StatelessWidget {
  const _PlayerMetricTable(this.items, {this.valueColors = const {}});

  final List<(String, String)> items;
  final Map<String, Color> valueColors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme.bodyMedium;
    return Table(
      columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(1)},
      border: TableBorder(
        horizontalInside: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      children: [
        for (final (label, value) in items)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Text(label, style: text),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: text?.copyWith(
                    color: valueColors[label],
                    fontWeight: valueColors[label] == null
                        ? null
                        : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
