import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../l10n/strings.dart';
import '../logic/match_engine.dart';
import '../models/enums.dart';
import '../models/match.dart';
import '../models/match_event.dart';
import '../models/team.dart';
import 'entitlements.dart';
import 'firestore_backend.dart';
import 'store_backend.dart';
import 'workspaces.dart';

final _random = Random();

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
    '${_random.nextInt(1 << 30).toRadixString(36)}';

/// Owns all app data and persists it after every change.
class AppStore extends ChangeNotifier {
  AppStore._(
    this._backend,
    this.club,
    this.matches, {
    this.accountEmail,
    this.workspaceId,
    this.workspaceRole,
    this.accountUid,
  });

  final StoreBackend _backend;
  Club club;

  /// Newest first.
  final List<VolleyMatch> matches;

  /// Google account the data is saved to; null when it only lives on this device.
  final String? accountEmail;
  final String? workspaceId;
  String? workspaceRole;
  final String? accountUid;
  bool get isWorkspaceOwner => workspaceRole == 'owner';
  bool get isClubWorkspace => workspaceId != null;
  bool get canManageCategories => workspaceId == null || isWorkspaceOwner;

  MatchSettings _settings = const MatchSettings();

  /// null = follow the device language.
  AppLanguage? _language;

  int? _categoriesYear;

  AppThemeKind _theme = AppThemeKind.light;

  AppThemeKind get theme => _theme;

  bool _onlineVoice = false;

  /// Lets voice commands use the phone's online recogniser when it has no offline one.
  bool get onlineVoice => _onlineVoice;

  Entitlements _entitlements = Entitlements.none();

  /// Bought or granted premium; users can't switch it on in the app.
  bool get premium => _entitlements.has(PaidFeature.premium);
  bool get clubPremium => _entitlements.clubPremium;

  bool get premiumPurchaseSupported => _entitlements.purchaseSupported;
  bool get canOfferPremiumPurchase => _entitlements.canOfferPurchase;
  bool get loadingPremiumProduct => _entitlements.loadingProduct;
  bool get premiumPurchasePending => _entitlements.purchasePending;
  bool get canBuyPremium => _entitlements.canBuyPremium;
  String? get premiumPrice => _entitlements.premiumPrice;
  PremiumPurchaseIssue? get premiumPurchaseIssue => _entitlements.purchaseIssue;
  Future<void> buyPremium() => _entitlements.buyPremium();
  Future<void> retryPremiumProductLookup() =>
      _entitlements.retryProductLookup();

  static const freeTeams = 2;
  static const freePlayersPerTeam = 14;

  /// The free version allows [freeTeams] teams; existing ones are kept either way.
  bool get canAddTeam => premium || club.teams.length < freeTeams;

  /// The free version allows [freePlayersPerTeam] players per team.
  bool canAddPlayerTo(Team t) =>
      premium || club.rosterOf(t).length < freePlayersPerTeam;

  bool _voiceEnabled = true;

  /// The user's on/off choice; it only counts with premium.
  bool get voiceEnabled => _voiceEnabled;

  /// Voice commands are part of premium and switched on.
  bool get voiceOn => premium && _voiceEnabled;

  /// Stops background work; called when another user's store replaces this one.
  bool _closed = false;

  void close() {
    _closed = true;
    _entitlements.close();
    if (_backend is FirestoreBackend) _backend.close();
  }

  /// Rules used to prefill new matches (last used).
  MatchSettings get defaultSettings => _settings;

  AppLanguage? get languageSetting => _language;
  AppLanguage get language => _language ?? deviceLanguage();

  /// Year used the last time categories were assigned to all players.
  int? get categoriesYear => _categoriesYear;

  /// Data kept on this device only.
  static Future<AppStore> load([StoreBackend? backend]) async {
    backend ??= await PrefsBackend.open();
    return _fromData(backend, await backend.load());
  }

  bool isPlayerDisqualified(VolleyMatch m, String playerId) => m.events.any(
    (e) =>
        e.kind == EventKind.card &&
        e.cardType == CardType.disqualification &&
        e.playerIds.contains(playerId),
  );

  bool isPlayerExcluded(VolleyMatch m, String playerId, {int? setNumber}) =>
      m.events.any(
        (e) =>
            e.kind == EventKind.card &&
            e.playerIds.contains(playerId) &&
            (e.cardType == CardType.disqualification ||
                e.cardType == CardType.expulsion &&
                    (setNumber ?? m.currentSet.number) == e.setNumber),
      );

