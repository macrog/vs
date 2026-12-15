import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../models/enums.dart';
import '../../models/match.dart';
import '../../models/team.dart';
import '../store_scope.dart';
import '../widgets/court_diagram.dart';
import '../widgets/lineup_editor.dart';
import 'live_match_screen.dart';

/// New match setup, or the setup of the next set when [match] is given.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, this.match});

  final VolleyMatch? match;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _opponent = TextEditingController();
  MatchSettings _settings = const MatchSettings();
  List<String?> _lineup = List.filled(6, null);
  Side _firstServer = Side.us;
  int _firstServerPosition = 1;
  String? _teamId;
  bool _isHome = true;
  bool _initialized = false;

  Team? get _team => StoreScope.read(context).club.teamById(_teamId);

  List<Player> get _candidates {
    final team = _team;
    if (team == null) return const [];
    final store = StoreScope.read(context);
    final candidates = store.candidatesFor(team);
    final match = widget.match;
    return match == null
        ? candidates
        : candidates
              .where((p) => !store.isPlayerDisqualified(match, p.id))
              .toList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final store = StoreScope.read(context);
    final m = widget.match;
    if (m != null) {
      _teamId = m.teamId;
      final allowed = _candidates.map((p) => p.id).toSet();
      _settings = m.settings;
      _lineup = [
        for (final id in m.currentSet.startingLineup)
          allowed.contains(id) ? id : null,
      ];
      _firstServer = m.currentSet.firstServer.other;
    } else {
      final lastTeam = store.matches.map((m) => m.teamId).firstOrNull;
      _teamId =
          store.club.teamById(lastTeam)?.id ?? store.club.teams.firstOrNull?.id;
      _settings = store.defaultSettings;
      _lineup = _defaultLineup(_settings.playersOnCourt);
    }
  }

  List<String?> _defaultLineup(int size) {
    final lineup = List<String?>.filled(size, null);
    for (final p in _candidates) {
      final pos = p.defaultPosition;
      final slot = pos == null ? null : CourtDiagram.slotForZone(size, pos);
      if (slot != null) lineup[slot - 1] = p.id;
    }
    return lineup;
  }

  void _setSettings(MatchSettings s) {
    setState(() {
      if (s.playersOnCourt != _settings.playersOnCourt) {
        _lineup = _defaultLineup(s.playersOnCourt);
        _firstServerPosition = 1;
      }
      _settings = s;
    });
  }

  @override
  void dispose() {
    _opponent.dispose();
    super.dispose();
  }

  void _start() {
    final team = _team;
    if (team == null) return;
    if (_lineup.contains(null)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.lineupIncomplete)));
      return;
    }
    final lineup = _lineup.whereType<String>().toList();
    final store = StoreScope.read(context);
    final m = widget.match;
    if (m == null) {
      final opponent = _opponent.text.trim();
      final match = store.startMatch(
        team: team,
        opponent: opponent.isEmpty ? S.opponentDefault : opponent,
        settings: _settings,
        lineup: lineup,
        firstServer: _firstServer,
        firstServerPosition: _firstServerPosition,
        isHome: _isHome,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LiveMatchScreen(matchId: match.id)),
      );
    } else {
      store.startNextSet(
        m,
        lineup: lineup,
        firstServer: _firstServer,
        firstServerPosition: _firstServerPosition,
      );
      Navigator.of(context).pop();
    }
  }

  Widget _rules(BuildContext context) {
    final s = _settings;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.matchRules, style: Theme.of(context).textTheme.titleSmall),
            _NumberStepper(
              label: S.setsToWin,
              value: s.setsToWin,
              min: 1,
              max: 3,
              display: (v) => '$v (${S.bestOf(v)})',
              onChanged: (v) => _setSettings(s.copyWith(setsToWin: v)),
            ),
            _NumberStepper(
              label: S.playersOnCourt,
              value: s.playersOnCourt,
              min: MatchSettings.minPlayers,
              max: MatchSettings.maxPlayers,
              onChanged: (v) => _setSettings(s.copyWith(playersOnCourt: v)),
            ),
            _NumberStepper(
              label: S.pointsPerSet,
              value: s.pointsPerSet,
              min: 5,
              max: 50,
              onChanged: (v) => _setSettings(s.copyWith(pointsPerSet: v)),
            ),
            if (s.setsToWin > 1)
              _NumberStepper(
                label: S.pointsLastSet,
                value: s.pointsLastSet,
                min: 5,
                max: 50,
                onChanged: (v) => _setSettings(s.copyWith(pointsLastSet: v)),
              ),
            _NumberStepper(
              label: S.maxSubs,
              value: s.maxSubsPerSet,
              min: 0,
              max: 20,
              display: (v) => v == 0 ? S.noLimit : '$v',
              onChanged: (v) => _setSettings(s.copyWith(maxSubsPerSet: v)),
            ),
            Text(S.winByTwo, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final club = store.club;
    final team = club.teamById(_teamId);
    final candidates = team == null
        ? const <Player>[]
        : store.candidatesFor(team);
    final text = Theme.of(context).textTheme;
    final m = widget.match;
    final setNumber = m == null ? 1 : m.sets.length + 1;
    final playerCount = candidates.length;
    final enoughPlayers =
        team != null && playerCount >= _settings.playersOnCourt;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          m == null
              ? S.newMatch
              : S.setSetupTitle(setNumber, m.pointsToWinForSet(setNumber)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (m == null) ...[
            if (club.teams.isEmpty)
              Text(
                S.needTeam,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _teamId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: S.team,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final t in club.teams)
                    DropdownMenuItem(
                      value: t.id,
                      child: Text(
                        [
                          t.name,
                          if (club.categoryById(t.categoryId) case final c?)
                            c.name,
                        ].join(' · '),
                      ),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _teamId = v;
                  _lineup = _defaultLineup(_settings.playersOnCourt);
                }),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _opponent,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: S.opponentName,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(S.home)),
                ButtonSegment(value: false, label: Text(S.away)),
              ],
              selected: {_isHome},
              onSelectionChanged: (v) => setState(() => _isHome = v.first),
            ),
            const SizedBox(height: 16),
            _rules(context),
          ] else
            Text(
              StoreScope.read(context).matchTitle(m),
              style: text.titleLarge,
            ),
          const SizedBox(height: 20),
          if (team == null)
            const SizedBox.shrink()
          else if (!enoughPlayers)
            Text(
              S.needPlayers(playerCount, _settings.playersOnCourt),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else ...[
            Text(S.startingRotation, style: text.titleSmall),
            const SizedBox(height: 8),
            LineupEditor(
              club: club,
              candidates: candidates,
              lineup: _lineup,
              onChanged: (l) => setState(() => _lineup = l),
            ),
          ],
          const SizedBox(height: 16),
          Text(S.firstServe, style: text.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<Side>(
            segments: [
              ButtonSegment(
                value: Side.us,
                label: Text(team?.name ?? S.defaultTeamName),
              ),
              ButtonSegment(
                value: Side.them,
                label: Text(
                  m?.opponent ??
                      (_opponent.text.trim().isEmpty
                          ? S.opponentDefault
                          : _opponent.text.trim()),
                ),
              ),
            ],
            selected: {_firstServer},
            onSelectionChanged: (v) => setState(() => _firstServer = v.first),
          ),
          if (_settings.playersOnCourt != 6) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: CourtDiagram.zonesFor(
                _settings.playersOnCourt,
              )[_firstServerPosition - 1],
              decoration: InputDecoration(
                labelText: S.firstServingPosition,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final position in CourtDiagram.zonesFor(
                  _settings.playersOnCourt,
                ))
                  DropdownMenuItem(
                    value: position,
                    child: Text(_servingPositionLabel(position, club)),
                  ),
              ],
              onChanged: (position) {
                if (position == null) return;
                setState(() {
                  _firstServerPosition =
                      CourtDiagram.zonesFor(_settings.playersOnCourt)
                          .indexOf(position) +
                      1;
                });
              },
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: enoughPlayers ? _start : null,
            child: Text(
              m == null ? S.startMatch : S.startSet,
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }

  String _servingPositionLabel(int position, Club club) {
    final slot = CourtDiagram.slotForZone(_settings.playersOnCourt, position)!;
    final id = _lineup[slot - 1];
    final player = id == null ? null : club.playerById(id);
    return player == null
        ? S.positionName(position)
        : '${S.positionName(position)} · ${player.name} (#${player.number})';
  }
}

class _NumberStepper extends StatelessWidget {
  const _NumberStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.display,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String Function(int)? display;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > min ? () => onChanged(value - 1) : null,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 40),
          child: Text(
            display?.call(value) ?? '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}
