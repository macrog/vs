import '../models/enums.dart';
import '../models/match.dart';
import '../models/match_event.dart';

/// Clockwise rotation: 2→1, 3→2, … , 1→N.
List<String> rotateClockwise(List<String> lineup) =>
    List.unmodifiable([...lineup.skip(1), lineup.first]);

/// Live state of a set, derived by replaying its events.
class SetState {
  const SetState({
    required this.score,
    required this.serving,
    required this.rotation,
    this.serverPosition = 1,
    this.firstServePending = false,
    this.rotations = 0,
    this.substitutions = 0,
    this.rallyInProgress = false,
    this.liberoExchangeAvailable = true,
    this.activeLiberoId,
    this.liberoReplacedPlayerId,
  });

  factory SetState.initial(SetInfo set) => SetState(
    score: const Score(0, 0),
    serving: set.firstServer,
    rotation: List.unmodifiable(set.startingLineup),
    serverPosition: set.firstServerPosition,
    firstServePending:
        set.firstServer == Side.them && set.startingLineup.length != 6,
  );

  final Score score;
  final Side serving;

  /// Player IDs at positions 1..N (index 0 = position 1).
  final List<String> rotation;

  /// 1-based lineup slot serving for our team until the next side-out.
  final int serverPosition;
  final bool firstServePending;
  String get serverId => rotation[serverPosition - 1];

  /// Number of rotations since the start of the set.
  final int rotations;

  /// Substitutions made in this set.
  final int substitutions;

  /// A reception or attack was recorded and the rally has no outcome yet.
  final bool rallyInProgress;

  /// Libero exchanges are permitted after a completed rally.
  final bool liberoExchangeAvailable;
  final String? activeLiberoId;
  final String? liberoReplacedPlayerId;

  /// 1..N, the rotation relative to the set's starting lineup.
  int get rotationNumber => rotations % rotation.length + 1;

  bool get canRecordReception => serving == Side.them && !rallyInProgress;

  SetState _copy({
    Score? score,
    Side? serving,
    List<String>? rotation,
    int? serverPosition,
    bool? firstServePending,
    int? rotations,
    int? substitutions,
    bool rallyInProgress = false,
    bool? liberoExchangeAvailable,
    String? activeLiberoId,
    String? liberoReplacedPlayerId,
    bool clearLibero = false,
  }) => SetState(
    score: score ?? this.score,
    serving: serving ?? this.serving,
    rotation: rotation ?? this.rotation,
    serverPosition: serverPosition ?? this.serverPosition,
    firstServePending: firstServePending ?? this.firstServePending,
    rotations: rotations ?? this.rotations,
    substitutions: substitutions ?? this.substitutions,
    rallyInProgress: rallyInProgress,
    liberoExchangeAvailable:
        liberoExchangeAvailable ?? this.liberoExchangeAvailable,
    activeLiberoId: clearLibero ? null : activeLiberoId ?? this.activeLiberoId,
    liberoReplacedPlayerId: clearLibero
        ? null
        : liberoReplacedPlayerId ?? this.liberoReplacedPlayerId,
  );

  SetState applyPoint(Side winner) {
    final sideOut = winner == Side.us && serving == Side.them;
    return _copy(
      score: winner == Side.us
          ? Score(score.us + 1, score.them)
          : Score(score.us, score.them + 1),
      serving: winner,
      rotation: sideOut ? rotateClockwise(rotation) : rotation,
      serverPosition: sideOut
          ? firstServePending
                ? (serverPosition == 1 ? rotation.length : serverPosition - 1)
                : 1
          : serverPosition,
      firstServePending: sideOut ? false : firstServePending,
      rotations: sideOut ? rotations + 1 : rotations,
      liberoExchangeAvailable: true,
    );
  }

  /// The incoming player takes the outgoing player's court position.
  SetState applySubstitution(
    String outId,
    String inId, {
    bool countsTowardLimit = true,
  }) => _copy(
    rotation: List.unmodifiable([
      for (final id in rotation) id == outId ? inId : id,
    ]),
    substitutions: substitutions + (countsTowardLimit ? 1 : 0),
    rallyInProgress: rallyInProgress,
  );