  /// Records a card and, when needed, its mandatory free substitution as one undoable action.
  void recordCard(
    VolleyMatch m, {
    required CardType type,
    required Side side,
    bool playerTarget = false,
    String? playerId,
    String? replacementId,
  }) {
    if (!canRecord(m)) throw StateError('Set is closed');
    final excludesPlayer =
        type == CardType.expulsion || type == CardType.disqualification;
    if (excludesPlayer && side == Side.us && playerId == null) {
      throw ArgumentError('A player must be selected for this sanction');
    }
    if (side == Side.them && playerId != null) {
      throw ArgumentError('Opponent players are not tracked');
    }
    if (playerId != null) {
      final team = teamOf(m);
      if (team == null || !candidatesFor(team).any((p) => p.id == playerId)) {
        throw ArgumentError('Player is not eligible for this match');
      }
      if (isPlayerExcluded(m, playerId)) {
        throw StateError('Player is already excluded');
      }
    }

    final rotation = stateOf(m).rotation;
    final playerOnCourt = playerId != null && rotation.contains(playerId);
    if (excludesPlayer && playerOnCourt && replacementId == null) {
      throw ArgumentError('A replacement is required for a player on court');
    }
    if (replacementId != null) {
      if (!playerOnCourt || !benchFor(m).any((p) => p.id == replacementId)) {
        throw ArgumentError('Invalid disciplinary replacement');
      }
    }

    final card = _addEvent(
      m,
      kind: EventKind.card,
      pointWinnerOverride: type == CardType.red ? side.other : null,
      cardType: type,
      cardSide: side,
      cardIsPlayer: playerTarget,
      playerIds: playerId == null ? const [] : [playerId],
    );
    if (replacementId != null) {
      _addEvent(
        m,
        kind: EventKind.substitution,
        playerIds: [playerId!, replacementId],
        disciplinarySubstitution: true,
        disciplinaryCardEventId: card.id,
      );
    }
  }

  /// The signed-in user's data. Anything recorded on this phone before signing in
  /// is copied into the account the first time the server is reachable.
  static Future<AppStore> openCloud(
    String uid, {
    String? email,
    String? workspaceId,
    VoidCallback? onWorkspaceAccessRevoked,
  }) async {
    final workspaceRole = workspaceId == null
        ? null
        : await Workspaces(uid).role(workspaceId);
    final backend = FirestoreBackend(uid, workspaceId: workspaceId);
    final store = _fromData(
      backend,
      await backend.load(),
      accountEmail: email,
      workspaceId: workspaceId,
      workspaceRole: workspaceRole,
      uid: uid,
    );
    store._entitlements = Entitlements(
      uid,
      clubId: workspaceId,
      workspaceRole: workspaceRole,
    )..addListener(store.notifyListeners);
    unawaited(store._entitlements.start());
    if (workspaceId == null && backend.fromServer) {
      final local = await PrefsBackend.open();
      if (local.hasData) {
        try {
          final old = await load(local);
          store._importFrom(old, withSettings: backend.isNewAccount);
          final uploaded =
              await FirestoreBackend.flush() &&
              await backend.hasOnServer(
                players: old.club.players.map((p) => p.id),
                teams: old.club.teams.map((t) => t.id),
                matches: old.matches.map((m) => m.id),
                categories: old.club.categories.map((c) => c.id),
              );
          if (uploaded) await local.clear();
        } catch (e) {
          // Kept on the phone; the next start tries again.
          debugPrint('Could not copy this phone\'s data to the account: $e');
        }
      }
    }
    backend.watch(
      onData: store._applyRemoteData,
      onError: (error, stackTrace) =>
          debugPrint('Shared data update failed: $error\n$stackTrace'),
      onAccessRevoked: onWorkspaceAccessRevoked,
      onWorkspaceRoleChanged: (role) {
        if (store.workspaceRole != role) {
          store.workspaceRole = role;
          store._entitlements.updateWorkspaceRole(role);
          store.notifyListeners();
        }
      },
    );
    S.lang = store.language;
    return store;
  }

