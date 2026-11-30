import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/strings.dart';
import '../../logic/stats.dart';
import '../../models/enums.dart';
import '../../models/team.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import 'player_stats_screen.dart';

/// The club's "bench": every player, regardless of team.
class PlayersScreen extends StatefulWidget {
  const PlayersScreen({super.key});

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  static const _allTeams = '__all_teams__';
  static const _uncategorized = '__uncategorized__';

  final _searchController = TextEditingController();
  String? _teamFilter;
  String? _categoryFilter;
  PlayerRole? _roleFilter;
  bool _searchOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _edit(BuildContext context, Player? player) async {
    final store = StoreScope.read(context);
    final result =
        await showDialog<
          ({
            String name,
            int number,
            int? birthYear,
            int? position,
            PlayerRole? role,
          })
        >(
          context: context,
          builder: (_) => _PlayerDialog(club: store.club, player: player),
        );
    if (result == null) return;
    if (player == null) {
      store.addPlayer(
        name: result.name,
        number: result.number,
        birthYear: result.birthYear,
        defaultPosition: result.position,
        role: result.role,
      );
    } else {
      store.updatePlayer(
        player,
        name: result.name,
        number: result.number,
        birthYear: result.birthYear,
        defaultPosition: result.position,
        role: result.role,
      );
    }
  }

  Future<void> _remove(BuildContext context, Player player) async {
    final store = StoreScope.read(context);
    final used = store.matches.any(
      (m) => m.participantIds().contains(player.id),
    );
    final ok = await confirmAction(
      context,
      title: S.removePlayerQ(player.label),
      body: used ? S.removePlayerUsed : null,
      action: S.delete,
      destructive: true,
    );
    if (ok) store.removePlayer(player);
  }

