import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../store_scope.dart';
import '../widgets/event_tile.dart';

/// Chronological, read-only list of every event in a match.
class EventHistoryScreen extends StatefulWidget {
  const EventHistoryScreen({super.key, required this.matchId});

  final String matchId;

  @override
  State<EventHistoryScreen> createState() => _EventHistoryScreenState();
}

class _EventHistoryScreenState extends State<EventHistoryScreen> {
  /// null = all players.
  String? _playerId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final m = store.matchById(widget.matchId);
    if (m == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(S.notFound)));
    }
    final club = store.club;
    final players = [
      for (final id in m.participantIds()) ?club.playerById(id),
    ]..sort((a, b) => a.number.compareTo(b.number));
    final playerId = _playerId;
    final sets = [
      for (final s in m.sets)
        (
          number: s.number,
          events: m
              .eventsForSet(s.number)
              .where((e) => playerId == null || e.involves(playerId))
              .toList(),
        ),
    ].where((s) => s.events.isNotEmpty).toList();

    return Scaffold(
      appBar: AppBar(title: Text('${S.eventHistory} · ${S.vs(m.opponent)}')),
      body: m.events.isEmpty
          ? Center(child: Text(S.noEvents))
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: S.colPlayer,
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        isExpanded: true,
                        value: playerId,
                        items: [
                          DropdownMenuItem(value: null, child: Text(S.allPlayers)),
                          for (final p in players)
                            DropdownMenuItem(
                              value: p.id,
                              child: Text(p.label, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (v) => setState(() => _playerId = v),
                      ),
                    ),
                  ),
                ),
                if (sets.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(child: Text(S.noPlayerEvents)),
                  ),
                for (final s in sets) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(S.setN(s.number),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  for (final e in s.events) EventTile(event: e, match: m, club: club),
                ],
              ],
            ),
    );
  }
}