  void _applyRemoteData(StoreData data) {
    if (_closed) return;
    final incomingClub = data.club == null ? Club() : Club.fromJson(data.club!);
    _syncById<Player>(
      club.players,
      incomingClub.players,
      (item) => item.id,
      (current, incoming) => current
        ..name = incoming.name
        ..number = incoming.number
        ..defaultPosition = incoming.defaultPosition
        ..role = incoming.role
        ..archived = incoming.archived
        ..birthYear = incoming.birthYear
        ..categoryId = incoming.categoryId,
    );
    _syncById<Team>(club.teams, incomingClub.teams, (item) => item.id, (
      current,
      incoming,
    ) {
      current
        ..name = incoming.name
        ..categoryId = incoming.categoryId;
      current.playerIds
        ..clear()
        ..addAll(incoming.playerIds);
    });
    _syncById<AgeCategory>(
      club.categories,
      incomingClub.categories,
      (item) => item.id,
      (current, incoming) => current
        ..name = incoming.name
        ..minAge = incoming.minAge
        ..maxAge = incoming.maxAge,
    );

    final incomingMatches = <VolleyMatch>[];
    for (final json in data.matches) {
      try {
        incomingMatches.add(VolleyMatch.fromJson(json));
      } catch (e) {
        debugPrint('Could not update match ${json['id']}: $e');
      }
    }
    _syncById<VolleyMatch>(matches, incomingMatches, (item) => item.id, (
      current,
      incoming,
    ) {
      current
        ..teamId = incoming.teamId
        ..opponent = incoming.opponent
        ..isHome = incoming.isHome
        ..settings = incoming.settings
        ..status = incoming.status
        ..completedAt = incoming.completedAt;
      current.sets
        ..clear()
        ..addAll(incoming.sets);
      current.events
        ..clear()
        ..addAll(incoming.events);
    });
    matches.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final settings = data.settings;
    _language = AppLanguage.values
        .where((language) => language.name == settings[SettingKeys.language])
        .firstOrNull;
    _theme =
        AppThemeKind.values
            .where((theme) => theme.name == settings[SettingKeys.theme])
            .firstOrNull ??
        AppThemeKind.light;
    _onlineVoice = settings[SettingKeys.onlineVoice] as bool? ?? false;
    _voiceEnabled = settings[SettingKeys.voiceEnabled] as bool? ?? true;
    _categoriesYear = settings[SettingKeys.categoriesYear] as int?;
    if (settings[SettingKeys.matchDefaults]
        case final Map<String, dynamic> json) {
      _settings = MatchSettings.fromJson(json);
    }
    S.lang = language;
    notifyListeners();
  }

  static void _syncById<T>(
    List<T> current,
    List<T> incoming,
    String Function(T) id,
    void Function(T, T) update,
  ) {
    final byId = {for (final item in current) id(item): item};
    final merged = <T>[];
    for (final fresh in incoming) {
      final key = id(fresh);
      final existing = byId[key];
      if (existing == null) {
        merged.add(fresh);
      } else {
        update(existing, fresh);
        merged.add(existing);
      }
    }
    current
      ..clear()
      ..addAll(merged);
  }

  static AppStore _fromData(
    StoreBackend backend,
    StoreData data, {
    String? accountEmail,
    String? workspaceId,
    String? workspaceRole,
    String? uid,
  }) {
    final club = data.club != null
        ? Club.fromJson(data.club!)
        : data.legacyTeam != null
        ? Club.fromLegacyTeam(data.legacyTeam!)
        : Club();
    final matches = <VolleyMatch>[];
    for (final json in data.matches) {
      try {
        matches.add(VolleyMatch.fromJson(json));
      } catch (e) {
        debugPrint('Could not load match ${json['id']}: $e');
      }
    }
    matches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final s = data.settings;
    final store =
        AppStore._(
            backend,
            club,
            matches,
            accountEmail: accountEmail,
            workspaceId: workspaceId,
            workspaceRole: workspaceRole,
            accountUid: uid,
          )
          .._language = AppLanguage.values
              .where((l) => l.name == s[SettingKeys.language])
              .firstOrNull
          .._theme =
              AppThemeKind.values
                  .where((t) => t.name == s[SettingKeys.theme])
                  .firstOrNull ??
              AppThemeKind.light
          .._onlineVoice = s[SettingKeys.onlineVoice] as bool? ?? false
          .._voiceEnabled = s[SettingKeys.voiceEnabled] as bool? ?? true
          .._categoriesYear = s[SettingKeys.categoriesYear] as int?;
    if (s[SettingKeys.matchDefaults] case final Map<String, dynamic> json) {
      store._settings = MatchSettings.fromJson(json);
    }
    S.lang = store.language;
    store._migrate(
      migratedFromLegacy: data.club == null && data.legacyTeam != null,
    );
    return store;
  }

  /// Adds what [local] has and this store lacks. Ids are random, so nothing is overwritten.
  /// A new account also takes [local]'s settings and age categories.
  void _importFrom(AppStore local, {required bool withSettings}) {
    void addMissing<T>(List<T> mine, List<T> theirs, String Function(T) id) {
      final have = mine.map(id).toSet();
      mine.addAll(theirs.where((x) => !have.contains(id(x))));
    }

    if (withSettings) club.categories.clear();
    addMissing(club.categories, local.club.categories, (c) => c.id);
    addMissing(club.players, local.club.players, (p) => p.id);
    addMissing(club.teams, local.club.teams, (t) => t.id);
    final have = matches.map((m) => m.id).toSet();
    for (final m in local.matches.where((m) => !have.contains(m.id))) {
      matches.add(m);
      _saveMatch(m);
    }
    matches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _saveClub();
    if (!withSettings) return;
    setLanguage(local.languageSetting);
    setTheme(local.theme);
    setOnlineVoice(local.onlineVoice);
    setVoiceEnabled(local.voiceEnabled);
    _settings = local.defaultSettings;
    _backend.saveSetting(SettingKeys.matchDefaults, _settings.toJson());
    _categoriesYear = local.categoriesYear;
    _backend.saveSetting(SettingKeys.categoriesYear, _categoriesYear);
  }

