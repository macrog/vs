import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../models/enums.dart';
import '../../models/match.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/tab_page_summary.dart';
import 'live_match_screen.dart';
import 'match_summary_screen.dart';
import 'setup_screen.dart';

enum _ResultFilter { all, wins, losses }

class MatchHistoryScreen extends StatefulWidget {
  const MatchHistoryScreen({super.key});

  @override
  State<MatchHistoryScreen> createState() => _MatchHistoryScreenState();
}

class _MatchHistoryScreenState extends State<MatchHistoryScreen> {
  final _searchController = TextEditingController();
  String? _teamId;
  String? _categoryId;
  int? _seasonStartYear;
  _ResultFilter _resultFilter = _ResultFilter.all;
  String _query = '';
  bool _searchOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static int _seasonYear(DateTime date) =>
      date.month >= 9 ? date.year : date.year - 1;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    final selectedTeam = store.club.teamById(_teamId);
    final selectedCategory = store.club.categoryById(selectedTeam?.categoryId);
    final seasonYears = <int>{
      _seasonYear(DateTime.now()),
      for (final match in store.matches) _seasonYear(match.createdAt),
    }.toList()..sort((a, b) => b.compareTo(a));
    final categories = store.club.sortedCategories
        .where(
          (category) =>
              store.club.teams.any((team) => team.categoryId == category.id),
        )
        .toList();
    final baseMatches = store.matches.where((match) {
      final team = store.club.teamById(match.teamId);
      return (_teamId == null || match.teamId == _teamId) &&
          (_categoryId == null || team?.categoryId == _categoryId) &&
          (_seasonStartYear == null ||
              _seasonYear(match.createdAt) == _seasonStartYear);
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final completedMatches = baseMatches.where((m) => m.isCompleted).toList();
    final wins = completedMatches
        .where((m) => matchWinner(m) == Side.us)
        .length;
    final losses = completedMatches
        .where((m) => matchWinner(m) == Side.them)
        .length;
    final recent = completedMatches
        .where((m) => matchWinner(m) != null)
        .take(3)
        .toList();
    var setsWonTotal = 0;
    var setsLostTotal = 0;
    for (final match in completedMatches) {
      final result = setsWon(match);
      setsWonTotal += result.us;
      setsLostTotal += result.them;
    }
    final query = _query.trim().toLowerCase();
    final visibleMatches = baseMatches.where((match) {
      final winner = matchWinner(match);
      if (_resultFilter == _ResultFilter.wins &&
          (!match.isCompleted || winner != Side.us)) {
        return false;
      }
      if (_resultFilter == _ResultFilter.losses &&
          (!match.isCompleted || winner != Side.them)) {
        return false;
      }
      if (query.isEmpty) return true;
      final searchable =
          '${store.matchTitle(match)} ${fmtDate(match.createdAt)}'
              .toLowerCase();
      return searchable.contains(query);
    }).toList();
    final countLabel = '${completedMatches.length} ${S.playedCount}';

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: PopupMenuButton<String?>(
                            initialValue: _teamId,
                            onSelected: (teamId) =>
                                setState(() => _teamId = teamId),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: null,
                                child: Text(S.allTeams),
                              ),
                              for (final team in store.club.teams)
                                PopupMenuItem(
                                  value: team.id,
                                  child: Text(team.name),
                                ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 9,
                                    color: StatColors.of(context).us,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      selectedTeam == null
                                          ? S.allTeams
                                          : '${selectedTeam.name}'
                                                '${selectedCategory == null ? '' : ' · ${selectedCategory.name}'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.labelLarge,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.expand_more, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Text(
                            _seasonStartYear == null
                                ? S.allSeasons
                                : S.seasonLabel(_seasonStartYear!),
                            style: text.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        PopupMenuButton<int?>(
                          tooltip: S.seasonFilter,
                          initialValue: _seasonStartYear,
                          onSelected: (year) =>
                              setState(() => _seasonStartYear = year),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: null,
                              child: Text(S.allSeasons),
                            ),
                            for (final year in seasonYears)
                              PopupMenuItem(
                                value: year,
                                child: Text(S.seasonLabel(year)),
                              ),
                          ],
                          icon: const Icon(Icons.calendar_month_outlined),
                        ),
                        IconButton(
                          tooltip: S.searchMatches,
                          onPressed: () => setState(() {
                            _searchOpen = !_searchOpen;
                            if (!_searchOpen) {
                              _searchController.clear();
                              _query = '';
                            }
                          }),
                          icon: Icon(_searchOpen ? Icons.close : Icons.search),
                        ),
                      ],
                    ),
                    if (_searchOpen) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        autofocus: true,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: S.searchMatchesHint,
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          filled: true,
                          fillColor: scheme.surfaceContainerLowest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: scheme.outlineVariant,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: scheme.outlineVariant,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: scheme.primary,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TabPageSummary(
                      subtitle:
                          selectedCategory?.name ?? S.matchHistorySubtitle,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: StatColors.of(context).usContainer,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            child: Text(
                              countLabel,
                              style: text.labelSmall?.copyWith(
                                color: StatColors.of(context).onUsContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: store.club.teams.isEmpty
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const SetupScreen(),
                                  ),
                                ),
                          icon: const Icon(Icons.add),
                          label: Text(S.newMatch),
                        ),
                      ],
                    ),
                    if (completedMatches.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _CurrentFormCard(
                        recent: recent,
                        wins: wins,
                        losses: losses,
                        setsWon: setsWonTotal,
                        setsLost: setsLostTotal,
                      ),
                    ],
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(S.allMatches),
                            selected: _resultFilter == _ResultFilter.all,
                            onSelected: (_) => setState(
                              () => _resultFilter = _ResultFilter.all,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(S.victoriesCount(wins)),
                            selected: _resultFilter == _ResultFilter.wins,
                            onSelected: (_) => setState(
                              () => _resultFilter = _ResultFilter.wins,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(S.defeatsCount(losses)),
                            selected: _resultFilter == _ResultFilter.losses,
                            onSelected: (_) => setState(
                              () => _resultFilter = _ResultFilter.losses,
                            ),
                          ),
                          for (final category in categories) ...[
                            const SizedBox(width: 8),
                            FilterChip(
                              label: Text(category.name),
                              selected: _categoryId == category.id,
                              onSelected: (selected) => setState(
                                () =>
                                    _categoryId = selected ? category.id : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (visibleMatches.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyMatchHistory(
                  message: store.matches.isEmpty
                      ? S.noMatches
                      : S.noMatchesForFilter,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final match = visibleMatches[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _MatchCard(
                        key: ValueKey('match-card-${match.id}'),
                        match: match,
                        store: store,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => match.isCompleted
                                ? MatchSummaryScreen(matchId: match.id)
                                : LiveMatchScreen(matchId: match.id),
                          ),
                        ),
                      ),
                    );
                  }, childCount: visibleMatches.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CurrentFormCard extends StatelessWidget {
  const _CurrentFormCard({
    required this.recent,
    required this.wins,
    required this.losses,
    required this.setsWon,
    required this.setsLost,
  });

  final List<VolleyMatch> recent;
  final int wins;
  final int losses;
  final int setsWon;
  final int setsLost;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatColors.of(context);
    final text = theme.textTheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.usContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.sports_volleyball,
                color: colors.onUsContainer,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    S.currentForm.toUpperCase(),
                    style: text.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      for (final match in recent) ...[
                        _FormResultBadge(winner: matchWinner(match)),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        S.matchRecord(wins, losses),
                        style: text.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  S.setsWL,
                  style: text.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$setsWon',
                        style: TextStyle(
                          color: colors.us,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const TextSpan(text: ' – '),
                      TextSpan(
                        text: '$setsLost',
                        style: TextStyle(
                          color: colors.them,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  style: text.labelLarge,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FormResultBadge extends StatelessWidget {
  const _FormResultBadge({required this.winner});

  final Side? winner;

  @override
  Widget build(BuildContext context) {
    final colors = StatColors.of(context);
    final theme = Theme.of(context);
    final label = switch (winner) {
      Side.us => 'W',
      Side.them => 'L',
      null => '–',
    };
    final background = switch (winner) {
      Side.us => colors.usContainer,
      Side.them => colors.themContainer,
      null => theme.colorScheme.surfaceContainerLow,
    };
    final foreground = switch (winner) {
      Side.us => colors.onUsContainer,
      Side.them => colors.onThemContainer,
      null => theme.colorScheme.onSurfaceVariant,
    };
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    super.key,
    required this.match,
    required this.store,
    required this.onTap,
  });

  final VolleyMatch match;
  final AppStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final winner = matchWinner(match);
    final homeSide = match.isHome ? Side.us : Side.them;
    final awaySide = homeSide.other;
    final homeSets = store.scoreByVenue(
      match,
      setsWon(match).us,
      setsWon(match).them,
    );
    final results = setResults(match);
    final ownTeam = store.club.teamById(match.teamId);
    final ownCategory = store.club.categoryById(ownTeam?.categoryId)?.name;
    final homeName = store.homeTeamName(match);
    final awayName = store.awayTeamName(match);
    final homeTeam = match.isHome ? ownTeam : null;
    final awayTeam = match.isHome ? null : ownTeam;
    final homeSecondary = [
      if (homeTeam != null && ownCategory != null) ownCategory,
      match.isHome ? S.home : S.away,
    ].join(' · ');
    final awaySecondary = [
      if (awayTeam != null && ownCategory != null) ownCategory,
      match.isHome ? S.away : S.home,
    ].join(' · ');
    final homeWon = winner == homeSide;
    final awayWon = winner == awaySide;
    final statusLabel = !match.isCompleted
        ? S.inProgress
        : winner == Side.us
        ? 'W'
        : winner == Side.them
        ? 'L'
        : S.matchCompleted;
    final playedSets = homeSets.home + homeSets.away;
    final statusNote = !match.isCompleted
        ? S.inProgress
        : match.maxSets > 1 &&
              results.any((result) => result.set.number == match.maxSets)
        ? S.tieBreak
        : match.setsToWin > 1 &&
              ((setsWon(match).us == match.setsToWin &&
                      setsWon(match).them == 0) ||
                  (setsWon(match).them == match.setsToWin &&
                      setsWon(match).us == 0))
        ? S.cleanSweep
        : S.setCount(playedSets);
    var pointsHome = 0;
    var pointsAway = 0;
    for (final result in results) {
      final score = store.scoreByVenue(
        match,
        result.score.us,
        result.score.them,
      );
      pointsHome += score.home;
      pointsAway += score.away;
    }

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  _StatusBadge(label: statusLabel),
                  const SizedBox(width: 8),
                  Text(
                    match.isHome ? S.home : S.away,
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    fmtDate(match.createdAt),
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  PopupMenuButton<bool>(
                    tooltip: S.matchActions,
                    onSelected: (isHome) =>
                        store.updateMatchVenue(match, isHome: isHome),
                    itemBuilder: (context) => [
                      CheckedPopupMenuItem(
                        value: true,
                        checked: match.isHome,
                        child: Text(S.home),
                      ),
                      CheckedPopupMenuItem(
                        value: false,
                        checked: !match.isHome,
                        child: Text(S.away),
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: _MatchTeam(
                        name: homeName,
                        secondary: homeSecondary,
                        isWinner: homeWon,
                        isOwnTeam: match.isHome,
                      ),
                    ),
                    _MatchScore(
                      homeSets: homeSets.home,
                      awaySets: homeSets.away,
                      winner: winner,
                      note: statusNote,
                      inProgress: !match.isCompleted,
                    ),
                    Expanded(
                      flex: 4,
                      child: _MatchTeam(
                        name: awayName,
                        secondary: awaySecondary,
                        isWinner: awayWon,
                        isOwnTeam: !match.isHome,
                        trailing: true,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      S.setBreakdown.toUpperCase(),
                      style: text.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Text(
                    '${S.totalPoints}: $pointsHome–$pointsAway',
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var index = 0; index < results.length; index++) ...[
                    if (index > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _SetScoreCard(
                        result: results[index],
                        homeScore: store
                            .scoreByVenue(
                              match,
                              results[index].score.us,
                              results[index].score.them,
                            )
                            .home,
                        awayScore: store
                            .scoreByVenue(
                              match,
                              results[index].score.us,
                              results[index].score.them,
                            )
                            .away,
                        isTieBreak:
                            match.maxSets > 1 &&
                            results[index].set.number == match.maxSets,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = StatColors.of(context);
    final (background, foreground) = switch (label) {
      'W' => (colors.usContainer, colors.onUsContainer),
      'L' => (colors.themContainer, colors.onThemContainer),
      _ when label == S.inProgress => (colors.inProgress, colors.onInProgress),
      _ => (scheme.surfaceContainerLow, scheme.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label == 'W' || label == 'L' ? label : label.toUpperCase(),
        style: TextStyle(
          color: foreground,
          fontSize: 9,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MatchTeam extends StatelessWidget {
  const _MatchTeam({
    required this.name,
    required this.secondary,
    required this.isWinner,
    required this.isOwnTeam,
    this.trailing = false,
  });

  final String name;
  final String secondary;
  final bool isWinner;
  final bool isOwnTeam;
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = StatColors.of(context);
    final outcomeColor = isOwnTeam ? colors.us : colors.them;
    final outcomeContainer = isOwnTeam
        ? colors.usContainer
        : colors.themContainer;
    final onOutcomeContainer = isOwnTeam
        ? colors.onUsContainer
        : colors.onThemContainer;
    final accent = isWinner ? outcomeColor : scheme.onSurfaceVariant;
    final badge = Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isWinner ? outcomeContainer : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        _abbreviation(name),
        style: TextStyle(
          color: isWinner ? onOutcomeContainer : scheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
    );
    final labels = Column(
      crossAxisAlignment: trailing
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: trailing ? TextAlign.right : TextAlign.left,
          style: theme.textTheme.titleSmall?.copyWith(
            color: scheme.onSurface,
            fontWeight: isWinner ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          secondary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: trailing ? TextAlign.right : TextAlign.left,
          style: theme.textTheme.labelSmall?.copyWith(
            color: isWinner ? accent : scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Row(
      children: trailing
          ? [Expanded(child: labels), const SizedBox(width: 7), badge]
          : [badge, const SizedBox(width: 7), Expanded(child: labels)],
    );
  }

  String _abbreviation(String name) {
    final word = name.trim().split(RegExp(r'\s+')).firstOrNull ?? '';
    return word.substring(0, word.length < 3 ? word.length : 3).toUpperCase();
  }
}

class _MatchScore extends StatelessWidget {
  const _MatchScore({
    required this.homeSets,
    required this.awaySets,
    required this.winner,
    required this.note,
    required this.inProgress,
  });

  final int homeSets;
  final int awaySets;
  final Side? winner;
  final String note;
  final bool inProgress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatColors.of(context);
    final scheme = theme.colorScheme;
    final scoreColor = winner == Side.us
        ? colors.us
        : winner == Side.them
        ? colors.them
        : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$homeSets',
                  style: TextStyle(
                    color: scoreColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const TextSpan(text: ' – '),
                TextSpan(
                  text: '$awaySets',
                  style: TextStyle(
                    color: scoreColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
            maxLines: 1,
          ),
          const SizedBox(height: 3),
          Container(
            constraints: const BoxConstraints(maxWidth: 105),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: inProgress
                  ? colors.inProgress
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              note.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: inProgress
                    ? colors.onInProgress
                    : scheme.onSurfaceVariant,
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetScoreCard extends StatelessWidget {
  const _SetScoreCard({
    required this.result,
    required this.homeScore,
    required this.awayScore,
    required this.isTieBreak,
  });

  final SetResult result;
  final int homeScore;
  final int awayScore;
  final bool isTieBreak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatColors.of(context);
    final scheme = theme.colorScheme;
    final outcomeColor = result.winner == Side.us
        ? colors.us
        : result.winner == Side.them
        ? colors.them
        : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            isTieBreak ? 'TB' : S.setN(result.set.number),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontSize: 8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$homeScore–$awayScore',
              style: theme.textTheme.labelMedium?.copyWith(
                color: outcomeColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMatchHistory extends StatelessWidget {
  const _EmptyMatchHistory({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.flag_outlined,
              size: 36,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
