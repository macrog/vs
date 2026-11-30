import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../models/enums.dart';
import '../../models/team.dart';
import '../theme.dart';
import 'court_diagram.dart';

/// Lists the on-court players in the same order as the court diagram.
class OnCourtPlayerGrid extends StatelessWidget {
  const OnCourtPlayerGrid({
    super.key,
    required this.club,
    required this.rotation,
    required this.selected,
    required this.onTap,
  });

  final Club club;
  final List<String> rotation;
  final Set<String> selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final width = (c.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final zone in CourtDiagram.rowsFor(
              rotation.length,
            ).expand((r) => r))
              SizedBox(
                width: width,
                height: 64,
                child: Builder(
                  builder: (context) {
                    final slot = CourtDiagram.slotForZone(
                      rotation.length,
                      zone,
                    )!;
                    final id = rotation[slot - 1];
                    final p = club.playerById(id);
                    final isSelected = selected.contains(id);
                    return Material(
                      color: isSelected
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => onTap(id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '#${p?.number ?? '?'}',
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${p?.name ?? S.unknownPlayer} · ${S.positionShort(zone)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Returns null if dismissed, an empty list for "no player".
Future<List<String>?> showPlayerPicker(
  BuildContext context, {
  required Club club,
  required List<String> rotation,
  required String title,
  bool multi = false,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => _PlayerPickerSheet(
      club: club,
      rotation: rotation,
      title: title,
      multi: multi,
    ),
  );
}

class _PlayerPickerSheet extends StatefulWidget {
  const _PlayerPickerSheet({
    required this.club,
    required this.rotation,
    required this.title,
    required this.multi,
  });

  final Club club;
  final List<String> rotation;
  final String title;
  final bool multi;

  @override
  State<_PlayerPickerSheet> createState() => _PlayerPickerSheetState();
}

class _PlayerPickerSheetState extends State<_PlayerPickerSheet> {
  final _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: text.titleLarge),
            Text(widget.multi ? S.selectPlayers : S.selectPlayer),
            const SizedBox(height: 12),
            OnCourtPlayerGrid(
              club: widget.club,
              rotation: widget.rotation,
              selected: _selected,
              onTap: (id) {
                if (!widget.multi) {
                  Navigator.pop(context, [id]);
                  return;
                }
                setState(() {
                  if (!_selected.remove(id)) _selected.add(id);
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, <String>[]),
                  child: Text(S.noPlayer),
                ),
                const Spacer(),
                if (widget.multi)
                  FilledButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () => Navigator.pop(context, _selected.toList()),
                    child: Text(S.save),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<({String outId, String inId})?> showSubstitutionSheet(
  BuildContext context, {
  required Club club,
  required List<String> rotation,
  required List<Player> bench,
}) {
  return showModalBottomSheet<({String outId, String inId})>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) =>
        _SubstitutionSheet(club: club, rotation: rotation, bench: bench),
  );
}

Future<({String outId, String inId})?> showLiberoExchangeSheet(
  BuildContext context, {
  required Club club,
  required List<({String outId, String inId})> exchanges,
}) {
  return showModalBottomSheet<({String outId, String inId})>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(S.liberoExchange, style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final exchange in exchanges)
            ListTile(
              leading: const Icon(Icons.sync_alt),
              title: Text(
                S.liberoExchangeEvent(
                  club.playerById(exchange.inId)?.label ?? S.unknownPlayer,
                  club.playerById(exchange.outId)?.label ?? S.unknownPlayer,
                ),
              ),
              onTap: () => Navigator.pop(ctx, exchange),
            ),
          if (exchanges.isEmpty) Text(S.noLiberoExchange),
        ],
      ),
    ),
  );
}

class _SubstitutionSheet extends StatefulWidget {
  const _SubstitutionSheet({
    required this.club,
    required this.rotation,
    required this.bench,
  });

  final Club club;
  final List<String> rotation;
  final List<Player> bench;

  @override
  State<_SubstitutionSheet> createState() => _SubstitutionSheetState();
}

class _SubstitutionSheetState extends State<_SubstitutionSheet> {
  String? _out;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final out = _out;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.substitution, style: text.titleLarge),
            const SizedBox(height: 8),
            Text(S.playerOut, style: text.titleSmall),
            const SizedBox(height: 8),
            OnCourtPlayerGrid(
              club: widget.club,
              rotation: widget.rotation,
              selected: out == null ? const {} : {out},
              onTap: (id) => setState(() => _out = id),
            ),
            const SizedBox(height: 16),
            Text(S.playerIn, style: text.titleSmall),
            const SizedBox(height: 8),
            if (widget.bench.isEmpty)
              Text(S.noBench)
            else
              LayoutBuilder(
                builder: (context, c) {
                  final width = (c.maxWidth - 16) / 3;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in widget.bench)
                        SizedBox(
                          width: width,
                          child: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(56),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            onPressed: out == null
                                ? null
                                : () => Navigator.pop(context, (
                                    outId: out,
                                    inId: p.id,
                                  )),
                            child: Text(
                              p.label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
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

/// Returns the on-court player to trade positions with [playerId], or null.
Future<String?> showSwapSheet(
  BuildContext context, {
  required Club club,
  required List<String> rotation,
  required String playerId,
  required int position,
}) {
  final text = Theme.of(context).textTheme;
  final player = club.playerById(playerId)?.label ?? S.unknownPlayer;
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.swapTitle, style: text.titleLarge),
            const SizedBox(height: 4),
            Text(S.swapWith(player, S.positionShort(position))),
            const SizedBox(height: 12),
            OnCourtPlayerGrid(
              club: club,
              rotation: rotation,
              selected: {playerId},
              onTap: (id) {
                if (id != playerId) Navigator.pop(ctx, id);
              },
            ),
            const SizedBox(height: 12),
            Text(S.swapHint, style: text.bodySmall),
          ],
        ),
      ),
    ),
  );
}