  /// Not a substitution: no limit is used and the rally state is kept.
  SetState applySwap(String a, String b) => _copy(
    rotation: List.unmodifiable([
      for (final id in rotation) id == a ? b : (id == b ? a : id),
    ]),
    rallyInProgress: rallyInProgress,
  );

  SetState apply(MatchEvent e) {
    if (e.pointWinner case final winner?) return applyPoint(winner);
    return switch (e.kind) {
      EventKind.substitution => applySubstitution(
        e.playerIds.first,
        e.playerIds.last,
        countsTowardLimit: !e.disciplinarySubstitution,
      ),
      EventKind.liberoSubstitution => _applyLiberoSubstitution(
        e.playerIds.first,
        e.playerIds.last,
      ),
      EventKind.positionSwap => applySwap(e.playerIds.first, e.playerIds.last),
      EventKind.timeout => this,
      EventKind.card => this,
      _ => _copy(rallyInProgress: true),
    };
  }

  SetState _applyLiberoSubstitution(String outId, String inId) {
    final entering = activeLiberoId == null;
    return _copy(
      rotation: List.unmodifiable([
        for (final id in rotation) id == outId ? inId : id,
      ]),
      activeLiberoId: entering ? inId : null,
      liberoReplacedPlayerId: entering ? outId : null,
      clearLibero: !entering,
      liberoExchangeAvailable: false,
    );
  }
}

SetState computeSetState(SetInfo set, Iterable<MatchEvent> events) => events
    .where((e) => e.setNumber == set.number)
    .fold(SetState.initial(set), (s, e) => s.apply(e));

/// A set is won only at the target score with a two-point lead.
Side? setWinner(Score s, int pointsToWin) {
  if (s.us >= pointsToWin && s.us - s.them >= 2) return Side.us;
  if (s.them >= pointsToWin && s.them - s.us >= 2) return Side.them;
  return null;
}

class SetResult {
  const SetResult(this.set, this.score);

  final SetInfo set;
  final Score score;

  /// Winner of a completed set; a set ended manually goes to the higher score.
  Side? get winner {
    if (!set.completed || score.us == score.them) return null;
    return score.us > score.them ? Side.us : Side.them;
  }
}

List<SetResult> setResults(VolleyMatch m) => [
  for (final s in m.sets)
    SetResult(s, computeSetState(s, m.eventsForSet(s.number)).score),
];

/// From the set's first point until End set; null while the set is still open.
Duration? setDuration(VolleyMatch m, SetInfo set) {
  final events = m.eventsForSet(set.number);
  final start = events.where((e) => e.isRallyPoint).firstOrNull?.timestamp;
  // Sets ended before endedAt was stored fall back to their last event.
  final end =
      set.endedAt ?? (set.completed ? events.lastOrNull?.timestamp : null);
  if (start == null || end == null || end.isBefore(start)) return null;
  return end.difference(start);
}

/// One point of a set: who won it, the score after it, and our rotation while it
/// was played ([p1] is our player in position 1 at the time).
typedef SetPoint = ({Side winner, Score score, int rotation, String p1});

/// A timeout at the score when it was recorded.
typedef SetTimeout = ({Side side, Score score});

List<SetTimeout> timeoutHistory(VolleyMatch m, SetInfo set) => [
  for (final e in m.eventsForSet(set.number))
    if (e.kind == EventKind.timeout)
      if (e.timeoutSide case final side?) (side: side, score: e.scoreAfter),
];

typedef SetCard = ({CardType type, Side side, Score score});

List<SetCard> cardHistory(VolleyMatch m, SetInfo set) => [
  for (final e in m.eventsForSet(set.number))
    if (e.kind == EventKind.card)
      if (e.cardType case final type?)
        if (e.cardSide case final side?)
          (
            type: type,
            side: side,
            score: e.isPoint ? e.scoreAfter : e.scoreBefore,
          ),
];

typedef SetHistoryEntry = ({
  SetPoint? point,
  int? pointIndex,
  SetTimeout? timeout,
  SetCard? card,
});

