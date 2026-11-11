import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/stats.dart';
import '../../models/match.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/stats_widgets.dart';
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
    final teamMatches = store.matches.where((m) => team == null || m.teamId == team.id).toList();
    final selected = teamMatches.where((m) => m.id == _matchFilter).firstOrNull;
    final scope = selected == null ? teamMatches.where((m) => m.isCompleted).toList() : [selected];
    final report = computeStats(scope);
    final playerIds = {
      if (selected == null)
        ...(team == null ? club.activePlayers : club.rosterOf(team)).map((p) => p.id),
      for (final m in scope) ...m.participantIds(),
    };
    final players = [for (final id in playerIds) ?club.playerById(id)]
      ..sort((a, b) => a.number.compareTo(b.number));

    return Scaffold(
      appBar: AppBar(title: Text(S.appTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final active in store.activeMatches) ...[
            _ActiveMatchCard(
              match: active,
              onTap: () => _push(LiveMatchScreen(matchId: active.id)),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: club.teams.isEmpty ? null : () => _push(const SetupScreen()),
            icon: const Icon(Icons.add),
            label: Text(S.newMatch, style: const TextStyle(fontSize: 18)),
          ),
          if (club.teams.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(S.needTeam)),
          const SizedBox(height: 16),
          _Filter<String?>(
            label: S.team,
            value: team?.id,
            items: [(null, S.allTeams), for (final t in club.teams) (t.id, t.name)],
            onChanged: (v) => setState(() {
              _teamFilter = v;
              _matchFilter = null;
            }),
          ),
          const SizedBox(height: 12),
          _Filter<String?>(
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
          SectionTitle(S.teamStats),
          StatGrid(teamStatItems(report.team, includeMatches: selected == null)),
          FreePointsSections(report.team),
          SectionTitle(S.playerStats),
          PlayerStatsTable(
            players: players,
            report: report,
            onTap: (p) => _push(
              PlayerStatsScreen(
                playerId: p.id,
                playerIds: [for (final player in players) player.id],
                comparisonMatchIds: [for (final match in scope) if (match.isCompleted) match.id],
              ),
            ),
          ),
        ],
      ),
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
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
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
