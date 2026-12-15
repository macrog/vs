import 'enums.dart';
import 'match_event.dart';

enum MatchStatus { inProgress, completed }

class MatchSettings {
  const MatchSettings({
    this.setsToWin = 3,
    this.playersOnCourt = 6,
    this.pointsPerSet = 25,
    this.pointsLastSet = 15,
    this.maxSubsPerSet = 6,
  });

  static const minPlayers = 2;
  static const maxPlayers = 6;

  /// Sets needed to win the match (3 = best of 5).
  final int setsToWin;
  final int playersOnCourt;
  final int pointsPerSet;

  /// Target of the deciding set (only used when more than one set can be played).
  final int pointsLastSet;

  /// 0 = no limit.
  final int maxSubsPerSet;

  int get maxSets => setsToWin * 2 - 1;

  MatchSettings copyWith({
    int? setsToWin,
    int? playersOnCourt,
    int? pointsPerSet,
    int? pointsLastSet,
    int? maxSubsPerSet,
  }) => MatchSettings(
    setsToWin: setsToWin ?? this.setsToWin,
    playersOnCourt: playersOnCourt ?? this.playersOnCourt,
    pointsPerSet: pointsPerSet ?? this.pointsPerSet,
    pointsLastSet: pointsLastSet ?? this.pointsLastSet,
    maxSubsPerSet: maxSubsPerSet ?? this.maxSubsPerSet,
  );

  Map<String, dynamic> toJson() => {
    'setsToWin': setsToWin,
    'playersOnCourt': playersOnCourt,
    'pointsPerSet': pointsPerSet,
    'pointsLastSet': pointsLastSet,
    'maxSubsPerSet': maxSubsPerSet,
  };

  factory MatchSettings.fromJson(Map<String, dynamic> j) => MatchSettings(
    setsToWin: j['setsToWin'] as int? ?? 3,
    playersOnCourt: j['playersOnCourt'] as int? ?? 6,
    pointsPerSet: j['pointsPerSet'] as int? ?? 25,
    pointsLastSet: j['pointsLastSet'] as int? ?? 15,
    maxSubsPerSet: j['maxSubsPerSet'] as int? ?? 6,
  );
}

class SetInfo {
  SetInfo({
    required this.number,
    required this.startingLineup,
    required this.firstServer,
    required this.pointsToWin,
    this.firstServerPosition = 1,
    this.completed = false,
    this.endedAt,
  });

  final int number;

  /// Player IDs at positions 1..6 (index 0 = position 1).
  final List<String> startingLineup;
  final Side firstServer;

  /// 1-based lineup slot of the first server for our team.
  final int firstServerPosition;
  final int pointsToWin;
  bool completed;

  /// When End set was pressed; cleared if the set is reopened.
  DateTime? endedAt;

  Map<String, dynamic> toJson() => {
    'number': number,
    'startingLineup': startingLineup,
    'firstServer': firstServer.name,
    'firstServerPosition': firstServerPosition,
    'pointsToWin': pointsToWin,
    'completed': completed,
    'endedAt': endedAt?.toIso8601String(),
  };

  factory SetInfo.fromJson(Map<String, dynamic> j) => SetInfo(
    number: j['number'] as int,
    startingLineup: List<String>.unmodifiable(j['startingLineup'] as List),
    firstServer: Side.values.byName(j['firstServer'] as String),
    firstServerPosition: j['firstServerPosition'] as int? ?? 1,
    pointsToWin: j['pointsToWin'] as int,
    completed: j['completed'] as bool,
    endedAt: j['endedAt'] == null
        ? null
        : DateTime.parse(j['endedAt'] as String),
  );
}

class VolleyMatch {
  VolleyMatch({
    required this.id,
    required this.teamId,
    required this.opponent,
    required this.settings,
    required this.createdAt,
    this.isHome = true,
    this.status = MatchStatus.inProgress,
    this.completedAt,
    List<SetInfo>? sets,
    List<MatchEvent>? events,
  }) : sets = sets ?? [],
       events = events ?? [];

  final String id;

  /// Empty for matches saved before multiple teams existed; fixed on load.
  String teamId;
  String opponent;
  bool isHome;
  MatchSettings settings;
  MatchStatus status;
  final DateTime createdAt;
  DateTime? completedAt;
  final List<SetInfo> sets;
  final List<MatchEvent> events;

  int get setsToWin => settings.setsToWin;
  bool get isCompleted => status == MatchStatus.completed;
  SetInfo get currentSet => sets.last;
  int get maxSets => settings.maxSets;

  int pointsToWinForSet(int number) => maxSets > 1 && number == maxSets
      ? settings.pointsLastSet
      : settings.pointsPerSet;

  Iterable<MatchEvent> eventsForSet(int number) =>
      events.where((e) => e.setNumber == number);

  /// Everyone who was on court in the given set (or the whole match).
  Set<String> participantIds([int? setNumber]) => {
    for (final s in sets)
      if (setNumber == null || s.number == setNumber) ...s.startingLineup,
    for (final e in events)
      if (setNumber == null || e.setNumber == setNumber) ...[
        if (e.kind == EventKind.substitution) e.playerIds.last,
        if (e.kind == EventKind.liberoSubstitution) ...e.playerIds,
        if (e.kind == EventKind.card) ...e.playerIds,
      ],
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'teamId': teamId,
    'opponent': opponent,
    'isHome': isHome,
    'settings': settings.toJson(),
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'sets': sets.map((s) => s.toJson()).toList(),
    'events': events.map((e) => e.toJson()).toList(),
  };

  factory VolleyMatch.fromJson(Map<String, dynamic> j) => VolleyMatch(
    id: j['id'] as String,
    teamId: j['teamId'] as String? ?? '',
    opponent: j['opponent'] as String,
    isHome: j['isHome'] as bool? ?? true,
    // Matches saved before settings existed only stored setsToWin.
    settings: j['settings'] == null
        ? MatchSettings(setsToWin: j['setsToWin'] as int? ?? 3)
        : MatchSettings.fromJson(j['settings'] as Map<String, dynamic>),
    status: MatchStatus.values.byName(j['status'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
    completedAt: j['completedAt'] == null
        ? null
        : DateTime.parse(j['completedAt'] as String),
    sets: (j['sets'] as List)
        .map((s) => SetInfo.fromJson(s as Map<String, dynamic>))
        .toList(),
    events: (j['events'] as List)
        .map((e) => MatchEvent.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