  /// Moves the current personal dataset into a workspace and clears the source
  /// only after Firestore confirms all of its records were uploaded.
  Future<void> movePersonalDataTo(AppStore target) async {
    final sourceBackend = _backend;
    final targetBackend = target._backend;
    if (sourceBackend is! FirestoreBackend ||
        sourceBackend.workspaceId != null ||
        targetBackend is! FirestoreBackend ||
        targetBackend.workspaceId == null ||
        accountUid != target.accountUid) {
      throw StateError(
        'Data can only be moved between this account and its club.',
      );
    }

    target.club.categories
      ..clear()
      ..addAll(
        club.categories.map(
          (category) => AgeCategory.fromJson(category.toJson()),
        ),
      );
    target._importFrom(this, withSettings: false);
    if (!await FirestoreBackend.flush()) {
      throw StateError('The club data is still waiting to sync.');
    }
    final uploaded = await targetBackend.hasOnServer(
      players: club.players.map((p) => p.id),
      teams: club.teams.map((t) => t.id),
      matches: matches.map((m) => m.id),
      categories: club.categories.map((c) => c.id),
    );
    if (!uploaded) {
      throw StateError('The club data could not be verified on the server.');
    }
    await sourceBackend.clearClubData();
  }

  /// Links matches from the single-team version to the migrated team.
  void _migrate({required bool migratedFromLegacy}) {
    final fallback = club.teams.firstOrNull;
    if (fallback == null) return;
    for (final m in matches.where((m) => club.teamById(m.teamId) == null)) {
      m.teamId = fallback.id;
      _saveMatch(m);
    }
    if (migratedFromLegacy) _saveClub();
  }

  void _saveClub() {
    _backend.saveClub(club.toJson());
    notifyListeners();
  }

  void _saveMatch(VolleyMatch m) {
    _backend.saveMatch(m.id, m.toJson());
    notifyListeners();
  }

  // ---------------------------------------------------------------- Settings

  void setLanguage(AppLanguage? language) {
    _language = language;
    S.lang = this.language;
    _backend.saveSetting(SettingKeys.language, language?.name);
    notifyListeners();
  }

  void setTheme(AppThemeKind theme) {
    _theme = theme;
    _backend.saveSetting(SettingKeys.theme, theme.name);
    notifyListeners();
  }

  void setOnlineVoice(bool allowed) {
    _onlineVoice = allowed;
    _backend.saveSetting(SettingKeys.onlineVoice, allowed);
    notifyListeners();
  }

  void setVoiceEnabled(bool enabled) {
    _voiceEnabled = enabled;
    _backend.saveSetting(SettingKeys.voiceEnabled, enabled);
    notifyListeners();
  }

  AgeCategory addCategory({
    required String name,
    required int minAge,
    int? maxAge,
  }) {
    _requireCategoryManager();
    final c = AgeCategory(
      id: newId(),
      name: name,
      minAge: minAge,
      maxAge: maxAge,
    );
    club.categories.add(c);
    _saveClub();
    return c;
  }

  void updateCategory(
    AgeCategory c, {
    required String name,
    required int minAge,
    int? maxAge,
  }) {
    _requireCategoryManager();
    c
      ..name = name
      ..minAge = minAge
      ..maxAge = maxAge;
    _saveClub();
  }

  /// Players and teams in a deleted category become uncategorised.
  void deleteCategory(AgeCategory c) {
    _requireCategoryManager();
    club.categories.remove(c);
    for (final p in club.players.where((p) => p.categoryId == c.id)) {
      p.categoryId = null;
    }
    for (final t in club.teams.where((t) => t.categoryId == c.id)) {
      t.categoryId = null;
    }
    _saveClub();
  }

  String? _categoryFor(int? birthYear, int year) =>
      birthYear == null ? null : club.categoryForAge(year - birthYear)?.id;

  /// New season: recompute every player's category as [year] − birth year.
  /// Returns how many players changed category.
  int reassignCategories({int? year}) {
    _requireCategoryManager();
    final y = year ?? DateTime.now().year;
    var changed = 0;
    for (final p in club.players.where((p) => p.birthYear != null)) {
      final c = _categoryFor(p.birthYear, y);
      if (c != p.categoryId) {
        p.categoryId = c;
        changed++;
      }
    }
    _categoriesYear = y;
    _backend.saveSetting(SettingKeys.categoriesYear, y);
    _saveClub();
    return changed;
  }

