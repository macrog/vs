import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_store.dart';
import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../models/enums.dart';
import '../../models/match.dart';
import '../../voice/voice_button.dart';
import '../../voice/voice_command.dart';
import '../../voice/voice_executor.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/court_diagram.dart';
import '../widgets/dialogs.dart';
import '../widgets/event_tile.dart';
import '../widgets/live_sheets.dart';
import '../widgets/scoreboard.dart';
import 'event_history_screen.dart';
import 'match_summary_screen.dart';
import 'setup_screen.dart';

/// Row order mirrors across the two columns; serve-related rows sit side by side.
const _ours = [
  PointType.attackKill,
  PointType.blockPoint,
  PointType.serviceAce,
  PointType.oppServiceError,
  PointType.oppAttackError,
  PointType.oppOtherError,
];

const _theirs = [
  PointType.oppAttackKill,
  PointType.oppBlockPoint,
  PointType.oppServiceAce,
  PointType.serviceError,
  PointType.blockOut,
  PointType.otherError,
];

enum _Menu { endSet, finish, history, summary, voice }

typedef _CardAction = ({CardType type, Side side, bool player});

class LiveMatchScreen extends StatefulWidget {
  const LiveMatchScreen({super.key, required this.matchId});

  final String matchId;

  @override
  State<LiveMatchScreen> createState() => _LiveMatchScreenState();
}

class _LiveMatchScreenState extends State<LiveMatchScreen> {
  AppStore get _store => StoreScope.read(context);
  VolleyMatch get _match => _store.matchById(widget.matchId)!;

  final _scroll = ScrollController();
  final _scoreboardKey = GlobalKey();
  bool _pinScore = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Pins the compact score once half of the full scoreboard has scrolled away.
  void _onScroll() {
    final height = _scoreboardKey.currentContext?.size?.height ?? 0;
    final pin = _scroll.hasClients && _scroll.offset > 12 + height / 2;
    if (pin != _pinScore) setState(() => _pinScore = pin);
  }

  /// True when the point was recorded.
  Future<bool> _recordType(PointType type) async {
    final m = _match;
    final st = _store.stateOf(m);
    var players = const <String>[];
    switch (type.pick) {
      case PlayerPick.none:
        break;
      case PlayerPick.server:
        players = [st.serverId];
      case PlayerPick.single:
      case PlayerPick.multi:
        final picked = await showPlayerPicker(
          context,
          club: _store.club,
          rotation: st.rotation,
          title: S.pointTypeLabel(type),
          multi: type.pick == PlayerPick.multi,
        );
        if (picked == null || !mounted) return false;
        players = picked;
    }
    if (!_store.canRecordRally(m)) return false;
    _store.recordPoint(m, type, playerIds: players);
    return true;
  }

  /// True when a reception was recorded.
  Future<bool> _reception([String? playerId]) async {
    final st = _store.stateOf(_match);
    final result = await showReceptionSheet(
      context,
      club: _store.club,
      rotation: st.rotation,
      initialPlayerId: playerId,
    );
    if (result == null || !mounted) return false;
    final m = _match;
    if (!_store.canRecordRally(m) || !_store.stateOf(m).canRecordReception) {
      return false;
    }
    _store.recordReception(m, result.playerId, result.rating);
    return true;
  }

  /// Tap on a court player: reception (when receiving), attack or block.
  Future<void> _playerAction(int position) async {
    final m = _match;
    final st = _store.stateOf(m);
    final playerId = st.rotation[position - 1];
    final action = await showPlayerActionSheet(
      context,
      player: _store.club.playerById(playerId),
      position: position,
      canReceive: st.canRecordReception,
    );
    if (action == null || !mounted || !_store.canRecordRally(m)) return;
    switch (action.type) {
      case PlayerActionType.reception:
        if (_store.stateOf(m).canRecordReception) {
          _store.recordReception(m, playerId, action.rating!);
        }
      case PlayerActionType.kill:
        _store.recordPoint(m, PointType.attackKill, playerIds: [playerId]);
      case PlayerActionType.attackAttempt:
        _store.recordAttackAttempt(m, playerId);
      case PlayerActionType.attackError:
        _store.recordPoint(m, PointType.attackError, playerIds: [playerId]);
      case PlayerActionType.block:
        _store.recordPoint(m, PointType.blockPoint, playerIds: [playerId]);
    }
  }