List<SetHistoryEntry> setHistoryEntries(
  List<SetPoint> points,
  List<SetTimeout> timeouts,
  List<SetCard> cards,
) {
  final entries = <SetHistoryEntry>[];
  final remainingTimeouts = [...timeouts];
  final remainingCards = [...cards];

  void addMarkersAt(Score score) {
    for (final timeout
        in remainingTimeouts.where((event) => event.score == score).toList()) {
      entries.add((
        point: null,
        pointIndex: null,
        timeout: timeout,
        card: null,
      ));
      remainingTimeouts.remove(timeout);
    }
    for (final card
        in remainingCards.where((event) => event.score == score).toList()) {
      entries.add((point: null, pointIndex: null, timeout: null, card: card));
      remainingCards.remove(card);
    }
  }

  addMarkersAt(const Score(0, 0));
  for (final (index, point) in points.indexed) {
    entries.add((point: point, pointIndex: index, timeout: null, card: null));
    addMarkersAt(point.score);
  }
  for (final timeout in remainingTimeouts) {
    entries.add((point: null, pointIndex: null, timeout: timeout, card: null));
  }
  for (final card in remainingCards) {
    entries.add((point: null, pointIndex: null, timeout: null, card: card));
  }
  return entries;
}

List<SetPoint> pointHistory(VolleyMatch m, SetInfo set) {
  var st = SetState.initial(set);
  final points = <SetPoint>[];
  for (final e in m.eventsForSet(set.number)) {
    if (e.pointWinner case final w?) {
      points.add((
        winner: w,
        score: e.scoreAfter,
        rotation: st.rotationNumber,
        p1: st.rotation.first,
      ));
    }
    st = st.apply(e);
  }
  return points;
}

/// Points won and lost in each of our rotations, in rotation order.
typedef RotationRecord = ({int rotation, String p1, int won, int lost});

List<RotationRecord> rotationRecords(List<SetPoint> points) {
  final byRotation = <int, ({String p1, int won, int lost})>{};
  for (final p in points) {
    final r = byRotation[p.rotation] ?? (p1: p.p1, won: 0, lost: 0);
    byRotation[p.rotation] = p.winner == Side.us
        ? (p1: r.p1, won: r.won + 1, lost: r.lost)
        : (p1: r.p1, won: r.won, lost: r.lost + 1);
  }
  return [
    for (final n in byRotation.keys.toList()..sort())
      (
        rotation: n,
        p1: byRotation[n]!.p1,
        won: byRotation[n]!.won,
        lost: byRotation[n]!.lost,
      ),
  ];
}

/// Longest streak of consecutive points for each side.
({int us, int them}) longestRuns(List<SetPoint> points) {
  var us = 0, them = 0, run = 0;
  Side? last;
  for (final p in points) {
    run = p.winner == last ? run + 1 : 1;
    last = p.winner;
    if (p.winner == Side.us && run > us) us = run;
    if (p.winner == Side.them && run > them) them = run;
  }
  return (us: us, them: them);
}

({int us, int them}) setsWon(VolleyMatch m) {
  var us = 0, them = 0;
  for (final r in setResults(m)) {
    if (r.winner == Side.us) us++;
    if (r.winner == Side.them) them++;
  }
  return (us: us, them: them);
}

Side? matchWinner(VolleyMatch m) {
  final w = setsWon(m);
  if (w.us >= m.setsToWin) return Side.us;
  if (w.them >= m.setsToWin) return Side.them;
  if (m.isCompleted && w.us != w.them) {
    return w.us > w.them ? Side.us : Side.them;
  }
  return null;
}

/// For a reception without a point, the winner of the rally it belonged to.
Side? receptionOutcome(VolleyMatch m, MatchEvent reception) {
  if (reception.pointWinner != null) return reception.pointWinner;
  final i = m.events.indexOf(reception);
  for (final e in m.events.skip(i + 1)) {
    if (e.setNumber != reception.setNumber) return null;
    if (e.isPoint) return e.pointWinner;
  }
  return null;
}