  void _requireCategoryManager() {
    if (!canManageCategories) {
      throw StateError('Only the club owner can manage age categories.');
    }
  }

  // ---------------------------------------------------------------- Players

  void _claimPosition(Player owner, int? position) {
    if (position == null) return;
    for (final p in club.players) {
      if (p != owner && p.defaultPosition == position) p.defaultPosition = null;
    }
  }

  Player addPlayer({
    required String name,
    required int number,
    int? birthYear,
    int? defaultPosition,
    PlayerRole? role,
  }) {
    final p = Player(
      id: newId(),
      name: name,
      number: number,
      defaultPosition: defaultPosition,
      role: role,
      birthYear: birthYear,
      categoryId: _categoryFor(birthYear, DateTime.now().year),
    );
    _claimPosition(p, defaultPosition);
    club.players.add(p);
    _saveClub();
    return p;
  }

  void updatePlayer(
    Player p, {
    required String name,
    required int number,
    int? birthYear,
    int? defaultPosition,
    PlayerRole? role,
  }) {
    if (birthYear != p.birthYear) {
      p.categoryId = _categoryFor(
        birthYear,
        _categoriesYear ?? DateTime.now().year,
      );
    }
    p
      ..name = name
      ..number = number
      ..birthYear = birthYear
      ..defaultPosition = defaultPosition
      ..role = role;
    _claimPosition(p, defaultPosition);
    _saveClub();
  }

  /// Players referenced by matches are archived so history stays intact.
  void removePlayer(Player p) {
    final used = matches.any((m) => m.participantIds().contains(p.id));
    if (used) {
      p
        ..archived = true
        ..defaultPosition = null;
    } else {
      club.players.remove(p);
    }
    for (final t in club.teams) {
      t.playerIds.remove(p.id);
    }
    _saveClub();
  }

  // ---------------------------------------------------------------- Teams

  Team addTeam({required String name, String? categoryId}) {
    final t = Team(id: newId(), name: name, categoryId: categoryId);
    club.teams.add(t);
    _saveClub();
    return t;
  }

  void updateTeam(Team t, {required String name, String? categoryId}) {
    t
      ..name = name
      ..categoryId = categoryId;
    _saveClub();
  }

  bool teamHasMatches(Team t) => matches.any((m) => m.teamId == t.id);

  /// Teams with recorded matches cannot be deleted, so history keeps its team.
  bool deleteTeam(Team t) {
    if (teamHasMatches(t)) return false;
    club.teams.remove(t);
    _saveClub();
    return true;
  }

  void setTeamPlayer(Team t, Player p, {required bool member}) {
    if (member && !club.isEligible(p, t)) return;
    t.playerIds.remove(p.id);
    if (member) t.playerIds.add(p.id);
    _saveClub();
  }

  // ---------------------------------------------------------------- Matches

  List<VolleyMatch> get activeMatches =>
      matches.where((m) => !m.isCompleted).toList();

  VolleyMatch? matchById(String id) =>
      matches.where((m) => m.id == id).firstOrNull;

  Team? teamOf(VolleyMatch m) => club.teamById(m.teamId);

  String teamName(VolleyMatch m) => teamOf(m)?.name ?? S.defaultTeamName;

  String homeTeamName(VolleyMatch m) => m.isHome ? teamName(m) : m.opponent;

  String awayTeamName(VolleyMatch m) => m.isHome ? m.opponent : teamName(m);

  String matchTitle(VolleyMatch m) =>
      '${homeTeamName(m)} ${S.vs(awayTeamName(m))}';

  ({int home, int away}) scoreByVenue(VolleyMatch m, int us, int them) =>
      m.isHome ? (home: us, away: them) : (home: them, away: us);

  /// Players who may be picked for this match (eligible team roster).
  List<Player> candidatesFor(Team t) => club.eligibleRoster(t);

  SetState stateOf(VolleyMatch m) => computeSetState(m.currentSet, m.events);

  VolleyMatch startMatch({
    required Team team,
    required String opponent,
    required MatchSettings settings,
    required List<String> lineup,
    required Side firstServer,
    int firstServerPosition = 1,
    bool isHome = true,
  }) {
    _checkLineup(team, lineup, settings.playersOnCourt);
    if (firstServerPosition < 1 || firstServerPosition > lineup.length) {
      throw ArgumentError.value(firstServerPosition, 'firstServerPosition');
    }
    final m = VolleyMatch(
      id: newId(),
      teamId: team.id,
      opponent: opponent,
      settings: settings,
      createdAt: DateTime.now(),
      isHome: isHome,
    );
    m.sets.add(
      SetInfo(
        number: 1,
        startingLineup: List.unmodifiable(lineup),
        firstServer: firstServer,
        firstServerPosition: firstServerPosition,
        pointsToWin: m.pointsToWinForSet(1),
      ),
    );
    matches.insert(0, m);
    _settings = settings;
    _backend.saveSetting(SettingKeys.matchDefaults, settings.toJson());
    _saveMatch(m);
    return m;
  }

