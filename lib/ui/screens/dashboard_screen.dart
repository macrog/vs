import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../logic/player_awards.dart';
import '../../logic/stats.dart';
import '../../models/enums.dart';
import '../../models/match.dart';
import '../../models/team.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/stats_widgets.dart';
import '../widgets/tab_page_summary.dart';
import 'guide_screen.dart';
import 'live_match_screen.dart';
import 'player_stats_screen.dart';
import 'setup_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// null = all teams.
  String? _teamFilter;

  /// null = all completed matches.
  String? _matchFilter;

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final club = store.club;
    final hasCompletedMatch = store.matches.any((m) => m.isCompleted);
    final hasReadyTeam = club.teams.any(
      (t) => club.eligibleRoster(t).length >= MatchSettings.minPlayers,
    );
    final team = club.teamById(_teamFilter);
    final teamMatches = store.matches
        .where((m) => team == null || m.teamId == team.id)
        .toList();
    final selected = teamMatches.where((m) => m.id == _matchFilter).firstOrNull;
    final scope = selected == null
        ? teamMatches.where((m) => m.isCompleted).toList()
        : [selected];
    final report = computeStats(scope);
    final playerIds = {
      if (selected == null)
        ...(team == null ? club.activePlayers : club.rosterOf(team)).map(
          (p) => p.id,
        ),
      for (final m in scope) ...m.participantIds(),
    };
    final players = [for (final id in playerIds) ?club.playerById(id)]
      ..sort((a, b) => a.number.compareTo(b.number));
    final completedMatches = scope.where((m) => m.isCompleted).toList()
      ..sort(
        (a, b) => (b.completedAt ?? b.createdAt).compareTo(
          a.completedAt ?? a.createdAt,
        ),
      );

    final theme = Theme.of(context);
    final pageTheme = theme.copyWith(
      cardTheme: theme.cardTheme.copyWith(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      body: Theme(
        data: pageTheme,
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              if (hasCompletedMatch) ...[
                Column(
                  children: [
                    _Filter<String?>(
                      label: S.team,
                      value: team?.id,
                      items: [
                        (null, S.allTeams),
                        for (final t in club.teams) (t.id, t.name),
                      ],
                      onChanged: (v) => setState(() {
                        _teamFilter = v;
                        _matchFilter = null;
                      }),
                    ),
                    const SizedBox(height: 8),
                    _MatchFilter(
                      label: S.filterMatch,
                      value: selected?.id,
                      items: [
                        (id: null, title: S.allCompletedMatches, details: null),
                        for (final m in teamMatches)
                          (
                            id: m.id,
                            title: store.matchTitle(m),
                            details:
                                '${fmtDate(m.createdAt)}'
                                '${m.isCompleted ? '' : ' · ${S.inProgress}'}',
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _matchFilter = value),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (completedMatches.isNotEmpty)
                TabPageSummary(
                  badge: '${completedMatches.length} ${S.playedCount}',
                ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: club.teams.isEmpty
                      ? null
                      : () => _push(const SetupScreen()),
                  icon: const Icon(Icons.add),
                  label: Text(S.newMatch),
                ),
              ),
              if (!hasReadyTeam) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: () => _push(const GuideScreen()),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: Text(S.homeGuideButton),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    S.homeGuideHint,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              for (final active in store.activeMatches) ...[
                _ActiveMatchCard(
                  match: active,
                  onTap: () => _push(LiveMatchScreen(matchId: active.id)),
                ),
                const SizedBox(height: 12),
              ],
              if (completedMatches.isEmpty)
                const _DashboardEmptyState()
              else ...[
                _CurrentFormCard(matches: completedMatches, report: report),
                const SizedBox(height: 8),
                AttackQualityBreakdownCard(report.team),
                const SizedBox(height: 8),
                ServiceBreakdownCard(report.team),
                const SizedBox(height: 8),
                ReceptionBreakdownCard(report.team.reception),
                _DashboardSectionHeading(
                  title: S.errorComparison,
                  icon: Icons.compare_arrows_rounded,
                  trailing: _ErrorDifferentialChip(team: report.team),
                ),
                FreePointsComparisonCard(report.team),
                _DashboardSectionHeading(
                  title: S.playerStats,
                  icon: Icons.people_outline_rounded,
                  trailing: _DashboardCountBadge(
                    label: S.teamPlayersCount(players.length),
                  ),
                ),
                PlayerStatsTable(
                  players: players,
                  report: report,
                  onTap: (p) => _push(
                    PlayerStatsScreen(
                      playerId: p.id,
                      playerIds: [for (final player in players) player.id],
                      statsMatchIds: selected != null
                          ? [selected.id]
                          : team == null
                          ? null
                          : [
                              for (final match in scope)
                                if (match.isCompleted) match.id,
                            ],
                      showCharts: team != null && selected == null,
                      comparisonMatchIds: [
                        for (final match in scope)
                          if (match.isCompleted) match.id,
                      ],
                    ),
                  ),
                ),
                _BestPlayersSection(players: players, report: report),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardEmptyState extends StatelessWidget {
  const _DashboardEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const Key('home-stats-empty-state'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Text(
              S.homeStatsEmptyTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              S.homeStatsEmptyBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(36),
              ),
              child: SizedBox(
                width: 128,
                height: 128,
                child: Icon(
                  Icons.query_stats_rounded,
                  size: 76,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardSectionHeading extends StatelessWidget {
  const _DashboardSectionHeading({
    required this.title,
    required this.icon,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Icon(icon, size: 18, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _DashboardCountBadge extends StatelessWidget {
  const _DashboardCountBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = StatColors.of(context).us;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BestPlayersSection extends StatelessWidget {
  const _BestPlayersSection({required this.players, required this.report});

  final List<Player> players;
  final StatsReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = StatColors.of(context);
    final leaders = calculatePlayerAwardLeaders(
      players: players,
      statsFor: (player) => report.player(player.id),
      totalRallies: report.team.totalRallies,
      teamOtherErrors: report.team.otherErrors,
    );
    double? reliabilityFor(PlayerStats stats) => reliabilityScore(
      stats,
      totalRallies: report.team.totalRallies,
      teamOtherErrors: report.team.otherErrors,
    );

    String? valueFor(
      List<Player> winners,
      String Function(PlayerStats) format,
    ) => winners.isEmpty ? null : format(report.player(winners.first.id));

    final awards = [
      _BestPlayerAwardData(
        label: S.mostPoints,
        icon: Icons.stars_rounded,
        color: colors.us,
        leaders: leaders.mostPoints,
        value: valueFor(
          leaders.mostPoints,
          (stats) => '${stats.points} ${S.colPts}',
        ),
      ),
      _BestPlayerAwardData(
        label: S.bestAttacker,
        icon: Icons.sports_volleyball,
        color: colors.attack,
        leaders: leaders.bestAttacker,
        value: valueFor(
          leaders.bestAttacker,
          (stats) => '${fmtAvg(stats.attackContributionScore)} ${S.colAcs}',
        ),
      ),
      _BestPlayerAwardData(
        label: S.bestBlock,
        icon: Icons.block,
        color: colors.them,
        leaders: leaders.bestBlock,
        value: valueFor(
          leaders.bestBlock,
          (stats) => '${stats.blocks} ${S.colB}',
        ),
      ),
      _BestPlayerAwardData(
        label: S.bestService,
        icon: Icons.flash_on,
        color: colors.neutral,
        leaders: leaders.bestService,
        value: valueFor(
          leaders.bestService,
          (stats) => '${fmtPct(stats.serveEfficiencyPct)} ${S.colEff}',
        ),
      ),
      _BestPlayerAwardData(
        label: S.bestReceiver,
        icon: Icons.pan_tool_outlined,
        color: scheme.primary,
        leaders: leaders.bestReceiver,
        value: valueFor(
          leaders.bestReceiver,
          (stats) => '${fmtAvg(stats.reception.contributionScore)} ${S.colRcs}',
        ),
      ),
      _BestPlayerAwardData(
        label: S.mostReliable,
        icon: Icons.verified_user_outlined,
        color: colors.us,
        leaders: leaders.mostReliable,
        value: valueFor(
          leaders.mostReliable,
          (stats) => fmtPct(reliabilityFor(stats)),
        ),
      ),
    ];
    final mvp = leaders.mvp;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DashboardSectionHeading(
          title: S.bestPlayers,
          icon: Icons.emoji_events_outlined,
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 520 ? 3 : 2;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 8) / columns;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final award in awards)
                          SizedBox(
                            width: width,
                            child: _BestPlayerTile(award: award),
                          ),
                      ],
                    );
                  },
                ),
                if (mvp != null) ...[
                  const SizedBox(height: 12),
                  Divider(height: 1, color: scheme.outlineVariant),
                  const SizedBox(height: 12),
                  _MvpBanner(player: mvp),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BestPlayerAwardData {
  const _BestPlayerAwardData({
    required this.label,
    required this.icon,
    required this.color,
    required this.leaders,
    required this.value,
  });

  final String label;
  final IconData icon;
  final Color color;
  final List<Player> leaders;
  final String? value;
}

class _BestPlayerTile extends StatelessWidget {
  const _BestPlayerTile({required this.award});

  final _BestPlayerAwardData award;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(award.icon, size: 17, color: award.color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  award.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (award.leaders.length > 1)
                Text(
                  S.tied,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: award.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (award.leaders.isEmpty)
            Text(
              S.dash,
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (final player in award.leaders)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Text(
                        '${player.number}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          if (award.value case final value?)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MvpBanner extends StatelessWidget {
  const _MvpBanner({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            Icons.emoji_events_rounded,
            color: scheme.onPrimaryContainer,
            size: 26,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.mvp,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  '#${player.number} ${player.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.verified_rounded, color: scheme.onPrimaryContainer),
        ],
      ),
    );
  }
}

class _CurrentFormCard extends StatelessWidget {
  const _CurrentFormCard({required this.matches, required this.report});

  final List<VolleyMatch> matches;
  final StatsReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatColors.of(context);
    final team = report.team;
    final pointDiff = team.pointsWon - team.pointsLost;
    final diffColor = pointDiff == 0
        ? theme.colorScheme.onSurfaceVariant
        : pointDiff > 0
        ? colors.us
        : colors.them;
    final recent = matches.where((match) => matchWinner(match) != null).take(3);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.us.withAlpha(18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.us.withAlpha(50)),
                  ),
                  child: Icon(
                    Icons.sports_volleyball,
                    color: colors.us,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.currentForm.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          for (final match in recent) ...[
                            _FormResultBadge(winner: matchWinner(match)),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            S.matchRecord(team.matchesWon, team.matchesLost),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      S.setsWL,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${team.setsWon}',
                            style: TextStyle(
                              color: colors.us,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const TextSpan(text: ' – '),
                          TextSpan(
                            text: '${team.setsLost}',
                            style: TextStyle(
                              color: colors.them,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      style: theme.textTheme.labelLarge,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _FormMetric(
                    label: S.matchesPlayed,
                    value: '${team.matchesPlayed}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _FormMetric(
                    label: S.pointsWL,
                    value: '${team.pointsWon}–${team.pointsLost}',
                    valueColor: diffColor,
                    detail: '${pointDiff > 0 ? '+' : ''}$pointDiff',
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FormResultBadge extends StatelessWidget {
  const _FormResultBadge({required this.winner});

  final Side? winner;

  @override
  Widget build(BuildContext context) {
    final colors = StatColors.of(context);
    final color = colors.side(winner);
    final label = switch (winner) {
      Side.us => 'W',
      Side.them => 'L',
      null => '–',
    };
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _FormMetric extends StatelessWidget {
  const _FormMetric({
    required this.label,
    required this.value,
    this.valueColor,
    this.detail,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final String? detail;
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
          textAlign: alignEnd ? TextAlign.end : null,
          style: text.bodySmall,
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: alignEnd
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            Flexible(
              child: Text(
                value,
                overflow: TextOverflow.ellipsis,
                textAlign: alignEnd ? TextAlign.end : null,
                style: text.titleMedium?.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (detail != null) ...[
              const SizedBox(width: 6),
              Text(
                detail!,
                style: text.labelMedium?.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ErrorDifferentialChip extends StatelessWidget {
  const _ErrorDifferentialChip({required this.team});

  final TeamStats team;

  @override
  Widget build(BuildContext context) {
    final delta = team.pointsReceived - team.pointsGiven;
    final colors = StatColors.of(context);
    final color = delta > 0
        ? colors.us
        : delta < 0
        ? colors.them
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Chip(
      label: Text(
        S.netDifferential('${delta > 0 ? '+' : ''}$delta'),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.bold),
      ),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color.withValues(alpha: 0.3)),
      backgroundColor: color.withValues(alpha: 0.08),
    );
  }
}

class _Filter<T> extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: _filterDecoration(context, label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          itemHeight: null,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          value: value,
          selectedItemBuilder: (context) => [
            for (final (_, text) in items)
              SizedBox(
                height: _filterValueHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(text, overflow: TextOverflow.ellipsis),
                ),
              ),
          ],
          items: [
            for (final (v, text) in items)
              DropdownMenuItem(
                value: v,
                child: Text(text, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => onChanged(v as T),
        ),
      ),
    );
  }
}

const _filterValueHeight = 40.0;

InputDecoration _filterDecoration(BuildContext context, String label) {
  final scheme = Theme.of(context).colorScheme;
  return InputDecoration(
    labelText: label,
    isDense: true,
    filled: true,
    fillColor: scheme.surfaceContainerLowest,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: scheme.outlineVariant),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
  );
}

class _MatchFilter extends StatelessWidget {
  const _MatchFilter({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<({String? id, String title, String? details})> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: _filterDecoration(context, label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          isExpanded: true,
          itemHeight: null,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          value: value,
          selectedItemBuilder: (context) => [
            for (final item in items)
              SizedBox(
                height: _filterValueHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _MatchFilterOption(
                    title: item.title,
                    details: item.details,
                    selected: true,
                  ),
                ),
              ),
          ],
          items: [
            for (final item in items)
              DropdownMenuItem<String?>(
                value: item.id,
                child: _MatchFilterOption(
                  title: item.title,
                  details: item.details,
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _MatchFilterOption extends StatelessWidget {
  const _MatchFilterOption({
    required this.title,
    required this.details,
    this.selected = false,
  });

  final String title;
  final String? details;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        if (!selected)
          if (details case final detail?)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _ActiveMatchCard extends StatelessWidget {
  const _ActiveMatchCard({required this.match, required this.onTap});

  final VolleyMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final score = store.stateOf(match).score;
    final displayedScore = store.scoreByVenue(match, score.us, score.them);
    return Card(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.primaryContainer,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const Icon(Icons.sports_volleyball, size: 32),
        title: Text('${S.activeMatch} · ${store.matchTitle(match)}'),
        subtitle: Text(
          '${S.setN(match.currentSet.number)} · '
          '${displayedScore.home}–${displayedScore.away}',
        ),
        trailing: FilledButton(onPressed: onTap, child: Text(S.resume)),
        onTap: onTap,
      ),
    );
  }
}
