import 'enums.dart';

class Score {
  const Score(this.us, this.them);

  final int us;
  final int them;

  Map<String, dynamic> toJson() => {'us': us, 'them': them};

  factory Score.fromJson(Map<String, dynamic> j) =>
      Score(j['us'] as int, j['them'] as int);

  @override
  bool operator ==(Object other) =>
      other is Score && other.us == us && other.them == them;

  @override
  int get hashCode => Object.hash(us, them);

  @override
  String toString() => '$us–$them';
}

/// Source of truth for everything recorded during a match.
/// Scores, rotation and statistics are all derived by replaying events.
class MatchEvent {
  const MatchEvent({
    required this.id,
    required this.matchId,
    required this.setNumber,
    required this.kind,
    required this.rotation,
    required this.servingBefore,
    this.serverPosition = 1,
    required this.scoreBefore,
    required this.scoreAfter,
    required this.timestamp,
    this.pointWinner,
    this.pointType,
    this.timeoutSide,
    this.cardType,
    this.cardSide,
    this.cardIsPlayer = false,
    this.disciplinarySubstitution = false,
    this.disciplinaryCardEventId,
    this.playerIds = const [],
    this.receptionRating,
  });

  final String id;
  final String matchId;
  final int setNumber;
  final EventKind kind;
  final Side? pointWinner;
  final PointType? pointType;
  final Side? timeoutSide;
  final CardType? cardType;
  final Side? cardSide;
  final bool cardIsPlayer;
  final bool disciplinarySubstitution;
  final String? disciplinaryCardEventId;
  final List<String> playerIds;
  final int? receptionRating;

  /// Player IDs at positions 1..6 (index 0 = position 1) before the event.
  final List<String> rotation;
  final Side servingBefore;

  /// 1-based lineup slot of our server before this event.
  final int serverPosition;
  final Score scoreBefore;
  final Score scoreAfter;
  final DateTime timestamp;

  bool get isPoint => pointWinner != null;
  bool get isRallyPoint => isPoint && kind != EventKind.card;

  /// The player serving for my team when this event happened, if any.
  String? get serverId =>
      servingBefore == Side.us ? rotation[serverPosition - 1] : null;

  /// Named on the event, or the server of an unattributed ace / service error.
  bool involves(String playerId) =>
      playerIds.contains(playerId) ||
      (playerIds.isEmpty &&
          serverId == playerId &&
          (pointType == PointType.serviceAce ||
              pointType == PointType.serviceError));

  Map<String, dynamic> toJson() => {
    'id': id,
    'matchId': matchId,
    'setNumber': setNumber,
    'kind': kind.name,
    'pointWinner': pointWinner?.name,
    'pointType': pointType?.name,
    'timeoutSide': timeoutSide?.name,
    'cardType': cardType?.name,
    'cardSide': cardSide?.name,
    'cardIsPlayer': cardIsPlayer,
    'disciplinarySubstitution': disciplinarySubstitution,
    'disciplinaryCardEventId': disciplinaryCardEventId,
    'playerIds': playerIds,
    'receptionRating': receptionRating,
    'rotation': rotation,
    'servingBefore': servingBefore.name,
    'serverPosition': serverPosition,
    'scoreBefore': scoreBefore.toJson(),
    'scoreAfter': scoreAfter.toJson(),
    'timestamp': timestamp.toIso8601String(),
  };

  factory MatchEvent.fromJson(Map<String, dynamic> j) => MatchEvent(
    id: j['id'] as String,
    matchId: j['matchId'] as String,
    setNumber: j['setNumber'] as int,
    kind: EventKind.values.byName(j['kind'] as String),
    pointWinner: j['pointWinner'] == null
        ? null
        : Side.values.byName(j['pointWinner'] as String),
    pointType: j['pointType'] == null
        ? null
        : PointType.values.byName(j['pointType'] as String),
    timeoutSide: j['timeoutSide'] == null
        ? null
        : Side.values.byName(j['timeoutSide'] as String),
    cardType: j['cardType'] == null
        ? null
        : CardType.values.byName(j['cardType'] as String),
    cardSide: j['cardSide'] == null
        ? null
        : Side.values.byName(j['cardSide'] as String),
    cardIsPlayer: j['cardIsPlayer'] as bool? ?? false,
    disciplinarySubstitution: j['disciplinarySubstitution'] as bool? ?? false,
    disciplinaryCardEventId: j['disciplinaryCardEventId'] as String?,
    playerIds: List<String>.unmodifiable(j['playerIds'] as List),
    receptionRating: j['receptionRating'] as int?,
    rotation: List<String>.unmodifiable(j['rotation'] as List),
    servingBefore: Side.values.byName(j['servingBefore'] as String),
    serverPosition: j['serverPosition'] as int? ?? 1,
    scoreBefore: Score.fromJson(j['scoreBefore'] as Map<String, dynamic>),
    scoreAfter: Score.fromJson(j['scoreAfter'] as Map<String, dynamic>),
    timestamp: DateTime.parse(j['timestamp'] as String),
  );
}