  void updateMatchVenue(VolleyMatch m, {required bool isHome}) {
    if (m.isHome == isHome) return;
    m.isHome = isHome;
    _saveMatch(m);
  }

  void _checkLineup(Team? team, List<String> lineup, int size) {
    final allowed = team == null
        ? club.activePlayers.map((p) => p.id).toSet()
        : candidatesFor(team).map((p) => p.id).toSet();
    if (lineup.length != size ||
        lineup.toSet().length != size ||
        !lineup.every(allowed.contains) ||
        lineup.any((id) => club.playerById(id)?.role == PlayerRole.libero)) {
      throw ArgumentError(
        'Lineup must contain $size different eligible non-libero players',
      );
    }
  }

  bool canRecord(VolleyMatch m) => !m.isCompleted && !m.currentSet.completed;

  /// Winner of the current set once its target score and two-point lead are reached.
  Side? currentSetWinner(VolleyMatch m) =>
      setWinner(stateOf(m).score, m.currentSet.pointsToWin);

  /// Rallies can only be recorded while the current set is still undecided.
  bool canRecordRally(VolleyMatch m) =>
      canRecord(m) &&
      currentSetWinner(m) == null &&
      !liberoMustLeaveFrontRow(m);

  bool liberoMustLeaveFrontRow(VolleyMatch m) {
    final state = stateOf(m);
    final liberoId = state.activeLiberoId;
    if (liberoId == null) return false;
    final position = state.rotation.indexOf(liberoId) + 1;
    return position >= 2 && position <= 4;
  }

  int timeoutsUsed(VolleyMatch m, Side side) => m.events
      .where(
        (e) =>
            e.setNumber == m.currentSet.number &&
            e.kind == EventKind.timeout &&
            e.timeoutSide == side,
      )
      .length;

  int timeoutsRemaining(VolleyMatch m, Side side) {
    final remaining = 2 - timeoutsUsed(m, side);
    return remaining < 0 ? 0 : remaining;
  }

  bool canRecordTimeout(VolleyMatch m, Side side) {
    if (!canRecord(m) || timeoutsUsed(m, side) >= 2) return false;
    final score = stateOf(m).score;
    return !m.events.any(
      (e) =>
          e.setNumber == m.currentSet.number &&
          e.kind == EventKind.timeout &&
          e.scoreAfter == score,
    );
  }

  bool canSubstitute(VolleyMatch m) {
    if (!canRecordRally(m)) return false;
    final st = stateOf(m);
    final max = m.settings.maxSubsPerSet;
    return !st.rallyInProgress && (max == 0 || st.substitutions < max);
  }

  bool canLiberoSubstitute(VolleyMatch m) =>
      liberoExchangeOptions(m).isNotEmpty;

  bool hasLiberoFor(VolleyMatch m) {
    final team = teamOf(m);
    final pool = team == null ? club.activePlayers : candidatesFor(team);
    return pool.any((player) => player.role == PlayerRole.libero);
  }

  /// Valid libero exchanges for the current rotation and set state.
  List<({String outId, String inId})> liberoExchangeOptions(VolleyMatch m) {
    final state = stateOf(m);
    if (!canRecord(m) ||
        currentSetWinner(m) != null ||
        state.rallyInProgress ||
        !state.liberoExchangeAvailable ||
        m.settings.playersOnCourt != 6) {
      return [];
    }
    final onCourt = state.rotation;
    final team = teamOf(m);
    final pool = team == null ? club.activePlayers : candidatesFor(team);
    if (state.activeLiberoId case final liberoId?) {
      final replacedId = state.liberoReplacedPlayerId;
      if (replacedId == null) return [];
      final replacedPlayer = club.playerById(replacedId);
      if (replacedPlayer == null ||
          !pool.any((player) => player.id == replacedId) ||
          isPlayerExcluded(m, replacedId)) {
        return [];
      }
      return [(outId: liberoId, inId: replacedId)];
    }
    final benchLiberos = pool.where(
      (player) =>
          player.role == PlayerRole.libero &&
          !onCourt.contains(player.id) &&
          !isPlayerExcluded(m, player.id),
    );
    if (benchLiberos.isEmpty) return [];
    return [
      for (var index = 0; index < onCourt.length; index++)
        if ((index == 0 || index == 4 || index == 5) &&
            club.playerById(onCourt[index])?.role != PlayerRole.libero &&
            !isPlayerExcluded(m, onCourt[index]))
          for (final libero in benchLiberos)
            (outId: onCourt[index], inId: libero.id),
    ];
  }

