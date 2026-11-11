import 'enums.dart';

class Player {
  Player({
    required this.id,
    required this.name,
    required this.number,
    this.defaultPosition,
    this.role,
    this.archived = false,
    this.birthYear,
    this.categoryId,
  });

  final String id;
  String name;
  int number;

  /// Preferred starting position (1-6), used to prefill the lineup.
  int? defaultPosition;

  PlayerRole? role;

  /// Archived players are hidden from setup but kept for historical stats.
  bool archived;

  int? birthYear;

  /// Assigned when created and when categories are re-evaluated for a new season.
  String? categoryId;

  String get label => '#$number $name';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'number': number,
    'defaultPosition': defaultPosition,
    'role': role?.name,
    'archived': archived,
    'birthYear': birthYear,
    'categoryId': categoryId,
  };

  factory Player.fromJson(Map<String, dynamic> j) => Player(
    id: j['id'] as String,
    name: j['name'] as String,
    number: j['number'] as int,
    defaultPosition: j['defaultPosition'] as int?,
    role: PlayerRole.values.where((role) => role.name == j['role']).firstOrNull,
    archived: j['archived'] as bool? ?? false,
    birthYear: j['birthYear'] as int?,
    categoryId: j['categoryId'] as String?,
  );
}

/// Age category, e.g. Alevín 10–11. [maxAge] null means no upper limit.
class AgeCategory {
  AgeCategory({
    required this.id,
    required this.name,
    required this.minAge,
    this.maxAge,
  });

  final String id;
  String name;
  int minAge;
  int? maxAge;

  bool contains(int age) => age >= minAge && (maxAge == null || age <= maxAge!);

  String get ageLabel => maxAge == null ? '$minAge+' : '$minAge–$maxAge';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'minAge': minAge,
    'maxAge': maxAge,
  };

  factory AgeCategory.fromJson(Map<String, dynamic> j) => AgeCategory(
    id: j['id'] as String,
    name: j['name'] as String,
    minAge: j['minAge'] as int,
    maxAge: j['maxAge'] as int?,
  );

  static List<AgeCategory> defaults() => [
    AgeCategory(id: 'benjamin', name: 'Benjamín', minAge: 8, maxAge: 9),
    AgeCategory(id: 'alevin', name: 'Alevín', minAge: 10, maxAge: 11),
    AgeCategory(id: 'infantil', name: 'Infantil', minAge: 12, maxAge: 13),
    AgeCategory(id: 'cadete', name: 'Cadete', minAge: 14, maxAge: 15),
    AgeCategory(id: 'juvenil', name: 'Juvenil', minAge: 16, maxAge: 17),
    AgeCategory(id: 'senior', name: 'Júnior/Sénior', minAge: 18),
  ];
}

/// A squad picked from the club's players, playing in one category.
class Team {
  Team({
    required this.id,
    required this.name,
    this.categoryId,
    List<String>? playerIds,
  }) : playerIds = playerIds ?? [];

  final String id;
  String name;

  /// null = no category restriction.
  String? categoryId;
  final List<String> playerIds;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'categoryId': categoryId,
    'playerIds': playerIds,
  };

  factory Team.fromJson(Map<String, dynamic> j) => Team(
    id: j['id'] as String,
    name: j['name'] as String,
    categoryId: j['categoryId'] as String?,
    playerIds: [
      for (final id in j['playerIds'] as List? ?? const []) id as String,
    ],
  );
}

/// All players (the "bench"), the teams built from them and the age categories.
class Club {
  Club({
    List<Player>? players,
    List<Team>? teams,
    List<AgeCategory>? categories,
  }) : players = players ?? [],
       teams = teams ?? [],
       categories = categories ?? AgeCategory.defaults();

  final List<Player> players;
  final List<Team> teams;
  final List<AgeCategory> categories;

  List<Player> get activePlayers =>
      players.where((p) => !p.archived).toList()
        ..sort((a, b) => a.number.compareTo(b.number));

  Player? playerById(String id) => players.where((p) => p.id == id).firstOrNull;
  Team? teamById(String? id) => teams.where((t) => t.id == id).firstOrNull;
  AgeCategory? categoryById(String? id) =>
      categories.where((c) => c.id == id).firstOrNull;

  /// Youngest first.
  List<AgeCategory> get sortedCategories =>
      [...categories]..sort((a, b) => a.minAge.compareTo(b.minAge));

  int? _rank(String? categoryId) {
    final i = sortedCategories.indexWhere((c) => c.id == categoryId);
    return i < 0 ? null : i;
  }

  AgeCategory? categoryForAge(int age) =>
      sortedCategories.where((c) => c.contains(age)).firstOrNull;

  /// Players may play in their own category or an older one, never a younger one.
  bool isEligible(Player p, Team t) {
    final player = _rank(p.categoryId);
    final team = _rank(t.categoryId);
    return player == null || team == null || player <= team;
  }

  List<Player> rosterOf(Team t) => [
    for (final id in t.playerIds)
      if (playerById(id) case final p? when !p.archived) p,
  ]..sort((a, b) => a.number.compareTo(b.number));

  /// Roster members currently allowed to play for the team.
  List<Player> eligibleRoster(Team t) =>
      rosterOf(t).where((p) => isEligible(p, t)).toList();

  Map<String, dynamic> toJson() => {
    'players': players.map((p) => p.toJson()).toList(),
    'teams': teams.map((t) => t.toJson()).toList(),
    'categories': categories.map((c) => c.toJson()).toList(),
  };

  factory Club.fromJson(Map<String, dynamic> j) => Club(
    players: (j['players'] as List)
        .map((p) => Player.fromJson(p as Map<String, dynamic>))
        .toList(),
    teams: (j['teams'] as List)
        .map((t) => Team.fromJson(t as Map<String, dynamic>))
        .toList(),
    categories: (j['categories'] as List)
        .map((c) => AgeCategory.fromJson(c as Map<String, dynamic>))
        .toList(),
  );

  /// Converts the single-team format used by the first version.
  factory Club.fromLegacyTeam(Map<String, dynamic> j) {
    final players = (j['players'] as List)
        .map((p) => Player.fromJson(p as Map<String, dynamic>))
        .toList();
    return Club(
      players: players,
      teams: [
        Team(
          id: j['id'] as String,
          name: j['name'] as String,
          playerIds: [for (final p in players) p.id],
        ),
      ],
    );
  }
}
