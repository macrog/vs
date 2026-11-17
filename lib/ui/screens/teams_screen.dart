import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../l10n/strings.dart';
import '../../models/team.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/stats_widgets.dart';
import '../widgets/tab_page_heading.dart';

class TeamsScreen extends StatelessWidget {
  const TeamsScreen({super.key});

  Future<void> _create(BuildContext context) async {
    final store = StoreScope.read(context);
    if (!store.canAddTeam) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(S.teamLimit(AppStore.freeTeams))),
        );
      return;
    }
    final result = await showTeamDialog(context, store.club);
    if (result == null || !context.mounted) return;
    final team = store.addTeam(
      name: result.name,
      categoryId: result.categoryId,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TeamDetailScreen(teamId: team.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final club = store.club;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context),
        icon: const Icon(Icons.group_add),
        label: Text(S.newTeam),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
          children: [
            TabPageHeading(
              title: S.navTeams,
              subtitle: S.teamsSubtitle,
              badge: S.teamCount(club.teams.length),
            ),
            const SizedBox(height: 16),
            if (club.teams.isEmpty)
              Card(
                margin: EdgeInsets.zero,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Icon(
                          Icons.groups_2_outlined,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        S.noTeams,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => _create(context),
                        icon: const Icon(Icons.add),
                        label: Text(S.newTeam),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final team in club.teams) ...[
                _TeamCard(
                  team: team,
                  category:
                      club.categoryById(team.categoryId)?.name ??
                      S.openCategory,
                  players: club.rosterOf(team).length,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TeamDetailScreen(teamId: team.id),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.team,
    required this.category,
    required this.players,
    required this.onTap,
  });

  final Team team;
  final String category;
  final int players;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = StatColors.of(context).us;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withAlpha(20),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: accent.withAlpha(60)),
                ),
                child: Icon(Icons.groups_2_outlined, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final labelWidth = (constraints.maxWidth - 36)
                            .clamp(0.0, double.infinity)
                            .toDouble();
                        return Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _TeamMetadataBadge(
                              label: category,
                              maxLabelWidth: labelWidth,
                              icon: Icons.category_outlined,
                            ),
                            _TeamMetadataBadge(
                              label: S.teamPlayersCount(players),
                              maxLabelWidth: labelWidth,
                              icon: Icons.people_outline,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamMetadataBadge extends StatelessWidget {
  const _TeamMetadataBadge({
    required this.label,
    required this.maxLabelWidth,
    required this.icon,
  });

  final String label;
  final double maxLabelWidth;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          SizedBox(
            width: maxLabelWidth,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<({String name, String? categoryId})?> showTeamDialog(
  BuildContext context,
  Club club, {
  Team? team,
}) {
  return showDialog<({String name, String? categoryId})>(
    context: context,
    builder: (_) => _TeamDialog(club: club, team: team),
  );
}

class _TeamDialog extends StatefulWidget {
  const _TeamDialog({required this.club, this.team});

  final Club club;
  final Team? team;

  @override
  State<_TeamDialog> createState() => _TeamDialogState();
}

class _TeamDialogState extends State<_TeamDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.team?.name);
  late String? _category = widget.team?.categoryId;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (name: _name.text.trim(), categoryId: _category));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.team == null ? S.newTeam : S.editTeam),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: S.teamName),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? S.nameRequired : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(labelText: S.category),
              items: [
                for (final c in widget.club.sortedCategories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text('${c.name} (${S.yearsRange(c.ageLabel)})'),
                  ),
                DropdownMenuItem(value: null, child: Text(S.openCategory)),
              ],
              onChanged: (v) => setState(() => _category = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(S.save)),
      ],
    );
  }
}

/// Edit a team and pick its players from the club's bench.
class TeamDetailScreen extends StatelessWidget {
  const TeamDetailScreen({super.key, required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final club = store.club;
    final team = club.teamById(teamId);
    if (team == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(S.notFound)),
      );
    }
    final text = Theme.of(context).textTheme;

    Future<void> edit() async {
      final result = await showTeamDialog(context, club, team: team);
      if (result != null) {
        store.updateTeam(
          team,
          name: result.name,
          categoryId: result.categoryId,
        );
      }
    }

    Future<void> delete() async {
      if (store.teamHasMatches(team)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.teamHasMatches)));
        return;
      }
      final ok = await confirmAction(
        context,
        title: S.deleteTeamQ(team.name),
        action: S.delete,
        destructive: true,
      );
      if (!ok || !context.mounted) return;
      Navigator.of(context).pop();
      store.deleteTeam(team);
    }

    int order(Player p) => team.playerIds.contains(p.id)
        ? 0
        : club.isEligible(p, team)
        ? 1
        : 2;
    final players = club.activePlayers
      ..sort((a, b) => order(a).compareTo(order(b)));
    final members = club.rosterOf(team).length;
    final canAdd = store.canAddPlayerTo(team);

    return Scaffold(
      appBar: AppBar(
        title: Text(team.name),
        actions: [
          IconButton(
            tooltip: S.edit,
            icon: const Icon(Icons.edit),
            onPressed: edit,
          ),
          IconButton(
            tooltip: S.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${S.category}: ${club.categoryById(team.categoryId)?.name ?? S.openCategory}',
            style: text.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(S.teamPlayersHint, style: text.bodySmall),
          SectionTitle(
            store.premium
                ? '${S.teamPlayers} ($members)'
                : '${S.teamPlayers} ($members/${AppStore.freePlayersPerTeam})',
          ),
          if (!canAdd) ...[
            Text(
              S.playerLimit(AppStore.freePlayersPerTeam),
              style: text.bodySmall,
            ),
            const SizedBox(height: 8),
          ],
          if (players.isEmpty) Text(S.noPlayers),
          for (final p in players)
            () {
              final member = team.playerIds.contains(p.id);
              final eligible = club.isEligible(p, team);
              final category =
                  club.categoryById(p.categoryId)?.name ?? S.noCategory;
              return CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: member,
                onChanged: member || (eligible && canAdd)
                    ? (v) => store.setTeamPlayer(team, p, member: v ?? false)
                    : null,
                secondary: CircleAvatar(child: Text('${p.number}')),
                title: Text(p.name),
                subtitle: Text(
                  eligible
                      ? [
                          category,
                          if (p.birthYear != null) '${p.birthYear}',
                        ].join(' · ')
                      : member
                      ? S.noLongerEligible
                      : S.tooOldFor(category),
                  style: eligible
                      ? null
                      : TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              );
            }(),
        ],
      ),
    );
  }
}