  /// Eligible team players not currently on court.
  List<Player> benchFor(VolleyMatch m) {
    final onCourt = stateOf(m).rotation.toSet();
    final team = teamOf(m);
    final pool = team == null ? club.activePlayers : candidatesFor(team);
    return pool
        .where(
          (p) =>
              p.role != PlayerRole.libero &&
              !onCourt.contains(p.id) &&
              !isPlayerExcluded(m, p.id),
        )
        .toList();
  }

  MatchEvent _addEvent(
    VolleyMatch m, {
    required EventKind kind,
    PointType? type,
    Side? timeoutSide,
    Side? pointWinnerOverride,
    CardType? cardType,
    Side? cardSide,
    bool cardIsPlayer = false,
    List<String> playerIds = const [],
    int? receptionRating,
    bool disciplinarySubstitution = false,
    String? disciplinaryCardEventId,
  }) {
    final before = stateOf(m);
    final winner = pointWinnerOverride ?? type?.winner;
    final after = winner == null ? before : before.applyPoint(winner);
    final event = MatchEvent(
      id: newId(),
      matchId: m.id,
      setNumber: m.currentSet.number,
      kind: kind,
      pointWinner: winner,
      pointType: type,
      timeoutSide: timeoutSide,
      cardType: cardType,
      cardSide: cardSide,
      cardIsPlayer: cardIsPlayer,
      disciplinarySubstitution: disciplinarySubstitution,
      disciplinaryCardEventId: disciplinaryCardEventId,
      playerIds: List.unmodifiable(playerIds),
      receptionRating: receptionRating,
      rotation: before.rotation,
      servingBefore: before.serving,
      serverPosition: before.serverPosition,
      scoreBefore: before.score,
      scoreAfter: after.score,
      timestamp: DateTime.now(),
    );
    m.events.add(event);
    _saveMatch(m);
    return event;
  }

  void recordPoint(
    VolleyMatch m,
    PointType type, {
    List<String> playerIds = const [],
  }) {
    if (!canRecordRally(m)) {
      throw StateError('Set is closed or already decided');
    }
    _addEvent(
      m,
      kind: EventKind.point,
      type: type,
      playerIds: playerIds,
      receptionRating: type == PointType.receptionError ? 0 : null,
    );
  }

  void recordTimeout(VolleyMatch m, Side side) {
    if (!canRecordTimeout(m, side)) {
      throw StateError('Timeout not possible now');
    }
    _addEvent(m, kind: EventKind.timeout, timeoutSide: side);
  }

  /// Rating 0 is an ace / unplayable reception and gives the opponent the point.
  void recordReception(VolleyMatch m, String playerId, int rating) {
    if (!canRecordRally(m) || !stateOf(m).canRecordReception) {
      throw StateError('Reception not possible now');
    }
    if (rating < 0 || rating > 3) throw ArgumentError.value(rating, 'rating');
    _addEvent(
      m,
      kind: EventKind.reception,
      type: rating == 0 ? PointType.receptionError : null,
      playerIds: [playerId],
      receptionRating: rating,
    );
  }

  /// An attack that kept the ball in play; can happen several times per rally.
  void recordAttackAttempt(VolleyMatch m, String playerId) {
    if (!canRecordRally(m)) {
      throw StateError('Set is closed or already decided');
    }
    _addEvent(m, kind: EventKind.attack, playerIds: [playerId]);
  }

  void substitute(
    VolleyMatch m, {
    required String outId,
    required String inId,
  }) {
    if (!canSubstitute(m)) throw StateError('Substitution not possible now');
    final onCourt = stateOf(m).rotation;
    final benchIds = benchFor(m).map((p) => p.id);
    if (!onCourt.contains(outId) || !benchIds.contains(inId)) {
      throw ArgumentError('Invalid substitution');
    }
    if (club.playerById(outId)?.role == PlayerRole.libero ||
        club.playerById(inId)?.role == PlayerRole.libero ||
        stateOf(m).liberoReplacedPlayerId == outId) {
      throw ArgumentError(
        'Libero exchanges must use the libero exchange action',
      );
    }
    _checkRegularSubstitutionPair(m, outId, inId);
    _addEvent(m, kind: EventKind.substitution, playerIds: [outId, inId]);
  }

