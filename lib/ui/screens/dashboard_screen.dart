import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../logic/stats.dart';
import '../../models/enums.dart';
import '../../models/match.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/stats_widgets.dart';
import '../widgets/tab_page_heading.dart';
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
              Row(
                children: [
                  Expanded(
                    child: _Filter<String?>(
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
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Filter<String?>(
                      label: S.filterMatch,
                      value: selected?.id,
                      items: [
                        (null, S.allCompletedMatches),
                        for (final m in teamMatches)
                          (
                            m.id,
                            '${store.matchTitle(m)} · ${fmtDate(m.createdAt)}'
                                '${m.isCompleted ? '' : ' · ${S.inProgress}'}',
                          ),
                      ],
                      onChanged: (v) => setState(() => _matchFilter = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TabPageHeading(
                title: S.navHome,
                subtitle: team?.name ?? S.allTeams,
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
              const SizedBox(height: 12),
              for (final active in store.activeMatches) ...[
                _ActiveMatchCard(
                  match: active,
                  onTap: () => _push(LiveMatchScreen(matchId: active.id)),
                ),
                const SizedBox(height: 12),
              ],
              _CurrentFormCard(matches: completedMatches, report: report),
              if (club.teams.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(S.needTeam),
                ),
              _DashboardSectionHeading(
                title: S.teamStats,
                icon: Icons.query_stats_outlined,
              ),
              StatGrid(
                teamStatItems(
                  report.team,
                  includeMatches: selected == null,
                  includeReception: false,
                  includeKillPct: false,
                ),
                badges: {S.kills: fmtPct(report.team.killPct)},
              ),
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
                    statsMatchIds: selected == null ? null : [selected.id],
                    comparisonMatchIds: [
                      for (final match in scope)
                        if (match.isCompleted) match.id,
                    ],
                  ),
                ),
              ),
            ],
          ),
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
  });

  final String label;
  final String value;
  final Color? valueColor;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall),
        const SizedBox(height: 2),
        Row(
          children: [
            Flexible(
              child: Text(
                value,
                overflow: TextOverflow.ellipsis,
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
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          value: value,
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