  /// Attack that stayed in play, attacker picked by tapping.
  Future<bool> _attackAttempt() async {
    final picked = await showPlayerPicker(
      context,
      club: _store.club,
      rotation: _store.stateOf(_match).rotation,
      title: S.attackAttemptEvent,
    );
    final m = _match;
    if (picked == null ||
        picked.isEmpty ||
        !mounted ||
        !_store.canRecordRally(m)) {
      return false;
    }
    _store.recordAttackAttempt(m, picked.first);
    return true;
  }

  /// Long-press on a court player: trade positions to fix a wrong lineup.
  Future<void> _swapFrom(int position) async {
    final m = _match;
    final playerId = _store.stateOf(m).rotation[position - 1];
    final otherId = await showSwapSheet(
      context,
      club: _store.club,
      rotation: _store.stateOf(m).rotation,
      playerId: playerId,
      position: position,
    );
    if (otherId == null || !mounted || !_store.canRecord(m)) return;
    _store.swapPositions(m, playerId, otherId);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(describeEvent(m.events.last, _store.club)),
          action: SnackBarAction(label: S.undo, onPressed: _undo),
        ),
      );
  }

  /// True when the substitution was made.
  Future<bool> _substitute() async {
    final m = _match;
    final result = await showSubstitutionSheet(
      context,
      club: _store.club,
      rotation: _store.stateOf(m).rotation,
      bench: _store.benchFor(m),
    );
    if (result == null || !mounted || !_store.canSubstitute(m)) return false;
    _store.substitute(m, outId: result.outId, inId: result.inId);
    return true;
  }

  Future<void> _liberoExchange() async {
    final m = _match;
    final result = await showLiberoExchangeSheet(
      context,
      club: _store.club,
      exchanges: _store.liberoExchangeOptions(m),
    );
    if (result == null || !mounted || !_store.canLiberoSubstitute(m)) return;
    _store.liberoSubstitute(m, outId: result.outId, inId: result.inId);
  }

  void _openStats(int? setNumber) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => MatchSummaryScreen(
        matchId: widget.matchId,
        openedFromLive: true,
        initialSet: setNumber,
      ),
    ),
  );

  void _recordTimeout(Side side) => _store.recordTimeout(_match, side);

  Widget _timeoutButton({
    required String name,
    required Side side,
    required Color color,
    required bool enabled,
  }) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: color,
      minimumSize: const Size.fromHeight(34),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Tooltip(
      message: S.recordTimeoutFor(name),
      child: OutlinedButton.icon(
        style: style,
        onPressed: enabled ? () => _recordTimeout(side) : null,
        icon: const Icon(Icons.access_time, size: 18),
        label: Text(
          S.timeoutWithRemaining(_store.timeoutsRemaining(_match, side)),
        ),
      ),
    );
  }

  Future<String?> _pickCardPlayer(VolleyMatch m) {
    final team = _store.teamOf(m);
    final players = team == null
        ? _store.club.activePlayers
        : _store.candidatesFor(team);
    final available =
        players.where((p) => !_store.isPlayerExcluded(m, p.id)).toList()
          ..sort((a, b) => a.number.compareTo(b.number));
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                S.selectPlayer,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            for (final p in available)
              ListTile(
                leading: CircleAvatar(child: Text('${p.number}')),
                title: Text(p.name),
                onTap: () => Navigator.pop(ctx, p.id),
              ),
          ],
        ),
      ),
    );
  }

  Future<String?> _pickDisciplinaryReplacement(VolleyMatch m) {
    final bench = _store.benchFor(m);
    if (bench.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.noBench)));
      return Future.value(null);
    }
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                S.chooseReplacement,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            for (final p in bench)
              ListTile(
                leading: CircleAvatar(child: Text('${p.number}')),
                title: Text(p.name),
                onTap: () => Navigator.pop(ctx, p.id),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCards(VolleyMatch m) async {
    final action = await showModalBottomSheet<_CardAction>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) =>
          _CardActionSheet(teamName: _store.teamName(m), opponent: m.opponent),
    );
    if (action == null || !mounted) return;

    String? playerId;
    if (action.player && action.side == Side.us) {
      playerId = await _pickCardPlayer(m);
      if (playerId == null || !mounted) return;
    }
    String? replacementId;
    if ((action.type == CardType.expulsion ||
            action.type == CardType.disqualification) &&
        playerId != null &&
        _store.stateOf(m).rotation.contains(playerId)) {
      replacementId = await _pickDisciplinaryReplacement(m);
      if (replacementId == null || !mounted) return;
    }
    _store.recordCard(
      m,
      type: action.type,
      side: action.side,
      playerTarget: action.player,
      playerId: playerId,
      replacementId: replacementId,
    );
    final card = m.events.lastWhere((e) => e.kind == EventKind.card);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            describeEvent(
              card,
              _store.club,
              teamName: _store.teamName(m),
              opponent: m.opponent,
            ),
          ),
          action: SnackBarAction(label: S.undo, onPressed: _undo),
        ),
      );
  }

  void _undo() {
    final m = _match;
    final reopening = m.currentSet.completed;
    final e = _store.undo(m);
    final message = reopening
        ? S.setReopened
        : e == null
        ? null
        : S.undone(
            describeEvent(
              e,
              _store.club,
              teamName: _store.teamName(m),
              opponent: m.opponent,
            ),
          );
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> _endSet() async {
    final m = _match;
    final score = _store.stateOf(m).score;
    final displayedScore = _store.scoreByVenue(m, score.us, score.them);
    final ok = await confirmAction(
      context,
      title: S.endSetQ(
        m.currentSet.number,
        displayedScore.home,
        displayedScore.away,
      ),
      body: setWinner(score, m.currentSet.pointsToWin) == null
          ? S.endSetNoWinner
          : null,
      action: S.endSet,
    );
    if (!ok || !mounted) return;
    _store.endSet(m);
    if (matchWinner(m) != null) {
      await _finish();
    } else if (_store.canStartNextSet(m)) {
      _openNextSet();
    }
  }

  void _openNextSet() =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => SetupScreen(match: _match)));

  Future<void> _finish() async {
    final m = _match;
    final winner = matchWinner(m);
    final ok = await confirmAction(
      context,
      title: S.finishMatchQ,
      body: [
        if (winner != null)
          S.matchWonBy(winner == Side.us ? _store.teamName(m) : m.opponent),
        S.finishMatchBody,
      ].join('\n\n'),
      action: S.finishMatch,
    );
    if (!ok || !mounted) return;
    _store.finishMatch(m);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => MatchSummaryScreen(matchId: m.id)),
    );
  }

  void _onMenu(_Menu item) {
    switch (item) {
      case _Menu.endSet:
        _endSet();
      case _Menu.finish:
        _finish();
      case _Menu.history:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EventHistoryScreen(matchId: widget.matchId),
          ),
        );
      case _Menu.summary:
        _openStats(_match.currentSet.number);
      case _Menu.voice:
        _voiceHelp();
    }
  }

  /// Runs every command heard in one press, then reports them all at once.
  /// A half-heard command opens the matching sheet so it can be finished by tapping.
  Future<void> _onVoice(List<String> guesses) async {
    final m = _match;
    final onCourt = {
      for (final id in _store.stateOf(m).rotation)
        ?_store.club.playerById(id)?.number,
    };
    final (:heard, :commands) = parseBestVoiceCommands(
      guesses,
      onCourt: onCourt,
    );
    final outcomes = <VoiceOutcome>[];
    for (final c in commands) {
      final o = runVoiceCommand(_store, m, c);
      final followUp = o.followUp;
      if (followUp == null || !mounted) {
        outcomes.add(o);
        continue;
      }
      unawaited(HapticFeedback.selectionClick());
      final done = await switch (followUp) {
        PickReception(:final playerId) => _reception(playerId),
        PickAttacker() => _attackAttempt(),
        PickPlayers(:final type) => _recordType(type),
        PickSubstitution() => _substitute(),
      };
      if (!mounted) return;
      outcomes.add(
        done
            ? VoiceOutcome.done(
                describeEvent(
                  _match.events.last,
                  _store.club,
                  teamName: _store.teamName(_match),
                  opponent: _match.opponent,
                ),
              )
            : VoiceOutcome.failed(o.message),
      );
    }
    if (outcomes.isEmpty) {
      outcomes.add(VoiceOutcome.failed(S.voiceNotUnderstood(heard)));
    }
    final allOk = outcomes.every((o) => o.ok);
    allOk ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    _showVoiceFeedback(outcomes, undo: outcomes.any((o) => o.ok));
  }

  void _voiceProblem(String message) {
    HapticFeedback.heavyImpact();
    _showVoiceFeedback([VoiceOutcome.failed(message)], undo: false);
  }

  void _voiceSetupNeeded(String message) {
    HapticFeedback.heavyImpact();
    _showVoiceFeedback(
      [VoiceOutcome.failed(message)],
      undo: false,
      setup: true,
    );
  }

  void _showVoiceFeedback(
    List<VoiceOutcome> outcomes, {
    required bool undo,
    bool setup = false,
  }) {
    final theme = Theme.of(context);
    final color =
        theme.snackBarTheme.contentTextStyle?.color ??
        theme.colorScheme.onInverseSurface;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: Duration(
            seconds: setup
                ? 10
                : outcomes.every((o) => o.ok)
                ? 3
                : 5,
          ),
          action: setup
              ? SnackBarAction(
                  label: S.voiceSetupAction,
                  onPressed: () => _voiceHelp(setup: true),
                )
              : undo
              ? SnackBarAction(label: S.undo, onPressed: _undo)
              : null,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final o in outcomes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        o.ok ? Icons.check : Icons.error_outline,
                        size: 18,
                        color: color,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(o.message)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
  }

  /// [setup] puts the offline-speech setup steps first.
  void _voiceHelp({bool setup = false}) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final text = Theme.of(ctx).textTheme;
      final setupSteps = [
        Text(
          S.voiceSetupTitle,
          style: setup ? text.titleLarge : text.titleMedium,
        ),
        const SizedBox(height: 4),
        ListenableBuilder(
          listenable: _store,
          builder: (_, _) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S.voiceAllowOnline),
            subtitle: Text(S.voiceAllowOnlineHint),
            value: _store.onlineVoice,
            onChanged: _store.setOnlineVoice,
          ),
        ),
        for (final (i, step) in S.voiceSetupSteps.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
            title: Text(step),
          ),
      ];
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            if (setup) ...[...setupSteps, const SizedBox(height: 16)],
            Text(
              S.voiceCommands,
              style: setup ? text.titleMedium : text.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(S.voiceHelpIntro),
            const SizedBox(height: 8),
            for (final (say, means) in S.voiceExamples)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '“$say”',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(means),
              ),
            if (!setup) ...[const SizedBox(height: 16), ...setupSteps],
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final m = store.matchById(widget.matchId);
    if (m == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(S.notFound)),
      );
    }
    if (m.isCompleted) return MatchSummaryScreen(matchId: m.id);

    final teamName = store.teamName(m);
    final set = m.currentSet;
    final st = store.stateOf(m);
    final sets = setsWon(m);
    final text = Theme.of(context).textTheme;

    Widget scoreboard({bool compact = false, Key? key}) {
      final board = Scoreboard(
        teamName: teamName,
        opponent: m.opponent,
        score: st.score,
        serving: st.serving,
        setNumber: set.number,
        setsUs: sets.us,
        setsThem: sets.them,
        teamIsHome: true,
        compact: compact,
      );
      return compact ? board : KeyedSubtree(key: key, child: board);
    }

    final court = CourtDiagram(
      lineup: st.rotation,
      club: store.club,
      serverMarker: st.serving == Side.us,
      serverPosition: st.serverPosition,
      onTapPosition: store.canRecordRally(m) ? _playerAction : null,
      onLongPressPosition: store.canRecord(m) ? _swapFrom : null,
    );

    final decided = store.currentSetWinner(m);
    final maxSubs = m.settings.maxSubsPerSet;
    final colors = StatColors.of(context);
    final voice = voiceSupported && store.voiceOn;
    final showVoice = voice && store.canRecord(m);
    Widget timeoutControls() => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Expanded(
            child: _timeoutButton(
              name: teamName,
              side: Side.us,
              color: colors.us,
              enabled: store.canRecordTimeout(m, Side.us),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _timeoutButton(
              name: m.opponent,
              side: Side.them,
              color: colors.them,
              enabled: store.canRecordTimeout(m, Side.them),
            ),
          ),
        ],
      ),
    );
    Widget timeoutAndCardControls() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        timeoutControls(),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: store.canRecord(m) ? () => _showCards(m) : null,
          icon: const Icon(Icons.style, size: 18),
          label: Text(S.cards),
        ),
      ],
    );

    final controls = <Widget>[
      if (set.completed)
        _setOverPanel(m, st)
      else if (decided != null) ...[
        _setDecidedPanel(m, st, decided),
        timeoutAndCardControls(),
      ] else ...[
        if (store.liberoMustLeaveFrontRow(m)) ...[
          Text(S.liberoMustLeaveFrontRow, style: text.bodySmall),
          const SizedBox(height: 8),
        ] else if (st.canRecordReception) ...[
          Text(S.receptionHint, style: text.bodySmall),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => _reception(),
            icon: const Icon(Icons.call_received),
            label: Text(S.recordReception),
          ),
          const SizedBox(height: 12),
        ] else ...[
          Text(S.tapPlayerHint, style: text.bodySmall),
          const SizedBox(height: 8),
        ],
        if (!store.liberoMustLeaveFrontRow(m)) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _outcomeColumn(S.ourPoint, _ours, colors.us, st)),
              const SizedBox(width: 12),
              Expanded(
                child: _outcomeColumn(S.theirPoint, _theirs, colors.them, st),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: store.canSubstitute(m) ? _substitute : null,
          icon: const Icon(Icons.swap_horiz),
          label: Text(
            '${S.substitution} (${S.subCount(st.substitutions, maxSubs)})',
          ),
        ),
        if (store.hasLiberoFor(m))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: store.canLiberoSubstitute(m) ? _liberoExchange : null,
              icon: const Icon(Icons.sync_alt),
              label: Text(S.liberoExchange),
            ),
          ),
        if (maxSubs != 0 && st.substitutions >= maxSubs)
          Text(S.subLimitReached, style: text.bodySmall)
        else if (st.rallyInProgress)
          Text(S.subDuringRally, style: text.bodySmall),
        timeoutAndCardControls(),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${S.setN(set.number)} · ${S.rotationN(st.rotationNumber)}',
        ),
        actions: [
          IconButton(
            tooltip: S.undo,
            icon: const Icon(Icons.undo),
            // Default disabled color is invisible on the navy app bar.
            disabledColor: Colors.white38,
            onPressed: store.canUndo(m) ? _undo : null,
          ),
          PopupMenuButton<_Menu>(
            onSelected: _onMenu,
            itemBuilder: (_) => [
              if (store.canRecord(m))
                PopupMenuItem(value: _Menu.endSet, child: Text(S.endSet)),
              PopupMenuItem(value: _Menu.finish, child: Text(S.finishMatch)),
              PopupMenuItem(value: _Menu.history, child: Text(S.eventHistory)),
              PopupMenuItem(value: _Menu.summary, child: Text(S.statistics)),
              if (voice)
                PopupMenuItem(value: _Menu.voice, child: Text(S.voiceCommands)),
            ],
          ),
        ],
      ),
      floatingActionButton: showVoice
          ? VoiceButton(
              languageCode: store.language.name,
              languageName: S.languageName(store.language),
              onHeard: _onVoice,
              onProblem: _voiceProblem,
              onSetupNeeded: _voiceSetupNeeded,
              allowOnline: store.onlineVoice,
            )
          : null,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            // Room below the last control so the mic button never covers it.
            final padding = EdgeInsets.fromLTRB(
              12,
              12,
              12,
              showVoice ? 88 : 12,
            );
            // Portrait tablets stack instead, so the court isn't squeezed into half the width.
            if (c.maxWidth >= 720 && c.maxWidth > c.maxHeight) {
              // Side by side, the scoreboard stays fixed above the court column.
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                          child: scoreboard(),
                        ),
                        Expanded(
                          child: ListView(padding: padding, children: [court]),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(padding: padding, children: controls),
                  ),
                ],
              );
            }
            final motion = MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180);
            return Stack(
              children: [
                ListView(
                  controller: _scroll,
                  padding: padding,
                  children: [
                    scoreboard(key: _scoreboardKey),
                    const SizedBox(height: 12),
                    court,
                    const SizedBox(height: 12),
                    ...controls,
                  ],
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    ignoring: !_pinScore,
                    child: AnimatedSlide(
                      offset: _pinScore ? Offset.zero : const Offset(0, -1),
                      duration: motion,
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        opacity: _pinScore ? 1 : 0,
                        duration: motion,
                        child: scoreboard(compact: true),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Every outcome keeps its slot; ones impossible right now are disabled, not hidden.
  Widget _outcomeColumn(
    String title,
    List<PointType> types,
    Color color,
    SetState st,
  ) {
    final theme = Theme.of(context);
    final disabled = theme.colorScheme.onSurface.withValues(alpha: 0.12);
    final width =
        theme.outlinedButtonTheme.style?.side?.resolve(const {})?.width ?? 1;
    final style =
        OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ).copyWith(
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(
              color: s.contains(WidgetState.disabled) ? disabled : color,
              width: width,
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        for (final (i, t) in types.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          OutlinedButton(
            style: style,
            onPressed:
                t.isAvailable(
                  serving: st.serving,
                  rallyInProgress: st.rallyInProgress,
                )
                ? () => _recordType(t)
                : null,
            child: Text(
              S.pointTypeShort(t),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }

  Widget _setOverPanel(VolleyMatch m, SetState st) {
    final canNext = _store.canStartNextSet(m);
    final displayedScore = _store.scoreByVenue(m, st.score.us, st.score.them);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              S.setOver(
                m.currentSet.number,
                displayedScore.home,
                displayedScore.away,
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(S.undoReopensSet),
            const SizedBox(height: 12),
            if (canNext)
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _openNextSet,
                child: Text(S.setUpNextSet(m.sets.length + 1)),
              ),
            const SizedBox(height: 8),
            if (canNext)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _finish,
                child: Text(S.finishMatch),
              )
            else
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _finish,
                child: Text(S.finishMatch),
              ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _openStats(m.currentSet.number),
              icon: const Icon(Icons.bar_chart),
              label: Text(S.viewSetStats(m.currentSet.number)),
            ),
          ],
        ),
      ),
    );
  }

  /// Shown once a team reaches the target with a two-point lead: scoring is locked.
  Widget _setDecidedPanel(VolleyMatch m, SetState st, Side winner) {
    final name = winner == Side.us ? _store.teamName(m) : m.opponent;
    final displayedScore = _store.scoreByVenue(m, st.score.us, st.score.them);
    return Card(
      color: StatColors.of(context).highlight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.emoji_events, color: sideColor(context, winner)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    S.setDecided(
                      name,
                      m.currentSet.number,
                      displayedScore.home,
                      displayedScore.away,
                    ),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(S.setDecidedHint),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _endSet,
              child: Text(S.endSet),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _undo,
              icon: const Icon(Icons.undo),
              label: Text(S.undo),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardActionSheet extends StatelessWidget {
  const _CardActionSheet({required this.teamName, required this.opponent});

  final String teamName;
  final String opponent;

  @override
  Widget build(BuildContext context) {
    String name(CardType type) => switch (type) {
      CardType.yellow => S.yellowCard,
      CardType.red => S.redCard,
      CardType.expulsion => S.expulsion,
      CardType.disqualification => S.disqualification,
    };

    String explanation(CardType type) => switch (type) {
      CardType.yellow => S.cardTeamWarning,
      CardType.red => S.cardPointPenalty,
      CardType.expulsion => '${S.expulsionCardDetail} · ${S.excludedRestOfSet}',
      CardType.disqualification =>
        '${S.disqualificationCardDetail} · ${S.excludedRestOfMatch}',
    };

    Color color(BuildContext context, CardType type) => switch (type) {
      CardType.yellow => Colors.amber.shade800,
      CardType.red => Colors.red,
      CardType.expulsion ||
      CardType.disqualification => Theme.of(context).colorScheme.primary,
    };

    Widget option(CardType type, Side side, {bool player = false}) {
      final target = player
          ? side == Side.us
                ? S.ourPlayer
                : S.opponentPlayer
          : side == Side.us
          ? teamName
          : opponent;
      return ListTile(
        leading: Icon(Icons.style, color: color(context, type)),
        title: Text(S.cardFor(name(type), target)),
        subtitle: Text(explanation(type)),
        onTap: () =>
            Navigator.pop(context, (type: type, side: side, player: player)),
      );
    }

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(S.cards, style: Theme.of(context).textTheme.titleLarge),
          ),
          option(CardType.yellow, Side.us),
          option(CardType.yellow, Side.them),
          option(CardType.yellow, Side.us, player: true),
          option(CardType.yellow, Side.them, player: true),
          option(CardType.red, Side.us),
          option(CardType.red, Side.them),
          option(CardType.red, Side.us, player: true),
          option(CardType.red, Side.them, player: true),
          option(CardType.expulsion, Side.us, player: true),
          option(CardType.expulsion, Side.them, player: true),
          option(CardType.disqualification, Side.us, player: true),
          option(CardType.disqualification, Side.them, player: true),
        ],
      ),
    );
  }
}