  void _checkRegularSubstitutionPair(VolleyMatch m, String outId, String inId) {
    final starters = m.currentSet.startingLineup.toSet();
    final partnerByStarter = <String, String>{};
    final returnedStarters = <String>{};
    for (final event in m.eventsForSet(m.currentSet.number)) {
      if (event.kind != EventKind.substitution ||
          event.disciplinarySubstitution) {
        continue;
      }
      final previousOut = event.playerIds.first;
      final previousIn = event.playerIds.last;
      if (starters.contains(previousOut)) {
        partnerByStarter[previousOut] = previousIn;
      } else {
        final starter = partnerByStarter.entries
            .where((pair) => pair.value == previousOut)
            .map((pair) => pair.key)
            .firstOrNull;
        if (starter != null) returnedStarters.add(starter);
      }
    }

    if (starters.contains(outId)) {
      if (partnerByStarter.containsKey(outId) || starters.contains(inId)) {
        throw ArgumentError(
          'A starting player can be substituted only once per set',
        );
      }
      return;
    }
    final original = partnerByStarter.entries
        .where((pair) => pair.value == outId)
        .map((pair) => pair.key)
        .firstOrNull;
    if (original == null ||
        inId != original ||
        returnedStarters.contains(original)) {
      throw ArgumentError(
        'A substitute can only return for their original player',
      );
    }
  }

  void liberoSubstitute(
    VolleyMatch m, {
    required String outId,
    required String inId,
  }) {
    if (!canLiberoSubstitute(m)) {
      throw StateError('Libero exchange not possible now');
    }
    if (!liberoExchangeOptions(m)
        .any((exchange) => exchange.outId == outId && exchange.inId == inId)) {
      throw ArgumentError('Invalid libero exchange');
    }
    _addEvent(m, kind: EventKind.liberoSubstitution, playerIds: [outId, inId]);
  }

  /// Allowed any time the set is open, including mid-rally or once the set is decided.
  void swapPositions(VolleyMatch m, String a, String b) {
    if (!canRecord(m)) throw StateError('Set is closed');
    final onCourt = stateOf(m).rotation;
    if (a == b || !onCourt.contains(a) || !onCourt.contains(b)) {
      throw ArgumentError('Both players must be on court');
    }
    _addEvent(m, kind: EventKind.positionSwap, playerIds: [a, b]);
  }

  /// Undo removes the last event, or reopens a set that was just ended.
  bool canUndo(VolleyMatch m) {
    if (m.isCompleted) return false;
    if (m.currentSet.completed) return true;
    return m.events.isNotEmpty &&
        m.events.last.setNumber == m.currentSet.number;
  }

  /// Returns the removed event, or null if a set was reopened.
  MatchEvent? undo(VolleyMatch m) {
    if (!canUndo(m)) return null;
    if (m.currentSet.completed) {
      m.currentSet
        ..completed = false
        ..endedAt = null;
      _saveMatch(m);
      return null;
    }
    final e = m.events.removeLast();
    if (e.disciplinaryCardEventId != null &&
        m.events.lastOrNull?.id == e.disciplinaryCardEventId) {
      final card = m.events.removeLast();
      _saveMatch(m);
      return card;
    }
    _saveMatch(m);
    return e;
  }

  void endSet(VolleyMatch m) {
    if (!canRecord(m)) return;
    m.currentSet
      ..completed = true
      ..endedAt = DateTime.now();
    _saveMatch(m);
  }

  bool canStartNextSet(VolleyMatch m) =>
      !m.isCompleted &&
      m.currentSet.completed &&
      matchWinner(m) == null &&
      m.sets.length < m.maxSets;

  void startNextSet(
    VolleyMatch m, {
    required List<String> lineup,
    required Side firstServer,
    int firstServerPosition = 1,
  }) {
    if (!canStartNextSet(m)) return;
    _checkLineup(teamOf(m), lineup, m.settings.playersOnCourt);
    if (firstServerPosition < 1 || firstServerPosition > lineup.length) {
      throw ArgumentError.value(firstServerPosition, 'firstServerPosition');
    }
    if (lineup.any((id) => isPlayerDisqualified(m, id))) {
      throw ArgumentError('A disqualified player cannot play another set');
    }
    final n = m.sets.length + 1;
    m.sets.add(
      SetInfo(
        number: n,
        startingLineup: List.unmodifiable(lineup),
        firstServer: firstServer,
        firstServerPosition: firstServerPosition,
        pointsToWin: m.pointsToWinForSet(n),
      ),
    );
    _saveMatch(m);
  }

  void finishMatch(VolleyMatch m) {
    if (m.isCompleted) return;
    m
      ..status = MatchStatus.completed
      ..completedAt = DateTime.now();
    _saveMatch(m);
  }

  void deleteMatch(VolleyMatch m) {
    matches.remove(m);
    _backend.deleteMatch(m.id);
    notifyListeners();
  }
}
