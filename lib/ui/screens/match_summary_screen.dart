import 'package:flutter/material.dart';

import '../../export/match_pdf.dart';
import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../logic/stats.dart';
import '../../models/enums.dart';
import '../../models/match.dart';
import '../store_scope.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/match_insights.dart';
import '../widgets/set_analysis.dart';
import '../widgets/stats_widgets.dart';
import 'event_history_screen.dart';
import 'live_match_screen.dart';
import 'player_stats_screen.dart';

/// Read-only review of a match and its statistics, for the whole match or one set.
class MatchSummaryScreen extends StatefulWidget {
  const MatchSummaryScreen({
    super.key,
    required this.matchId,
    this.openedFromLive = false,
    this.initialSet,
  });

  final String matchId;
  final bool openedFromLive;

  /// null = whole match.
  final int? initialSet;

  @override
  State<MatchSummaryScreen> createState() => _MatchSummaryScreenState();
}

class _MatchSummaryScreenState extends State<MatchSummaryScreen> {
  late int? _set = widget.initialSet;
  bool _exporting = false;

  /// [origin] anchors the share popover on tablets and iPad.
  Future<void> _sharePdf(VolleyMatch m, int? selectedSet, Rect? origin) async {
    final scope = await showModalBottomSheet<({int? set})>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => _ShareScopeSheet(match: m, selectedSet: selectedSet),
    );
    if (scope == null || !mounted) return;
    final store = StoreScope.read(context);
    setState(() => _exporting = true);
    try {
      await shareMatchPdf(store, m, setNumber: scope.set, origin: origin);
    } catch (e) {
      debugPrint('PDF export failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.sharePdfFailed)));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final openedFromLive = widget.openedFromLive;
    final store = StoreScope.of(context);
    final m = store.matchById(widget.matchId);
    if (m == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(S.notFound)),
      );
    }
    final selectedSet = m.sets.any((s) => s.number == _set) ? _set : null;
    final club = store.club;
    final teamName = store.teamName(m);
    final text = Theme.of(context).textTheme;
    final report = computeStats([m], setNumber: selectedSet);
    final sets = setsWon(m);
    final displayedSets = store.scoreByVenue(m, sets.us, sets.them);
    final winner = matchWinner(m);
    final participants = m.participantIds(selectedSet);
    final players = club.players.where((p) => participants.contains(p.id)).toList()
      ..sort((a, b) => a.number.compareTo(b.number));
    final s = m.settings;

    final status = !m.isCompleted
        ? S.inProgress
        : switch (winner) {
            Side.us => S.matchWon,
            Side.them => S.matchLost,
            null => S.matchCompleted,
          };

    Future<void> delete() async {
      final ok = await confirmAction(
        context,
        title: S.deleteMatchQ,
        body: S.deleteMatchBody,
        action: S.delete,
        destructive: true,
      );
      if (!ok || !context.mounted) return;
      Navigator.of(context).pop();
      store.deleteMatch(m);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(store.matchTitle(m)),
        actions: [
          Builder(
            builder: (buttonContext) => IconButton(
              tooltip: S.sharePdf,
              icon: _exporting
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(buttonContext).appBarTheme.foregroundColor,
                      ),
                    )
                  : const Icon(Icons.share),
              onPressed: _exporting
                  ? null
                  : () {
                      final box = buttonContext.findRenderObject() as RenderBox?;
                      _sharePdf(
                        m,
                        selectedSet,
                        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
                      );
                    },
            ),
          ),
          if (!openedFromLive)
            IconButton(
              tooltip: S.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$status · ${fmtDate(m.createdAt)}',
                    style: text.labelLarge?.copyWith(
                      color: m.isCompleted ? sideColor(context, winner) : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${store.homeTeamName(m)}  ${displayedSets.home} – '
                    '${displayedSets.away}  ${store.awayTeamName(m)}',
                    style: text.headlineSmall,
                  ),
                  Text(
                    S.rulesSummary(
                      s.setsToWin,
                      s.playersOnCourt,
                      s.pointsPerSet,
                      s.pointsLastSet,
                      s.maxSubsPerSet,
                    ),
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final r in setResults(m))
                        Chip(
                          side: BorderSide(color: sideColor(context, r.winner)),
                          label: Text(() {
                            final score = store.scoreByVenue(m, r.score.us, r.score.them);
                            return [
                              '${S.setN(r.set.number)}: ${score.home}–${score.away}',
                              if (setDuration(m, r.set) case final d?) '(${fmtMinutes(d)})',
                            ].join(' ');
                          }()),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (!m.isCompleted && !openedFromLive) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.of(
                context,
              ).pushReplacement(MaterialPageRoute(builder: (_) => LiveMatchScreen(matchId: m.id))),
              icon: const Icon(Icons.play_arrow),
              label: Text(S.resume),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: Text(S.wholeMatch),
                selected: selectedSet == null,
                onSelected: (_) => setState(() => _set = null),
              ),
              for (final set in m.sets)
                ChoiceChip(
                  label: Text(S.setN(set.number)),
                  selected: selectedSet == set.number,
                  onSelected: (_) => setState(() => _set = set.number),
                ),
            ],
          ),
          SectionTitle(S.teamStats),
          StatGrid([
            if (m.sets.where((s) => s.number == selectedSet).firstOrNull case final set?)
              (S.setDuration, fmtMinutes(setDuration(m, set))),
            ...teamStatItems(report.team, includeMatches: false),
            (S.substitutions, '${report.team.substitutions}'),
          ]),
          FreePointsSections(report.team),
          if (store.premium)
            MatchInsightsSection(
              insights: computeMatchInsights(m, setNumber: selectedSet),
              club: club,
              rotationCount: m.settings.playersOnCourt,
            ),
          if (selectedSet == null && m.sets.length > 1) ...[
            SectionTitle(S.bySet),
            _BySetTable(match: m, onTap: (n) => setState(() => _set = n)),
          ],
          SectionTitle(S.playerStats),
          PlayerStatsTable(
            players: players,
            report: report,
            onTap: (p) => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PlayerStatsScreen(
                  playerId: p.id,
                  playerIds: [for (final player in players) player.id],
                  statsMatchIds: [m.id],
                  comparisonMatchIds: [m.id],
                ),
              ),
            ),
          ),
          if (m.sets.where((s) => s.number == selectedSet).firstOrNull case final set?) ...[
            SectionTitle(S.pointHistory),
            PointHistory(
              points: pointHistory(m, set),
              timeouts: timeoutHistory(m, set),
              cards: cardHistory(m, set),
              teamName: teamName,
              opponent: m.opponent,
            ),
            SectionTitle(S.rotations),
            RotationSummary(points: pointHistory(m, set), club: club),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => EventHistoryScreen(matchId: m.id))),
            icon: const Icon(Icons.history),
            label: Text(S.eventHistory),
          ),
        ],
      ),
    );
  }
}

