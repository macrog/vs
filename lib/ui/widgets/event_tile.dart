import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/match_engine.dart';
import '../../models/enums.dart';
import '../../models/match.dart';
import '../../models/match_event.dart';
import '../../models/team.dart';
import '../theme.dart';

String playerNames(List<String> ids, Club club) =>
    ids.map((id) => club.playerById(id)?.label ?? S.unknownPlayer).join(', ');

String describeEvent(
  MatchEvent e,
  Club club, {
  String? teamName,
  String? opponent,
}) {
  if (e.kind == EventKind.substitution) {
    return S.substitutionEvent(
      playerNames([e.playerIds.last], club),
      playerNames([e.playerIds.first], club),
    );
  }
  if (e.kind == EventKind.liberoSubstitution) {
    return S.liberoExchangeEvent(
      playerNames([e.playerIds.last], club),
      playerNames([e.playerIds.first], club),
    );
  }
  if (e.kind == EventKind.positionSwap) {
    return S.positionSwapEvent(
      playerNames([e.playerIds.first], club),
      playerNames([e.playerIds.last], club),
    );
  }
  final who = e.kind == EventKind.card || e.playerIds.isEmpty
      ? ''
      : ' – ${playerNames(e.playerIds, club)}';
  final what = switch (e.kind) {
    EventKind.reception => S.receptionEvent(e.receptionRating ?? 0),
    EventKind.attack => S.attackAttemptEvent,
    EventKind.timeout => S.timeoutFor(
      e.timeoutSide == Side.us
          ? teamName ?? S.defaultTeamName
          : opponent ?? S.opponentDefault,
    ),
    EventKind.card => S.cardEvent(
      switch (e.cardType!) {
        CardType.yellow => S.yellowCard,
        CardType.red => S.redCard,
        CardType.expulsion => S.expulsion,
        CardType.disqualification => S.disqualification,
      },
      e.playerIds.isNotEmpty
          ? playerNames(e.playerIds, club)
          : e.cardIsPlayer && e.cardSide == Side.them
          ? S.opponentPlayer
          : e.cardSide == Side.us
          ? teamName ?? S.defaultTeamName
          : opponent ?? S.opponentDefault,
    ),
    _ => S.pointTypeLabel(e.pointType!),
  };
  return '$what$who';
}

class EventTile extends StatelessWidget {
  const EventTile({
    super.key,
    required this.event,
    required this.match,
    required this.club,
  });

  final MatchEvent event;
  final VolleyMatch match;
  final Club club;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final parts = [
      S.setN(e.setNumber),
      '${e.scoreAfter.us}–${e.scoreAfter.them}',
      fmtTime(e.timestamp),
    ];
    if (e.kind == EventKind.reception && !e.isPoint) {
      parts.add(switch (receptionOutcome(match, e)) {
        Side.us => S.rallyWon,
        Side.them => S.rallyLost,
        null => S.rallyOpen,
      });
    }
    final colors = StatColors.of(context);
    return ListTile(
      dense: true,
      leading: CircleAvatar(
        radius: 14,
        backgroundColor: switch (e.kind) {
          EventKind.reception => colors.rating(e.receptionRating ?? 0),
          EventKind.substitution ||
          EventKind.liberoSubstitution ||
          EventKind.positionSwap => colors.neutral,
          EventKind.attack => colors.attack,
          EventKind.timeout => colors.side(e.timeoutSide),
          EventKind.card => switch (e.cardType!) {
            CardType.yellow => Colors.amber.shade700,
            CardType.red => Colors.red,
            CardType.expulsion ||
            CardType.disqualification => colors.side(e.cardSide),
          },
          EventKind.point => colors.side(e.pointWinner),
        },
        child: Icon(
          switch (e.kind) {
            EventKind.reception => Icons.call_received,
            EventKind.substitution => Icons.swap_horiz,
            EventKind.liberoSubstitution => Icons.sync_alt,
            EventKind.positionSwap => Icons.swap_calls,
            EventKind.attack => Icons.sports_handball,
            EventKind.timeout => Icons.pause_circle_outline,
            EventKind.card => Icons.style,
            EventKind.point => Icons.add,
          },
          size: 16,
          color: Colors.white,
        ),
      ),
      title: Text(
        describeEvent(
          e,
          club,
          teamName: club.teamById(match.teamId)?.name ?? S.defaultTeamName,
          opponent: match.opponent,
        ),
      ),
      subtitle: Text(parts.join(' · ')),
    );
  }
}