  Future<void> _updateCategories(BuildContext context) async {
    final store = StoreScope.read(context);
    final year = DateTime.now().year;
    final ok = await confirmAction(
      context,
      title: S.updateCategoriesQ,
      body: S.updateCategoriesBody(year),
      action: S.update,
    );
    if (!ok || !context.mounted) return;
    final changed = store.reassignCategories(year: year);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(S.categoriesUpdated(changed))));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final club = store.club;
    final allPlayers = club.activePlayers;
    final roster = allPlayers
        .where(
          (player) =>
              _teamFilter == null ||
              club.teamById(_teamFilter)?.playerIds.contains(player.id) == true,
        )
        .toList();
    final team = club.teamById(_teamFilter);
    final categories = club.sortedCategories
        .where((category) => roster.any((p) => p.categoryId == category.id))
        .toList();
    final roles = PlayerRole.values
        .where((role) => roster.any((p) => p.role == role))
        .toList();
    final query = _searchController.text.trim().toLowerCase();
    final players = roster.where((player) {
      if (_categoryFilter == _uncategorized && player.categoryId != null) {
        return false;
      }
      if (_categoryFilter != null &&
          _categoryFilter != _uncategorized &&
          player.categoryId != _categoryFilter) {
        return false;
      }
      if (_roleFilter != null && player.role != _roleFilter) return false;
      if (query.isNotEmpty &&
          !player.name.toLowerCase().contains(query) &&
          !player.number.toString().contains(query)) {
        return false;
      }
      return true;
    }).toList();
    final playerIds = allPlayers.map((player) => player.id).toSet();
    final comparisonMatchIds = [
      for (final match in store.matches)
        if (match.isCompleted && match.participantIds().any(playerIds.contains))
          match.id,
    ];
    final hasStatsScope = _teamFilter != null || _categoryFilter != null;
    final statsMatchIds = hasStatsScope
        ? [
            for (final match in store.matches)
              if (match.isCompleted &&
                  (_teamFilter != null
                      ? match.teamId == _teamFilter
                      : club.teamById(match.teamId)?.categoryId ==
                            (_categoryFilter == _uncategorized
                                ? null
                                : _categoryFilter)))
                match.id,
          ]
        : null;
    final rosterMatchIds = (statsMatchIds ?? comparisonMatchIds).toSet();
    final rosterMatches = store.matches
        .where(
          (match) => match.isCompleted && rosterMatchIds.contains(match.id),
        )
        .toList();
    final rosterReport = computeStats(rosterMatches);
    final playerMatchCounts = {for (final player in allPlayers) player.id: 0};
    for (final match in rosterMatches) {
      for (final playerId in match.participantIds()) {
        if (playerMatchCounts.containsKey(playerId)) {
          playerMatchCounts[playerId] = playerMatchCounts[playerId]! + 1;
        }
      }
    }
    final year = store.categoriesYear;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: PopupMenuButton<String>(
                    tooltip: S.team,
                    onSelected: (id) => setState(() {
                      _teamFilter = id == _allTeams ? null : id;
                      _categoryFilter = null;
                      _roleFilter = null;
                    }),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: _allTeams,
                        child: Text('${S.allTeams} (${allPlayers.length})'),
                      ),
                      for (final option in club.teams)
                        PopupMenuItem(
                          value: option.id,
                          child: Text(
                            '${option.name} (${club.rosterOf(option).length})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    child: _TeamSelector(name: team?.name ?? S.allTeams),
                  ),
                ),
                if (year != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Text(
                      S.seasonLabel(year),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                IconButton(
                  tooltip: S.searchPlayers,
                  onPressed: () => setState(() {
                    _searchOpen = !_searchOpen;
                    if (!_searchOpen) _searchController.clear();
                  }),
                  icon: Icon(_searchOpen ? Icons.close : Icons.search),
                ),
              ],
            ),
            if (_searchOpen) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: S.searchPlayersHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: S.clear,
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        ),
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surfaceContainerLowest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: scheme.primary, width: 2),
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: StatColors.of(context).usContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: Text(
                        '${roster.length} ${S.navPlayers}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: StatColors.of(context).onUsContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: () => _edit(context, null),
                        icon: const Icon(Icons.add),
                        label: Text(
                          S.addPlayer,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (store.canManageCategories)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: allPlayers.isEmpty
                      ? null
                      : () => _updateCategories(context),
                  icon: const Icon(Icons.sync, size: 17),
                  label: Text(S.updateCategories),
                ),
              ),
            if (year != null) _CategoryNotice(year: year),
            if (roster.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _RosterFilterChip(
                        label: S.allPlayersCount(roster.length),
                        selected:
                            _categoryFilter == null && _roleFilter == null,
                        onSelected: () => setState(() {
                          _categoryFilter = null;
                          _roleFilter = null;
                        }),
                      ),
                      for (final category in categories)
                        _RosterFilterChip(
                          label: S.playersForCategoryCount(
                            category.name,
                            roster
                                .where((p) => p.categoryId == category.id)
                                .length,
                          ),
                          selected: _categoryFilter == category.id,
                          onSelected: () => setState(() {
                            _categoryFilter = category.id;
                            _roleFilter = null;
                          }),
                        ),
                      if (roster.any((p) => p.categoryId == null))
                        _RosterFilterChip(
                          label: S.playersForCategoryCount(
                            S.noCategory,
                            roster.where((p) => p.categoryId == null).length,
                          ),
                          selected: _categoryFilter == _uncategorized,
                          onSelected: () => setState(() {
                            _categoryFilter = _uncategorized;
                            _roleFilter = null;
                          }),
                        ),
                      for (final role in roles)
                        _RosterFilterChip(
                          label:
                              '${S.playerRoleAbbreviation(role)} '
                              '(${roster.where((p) => p.role == role).length})',
                          selected: _roleFilter == role,
                          onSelected: () => setState(() {
                            _roleFilter = role;
                            _categoryFilter = null;
                          }),
                          accent: true,
                        ),
                    ],
                  ),
                ),
              ),
            if (players.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _EmptyRoster(
                  message: allPlayers.isEmpty
                      ? S.noPlayers
                      : S.noPlayersForFilter,
                ),
              ),
            for (final player in players) ...[
              _PlayerRosterCard(
                player: player,
                stats: rosterReport.player(player.id),
                matchesPlayed: playerMatchCounts[player.id] ?? 0,
                categoryName:
                    club.categoryById(player.categoryId)?.name ?? S.noCategory,
                age: player.birthYear == null
                    ? null
                    : DateTime.now().year - player.birthYear!,
                teams: club.teams
                    .where((t) => t.playerIds.contains(player.id))
                    .map((t) => t.name)
                    .toList(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PlayerStatsScreen(
                      playerId: player.id,
                      playerIds: [
                        for (final rosterPlayer
                            in hasStatsScope ? players : allPlayers)
                          rosterPlayer.id,
                      ],
                      statsMatchIds: statsMatchIds,
                      showCharts: hasStatsScope,
                      comparisonMatchIds: statsMatchIds ?? comparisonMatchIds,
                    ),
                  ),
                ),
                onEdit: () => _edit(context, player),
                onDelete: () => _remove(context, player),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _TeamSelector extends StatelessWidget {
  const _TeamSelector({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: S.team,
        isDense: true,
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, size: 9, color: StatColors.of(context).us),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.keyboard_arrow_down,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _CategoryNotice extends StatelessWidget {
  const _CategoryNotice({required this.year});

  final int year;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.calendar_month_outlined,
            color: theme.colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.categoriesYear(year),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  S.categoryValidationHint,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.check_circle_outline,
            color: theme.colorScheme.onSecondaryContainer,
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _RosterFilterChip extends StatelessWidget {
  const _RosterFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.accent = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        showCheckmark: false,
        side: BorderSide(
          color: selected || accent
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        selectedColor: theme.colorScheme.primaryContainer,
        labelStyle: theme.textTheme.labelMedium?.copyWith(
          color: selected
              ? theme.colorScheme.onPrimaryContainer
              : theme.colorScheme.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _EmptyRoster extends StatelessWidget {
  const _EmptyRoster({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(
              Icons.groups_2_outlined,
              size: 36,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _PlayerRosterCard extends StatelessWidget {
  const _PlayerRosterCard({
    required this.player,
    required this.stats,
    required this.matchesPlayed,
    required this.categoryName,
    required this.age,
    required this.teams,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Player player;
  final PlayerStats stats;
  final int matchesPlayed;
  final String categoryName;
  final int? age;
  final List<String> teams;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = StatColors.of(context);
    final attackErrorPct = stats.attacks == 0
        ? null
        : stats.attackErrors * 100 / stats.attacks;
    final serveInPlayPct = stats.serves == 0
        ? null
        : (stats.serves - stats.serviceErrors) * 100 / stats.serves;
    final receptionErrorPct = stats.reception.total == 0
        ? null
        : stats.reception.errors * 100 / stats.reception.total;
    final metrics = switch (player.role) {
      PlayerRole.setter => [
        (S.kills, fmtPct(stats.killPct), colors.us),
        (S.aces, '${stats.aces}', scheme.primary),
        (S.inPlay, fmtPct(serveInPlayPct), scheme.onSurface),
      ],
      PlayerRole.middleBlocker => [
        (S.kills, fmtPct(stats.killPct), colors.us),
        (S.blocks, '${stats.blocks}', scheme.primary),
        (S.attackErrors, fmtPct(attackErrorPct), colors.them),
      ],
      PlayerRole.libero || PlayerRole.defensiveSpecialist => [
        (S.perfectPct, fmtPct(stats.reception.perfectPct), colors.us),
        (S.receptions, '${stats.reception.total}', scheme.primary),
        (S.receptionErrors, fmtPct(receptionErrorPct), colors.them),
      ],
      _ => [
        (S.kills, fmtPct(stats.killPct), colors.us),
        (S.aces, '${stats.aces}', scheme.primary),
        (S.perfectPct, fmtPct(stats.reception.perfectPct), scheme.onSurface),
      ],
    };
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '#${player.number}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 3,
                          children: [
                            if (player.role case final role?)
                              Text(
                                S.playerRoleName(role),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            if (player.role != null) _MetaSeparator(),
                            Text(
                              categoryName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (player.birthYear case final birthYear?) ...[
                              _MetaSeparator(),
                              Text(
                                '$birthYear${age == null ? '' : ' (${S.ageYears(age!)})'}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (player.defaultPosition case final position?) ...[
                          const SizedBox(height: 8),
                          _PlayerTag(
                            label:
                                '${S.positionShort(position)} · '
                                '${S.defaultPositionTag}',
                            accent: true,
                          ),
                        ],
                        if (teams.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            children: [
                              for (final team in teams) _PlayerTag(label: team),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Text(
                          '$matchesPlayed ${S.navMatches}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      PopupMenuButton<bool>(
                        tooltip: S.playerActions,
                        padding: EdgeInsets.zero,
                        onSelected: (edit) => edit ? onEdit() : onDelete(),
                        itemBuilder: (_) => [
                          PopupMenuItem(value: true, child: Text(S.edit)),
                          PopupMenuItem(value: false, child: Text(S.delete)),
                        ],
                        icon: Icon(
                          Icons.more_vert,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final (label, value, color) in metrics) ...[
                    if (label != metrics.first.$1) const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaSeparator extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text('·', style: TextStyle(color: Theme.of(context).colorScheme.outline));
}

class _PlayerTag extends StatelessWidget {
  const _PlayerTag({required this.label, this.accent = false});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent
            ? theme.colorScheme.tertiaryContainer
            : theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: accent
              ? theme.colorScheme.onTertiaryContainer
              : theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PlayerDialog extends StatefulWidget {
  const _PlayerDialog({required this.club, this.player});

  final Club club;
  final Player? player;

  @override
  State<_PlayerDialog> createState() => _PlayerDialogState();
}

class _PlayerDialogState extends State<_PlayerDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.player?.name);
  late final _number = TextEditingController(
    text: widget.player?.number.toString(),
  );
  late final _birthYear = TextEditingController(
    text: widget.player?.birthYear?.toString(),
  );
  late int? _position = widget.player?.defaultPosition;
  late PlayerRole? _role = widget.player?.role;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _birthYear.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (
      name: _name.text.trim(),
      number: int.parse(_number.text),
      birthYear: int.tryParse(_birthYear.text),
      position: _position,
      role: _role,
    ));
  }

  String? _categoryPreview() {
    final year = int.tryParse(_birthYear.text);
    if (year == null || _birthYear.text.length != 4) return null;
    final age = DateTime.now().year - year;
    final category = widget.club.categoryForAge(age);
    return '${category?.name ?? S.noCategory} (${S.ageYears(age)})';
  }

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;
    return AlertDialog(
      title: Text(widget.player == null ? S.addPlayer : S.editPlayer),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: S.playerName),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? S.nameRequired : null,
              ),
              TextFormField(
                controller: _number,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: S.jerseyNumber),
                validator: (v) =>
                    int.tryParse(v ?? '') == null ? S.numberInvalid : null,
              ),
              TextFormField(
                controller: _birthYear,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: InputDecoration(
                  labelText: S.birthYear,
                  helperText: _categoryPreview(),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  final y = int.tryParse(v);
                  return y == null || y < 1900 || y > currentYear
                      ? S.birthYearInvalid
                      : null;
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: _position,
                isExpanded: true,
                decoration: InputDecoration(labelText: S.defaultPosition),
                items: [
                  DropdownMenuItem(value: null, child: Text(S.none)),
                  for (var p = 1; p <= 6; p++)
                    DropdownMenuItem(value: p, child: Text(S.positionName(p))),
                ],
                onChanged: (v) => setState(() => _position = v),
              ),
              DropdownButtonFormField<PlayerRole?>(
                initialValue: _role,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: S.playerRole,
                  helperText: _role == null
                      ? null
                      : S.playerRoleDescription(_role!),
                ),
                items: [
                  DropdownMenuItem(value: null, child: Text(S.none)),
                  for (final role in PlayerRole.values)
                    DropdownMenuItem(
                      value: role,
                      child: Text(S.playerRoleName(role)),
                    ),
                ],
                onChanged: (v) => setState(() => _role = v),
              ),
            ],
          ),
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
