import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/strings.dart';
import '../../models/enums.dart';
import '../../models/team.dart';
import '../store_scope.dart';
import '../widgets/dialogs.dart';
import 'player_stats_screen.dart';

/// The club's "bench": every player, regardless of team.
class PlayersScreen extends StatelessWidget {
  const PlayersScreen({super.key});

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
    final players = club.activePlayers;
    final playerIds = players.map((player) => player.id).toSet();
    final comparisonMatchIds = [
      for (final match in store.matches)
        if (match.isCompleted && match.participantIds().any(playerIds.contains))
          match.id,
    ];
    final year = store.categoriesYear;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.navPlayers),
        actions: [
          TextButton.icon(
            onPressed: players.isEmpty
                ? null
                : () => _updateCategories(context),
            icon: const Icon(Icons.autorenew),
            label: Text(S.updateCategories),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, null),
        icon: const Icon(Icons.person_add),
        label: Text(S.addPlayer),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          if (year != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                S.categoriesYear(year),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (players.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(S.noPlayers),
            ),
          for (final p in players)
            ListTile(
              leading: CircleAvatar(child: Text('${p.number}')),
              title: Text(p.name),
              subtitle: Text(
                [
                  [
                    club.categoryById(p.categoryId)?.name ?? S.noCategory,
                    if (p.birthYear != null) '${p.birthYear}',
                    if (p.defaultPosition != null)
                      S.positionShort(p.defaultPosition!),
                    if (p.role != null) S.playerRoleName(p.role!),
                  ].join(' · '),
                  if (club.teams.any((t) => t.playerIds.contains(p.id)))
                    club.teams
                        .where((t) => t.playerIds.contains(p.id))
                        .map((t) => t.name)
                        .join(', '),
                ].join('\n'),
              ),
              isThreeLine: club.teams.any((t) => t.playerIds.contains(p.id)),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PlayerStatsScreen(
                    playerId: p.id,
                    playerIds: [for (final player in players) player.id],
                    comparisonMatchIds: comparisonMatchIds,
                  ),
                ),
              ),
              trailing: PopupMenuButton<bool>(
                onSelected: (edit) =>
                    edit ? _edit(context, p) : _remove(context, p),
                itemBuilder: (_) => [
                  PopupMenuItem(value: true, child: Text(S.edit)),
                  PopupMenuItem(value: false, child: Text(S.delete)),
                ],
              ),
            ),
        ],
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
