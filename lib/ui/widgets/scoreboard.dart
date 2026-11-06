import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../models/enums.dart';
import '../../models/match_event.dart';
import '../theme.dart';

class Scoreboard extends StatelessWidget {
  const Scoreboard({
    super.key,
    required this.teamName,
    required this.opponent,
    required this.score,
    required this.serving,
    required this.setNumber,
    required this.setsUs,
    required this.setsThem,
    this.compact = false,
  });

  final String teamName;
  final String opponent;
  final Score score;
  final Side serving;
  final int setNumber;
  final int setsUs;
  final int setsThem;

  /// One-line bar pinned above the live screen once the full board scrolls away.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = StatColors.of(context);
    if (compact) return _compact(context, colors);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          children: [
            Expanded(child: _side(context, teamName, score.us, serving == Side.us, colors.us)),
            Column(
              children: [
                Text(S.setN(setNumber), style: text.labelLarge),
                Text('$setsUs–$setsThem',
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text(S.sets, style: text.labelSmall),
              ],
            ),
            Expanded(child: _side(context, opponent, score.them, serving == Side.them, colors.them)),
          ],
        ),
      ),
    );
  }

  Widget _compact(BuildContext context, StatColors colors) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    Widget name(String value, Color color) => Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleSmall?.copyWith(color: color, fontWeight: FontWeight.bold),
          ),
        );
    Widget points(int value, Color color) => Text('$value',
        style: text.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.bold));
    Widget ball(Color color) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Icon(Icons.sports_volleyball, size: 16, color: color),
        );
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (serving == Side.us) ball(colors.us),
                  name(teamName, colors.us),
                  const SizedBox(width: 8),
                  points(score.us, colors.us),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('${S.setN(setNumber)} · $setsUs–$setsThem', style: text.labelLarge),
            ),
            Expanded(
              child: Row(
                children: [
                  points(score.them, colors.them),
                  const SizedBox(width: 8),
                  name(opponent, colors.them),
                  if (serving == Side.them) ball(colors.them),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _side(BuildContext context, String name, int points, bool isServing, Color color) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isServing) ...[
              Icon(Icons.sports_volleyball, size: 18, color: color),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(color: color, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        Text('$points',
            style: text.displayMedium?.copyWith(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