Future<({String playerId, int rating})?> showReceptionSheet(
  BuildContext context, {
  required Club club,
  required List<String> rotation,
  String? initialPlayerId,
}) {
  return showModalBottomSheet<({String playerId, int rating})>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => _ReceptionSheet(
      club: club,
      rotation: rotation,
      initialPlayerId: initialPlayerId,
    ),
  );
}

class _ReceptionSheet extends StatefulWidget {
  const _ReceptionSheet({
    required this.club,
    required this.rotation,
    this.initialPlayerId,
  });

  final Club club;
  final List<String> rotation;
  final String? initialPlayerId;

  @override
  State<_ReceptionSheet> createState() => _ReceptionSheetState();
}

class _ReceptionSheetState extends State<_ReceptionSheet> {
  late String? _player = widget.initialPlayerId;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final player = _player;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.reception, style: text.titleLarge),
            Text(S.whoReceived),
            const SizedBox(height: 12),
            OnCourtPlayerGrid(
              club: widget.club,
              rotation: widget.rotation,
              selected: player == null ? const {} : {player},
              onTap: (id) => setState(() => _player = id),
            ),
            const SizedBox(height: 16),
            for (final r in const [3, 2, 1, 0])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _RatingButton(
                  rating: r,
                  onTap: player == null
                      ? null
                      : () => Navigator.pop(context, (
                          playerId: player,
                          rating: r,
                        )),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum PlayerActionType { reception, kill, attackAttempt, attackError, block }

typedef PlayerAction = ({PlayerActionType type, int? rating});

/// Everything that can be recorded for one on-court player.
/// While receiving the serve only the reception can be recorded.
Future<PlayerAction?> showPlayerActionSheet(
  BuildContext context, {
  required Player? player,
  required int position,
  required bool canReceive,
}) {
  return showModalBottomSheet<PlayerAction>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final text = Theme.of(ctx).textTheme;
      final colors = StatColors.of(ctx);
      void pick(PlayerActionType type, [int? rating]) =>
          Navigator.pop(ctx, (type: type, rating: rating));
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${player?.label ?? S.unknownPlayer} · ${S.positionShort(position)}',
                style: text.titleLarge,
              ),
              if (canReceive) ...[
                const SizedBox(height: 12),
                Text(S.reception, style: text.titleSmall),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final r in const [3, 2, 1, 0])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: _CompactRating(
                            rating: r,
                            onTap: () => pick(PlayerActionType.reception, r),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (!canReceive) ...[
                const SizedBox(height: 16),
                Text(S.attack, style: text.titleSmall),
                const SizedBox(height: 6),
                _ActionButton(
                  label: S.pointTypeLabel(PointType.attackKill),
                  hint: S.killHint,
                  color: colors.us,
                  icon: Icons.add_circle,
                  onTap: () => pick(PlayerActionType.kill),
                ),
                _ActionButton(
                  label: S.attackAttempt,
                  hint: S.attackAttemptHint,
                  color: colors.attack,
                  icon: Icons.sports_handball,
                  onTap: () => pick(PlayerActionType.attackAttempt),
                ),
                _ActionButton(
                  label: S.pointTypeLabel(PointType.attackError),
                  hint: S.attackErrorHint,
                  color: colors.them,
                  icon: Icons.remove_circle,
                  onTap: () => pick(PlayerActionType.attackError),
                ),
                const SizedBox(height: 16),
                Text(S.block, style: text.titleSmall),
                const SizedBox(height: 6),
                _ActionButton(
                  label: S.pointTypeLabel(PointType.blockPoint),
                  hint: S.blockHint,
                  color: colors.us,
                  icon: Icons.front_hand,
                  onTap: () => pick(PlayerActionType.block),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.hint,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String hint;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: color.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: text.titleMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(hint, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactRating extends StatelessWidget {
  const _CompactRating({required this.rating, required this.onTap});

  final int rating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ratingColor(context, rating),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$rating',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                S.ratingTitle(rating),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({required this.rating, this.onTap});

  final int rating;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = ratingColor(context, rating);
    return Material(
      color: onTap == null ? color.withValues(alpha: 0.35) : color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Text(
                '$rating',
                style: text.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.ratingTitle(rating),
                      style: text.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      S.ratingDescription(rating),
                      style: text.bodySmall?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