class _BySetTable extends StatelessWidget {
  const _BySetTable({required this.match, required this.onTap});

  final VolleyMatch match;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    DataColumn num(String label) => DataColumn(label: Text(label), numeric: true);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        columnSpacing: 16,
        headingRowHeight: 40,
        columns: [
          DataColumn(label: Text(S.colSet)),
          DataColumn(label: Text(S.colScore)),
          num(S.colTime),
          num(S.colK),
          num(S.colB),
          num(S.colA),
          num(S.colSE),
          num(S.colRE),
          num(S.colPos),
          num(S.colAvg),
          num(S.colOE),
        ],
        rows: [
          for (final r in setResults(match))
            () {
              final t = computeStats([match], setNumber: r.set.number).team;
              final score = (
                us: match.isHome ? r.score.us : r.score.them,
                them: match.isHome ? r.score.them : r.score.us,
              );
              return DataRow(
                onSelectChanged: (_) => onTap(r.set.number),
                cells: [
                  DataCell(Text('${r.set.number}')),
                  DataCell(
                    Text(
                      '${score.us}–${score.them}',
                      style: TextStyle(
                        color: sideColor(context, r.winner),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  DataCell(Text(fmtMinutes(setDuration(match, r.set)))),
                  DataCell(Text('${t.kills}')),
                  DataCell(Text('${t.blocks}')),
                  DataCell(Text('${t.aces}')),
                  DataCell(Text('${t.serviceErrors}')),
                  DataCell(Text('${t.receptionErrors}')),
                  DataCell(Text(fmtPct(t.reception.positivePct))),
                  DataCell(Text(fmtAvg(t.reception.average))),
                  DataCell(Text('${t.otherErrors}')),
                ],
              );
            }(),
        ],
      ),
    );
  }
}

/// Whole match or one set; the set being viewed is highlighted.
class _ShareScopeSheet extends StatelessWidget {
  const _ShareScopeSheet({required this.match, required this.selectedSet});

  final VolleyMatch match;
  final int? selectedSet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sets = setsWon(match);
    final displayedSets = StoreScope.read(context).scoreByVenue(match, sets.us, sets.them);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.sharePdfTitle, style: text.titleLarge),
            const SizedBox(height: 4),
            Text(S.sharePdfHint, style: text.bodyMedium),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(S.wholeMatch),
              subtitle: Text('${displayedSets.home}–${displayedSets.away}'),
              selected: selectedSet == null,
              onTap: () => Navigator.pop(context, (set: null)),
            ),
            for (final r in setResults(match))
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(S.setN(r.set.number)),
                subtitle: Text(() {
                  final score = StoreScope.read(context)
                      .scoreByVenue(match, r.score.us, r.score.them);
                  return [
                    '${score.home}–${score.away}',
                    if (setDuration(match, r.set) case final d?) fmtMinutes(d),
                  ].join(' · ');
                }()),
                selected: selectedSet == r.set.number,
                onTap: () => Navigator.pop(context, (set: r.set.number)),
              ),
          ],
        ),
      ),
    );
  }
}
