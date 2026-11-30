import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../models/team.dart';
import 'court_diagram.dart';

class LineupEditor extends StatelessWidget {
  const LineupEditor({
    super.key,
    required this.club,
    required this.candidates,
    required this.lineup,
    required this.onChanged,
  });

  final Club club;

  /// Players that may be placed on court.
  final List<Player> candidates;
  final List<String?> lineup;
  final ValueChanged<List<String?>> onChanged;

  Future<void> _pick(BuildContext context, int pos) async {
    final current = lineup[pos - 1];
    final zone = CourtDiagram.zonesFor(lineup.length)[pos - 1];
    final result = await showModalBottomSheet<({String? id})>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                S.assignTo(S.positionName(zone)),
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            for (final p in candidates)
              ListTile(
                leading: CircleAvatar(child: Text('${p.number}')),
                title: Text(p.name),
                subtitle: lineup.contains(p.id) && p.id != current
                    ? Text(
                        S.currentlyAt(
                          S.positionShort(
                            CourtDiagram.zonesFor(lineup.length)[lineup.indexOf(
                              p.id,
                            )],
                          ),
                        ),
                      )
                    : null,
                selected: p.id == current,
                onTap: () => Navigator.pop(ctx, (id: p.id)),
              ),
            if (current != null)
              ListTile(
                leading: const Icon(Icons.clear),
                title: Text(S.clear),
                onTap: () => Navigator.pop(ctx, (id: null)),
              ),
          ],
        ),
      ),
    );
    if (result == null) return;
    final next = List<String?>.of(lineup);
    final id = result.id;
    final previousSlot = id == null ? -1 : next.indexOf(id);
    // Picking a player already on court swaps the two positions.
    if (previousSlot >= 0) next[previousSlot] = current;
    next[pos - 1] = id;
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CourtDiagram(
          lineup: lineup,
          club: club,
          onTapPosition: (pos) => _pick(context, pos),
        ),
        Row(
          children: [
            Expanded(child: Text(S.tapToAssign)),
            TextButton.icon(
              onPressed: () => onChanged([...lineup.skip(1), lineup.first]),
              icon: const Icon(Icons.rotate_right),
              label: Text(S.rotate),
            ),
          ],
        ),
      ],
    );
  }
}
