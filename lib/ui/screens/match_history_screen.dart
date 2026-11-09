import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../models/enums.dart';
import '../store_scope.dart';
import '../theme.dart';
import 'live_match_screen.dart';
import 'match_summary_screen.dart';

class MatchHistoryScreen extends StatelessWidget {
  const MatchHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(S.navMatches)),
      body: store.matches.isEmpty
          ? Center(child: Text(S.noMatches))
          : ListView.separated(
              itemCount: store.matches.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final m = store.matches[i];
                final sets = setsWon(m);
                final displayedSets = store.scoreByVenue(m, sets.us, sets.them);
                final winner = matchWinner(m);
                final setScores = setResults(m).map((r) {
                  final score = store.scoreByVenue(m, r.score.us, r.score.them);
                  return '${score.home}–${score.away}';
                }).join(', ');
                final colors = StatColors.of(context);
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        m.isCompleted ? colors.side(winner) : colors.inProgress,
                    foregroundColor: m.isCompleted ? Colors.white : colors.onInProgress,
                    child: Text(!m.isCompleted
                        ? '…'
                        : switch (winner) {
                            Side.us => 'W',
                            Side.them => 'L',
                            null => '–',
                          }),
                  ),
                  title: Text(store.matchTitle(m)),
                  subtitle: Text(
                      '${fmtDate(m.createdAt)} · ${m.isCompleted ? setScores : S.inProgress}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${displayedSets.home}–${displayedSets.away}',
                          style: text.titleLarge),
                      PopupMenuButton<bool>(
                        tooltip: S.matchVenue,
                        onSelected: (isHome) =>
                            store.updateMatchVenue(m, isHome: isHome),
                        itemBuilder: (context) => [
                          CheckedPopupMenuItem(
                            value: true,
                            checked: m.isHome,
                            child: Text(S.home),
                          ),
                          CheckedPopupMenuItem(
                            value: false,
                            checked: !m.isHome,
                            child: Text(S.away),
                          ),
                        ],
                      ),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => m.isCompleted
                        ? MatchSummaryScreen(matchId: m.id)
                        : LiveMatchScreen(matchId: m.id),
                  )),
                );
              },
            ),
    );
  }
}
