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
    this.teamIsHome = true,
    this.compact = false,
  });

  final String teamName;
  final String opponent;
  final Score score;
  final Side serving;
  final int setNumber;
  final int setsUs;
  final int setsThem;
  final bool teamIsHome;

  /// One-line bar pinned above the live screen once the full board scrolls away.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = StatColors.of(context);
    final firstIsUs = teamIsHome;
    final firstName = firstIsUs ? teamName : opponent;
    final secondName = firstIsUs ? opponent : teamName;
    final firstScore = firstIsUs ? score.us : score.them;
    final secondScore = firstIsUs ? score.them : score.us;
    final firstServing = serving == (firstIsUs ? Side.us : Side.them);
    final secondServing = serving == (firstIsUs ? Side.them : Side.us);
    final firstColor = firstIsUs ? colors.us : colors.them;
    final secondColor = firstIsUs ? colors.them : colors.us;
    final firstSets = firstIsUs ? setsUs : setsThem;
    final secondSets = firstIsUs ? setsThem : setsUs;
    if (compact) {
      return _compact(
        context,
        firstName,
        secondName,
        firstScore,
        secondScore,
        firstServing,
        secondServing,
        firstColor,
        secondColor,
        firstSets,
        secondSets,
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          children: [
            Expanded(child: _side(context, firstName, firstScore, firstServing, firstColor)),
            Column(
              children: [
                Text(S.setN(setNumber), style: text.labelLarge),
                Text('$firstSets–$secondSets',
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text(S.sets, style: text.labelSmall),
              ],
            ),
            Expanded(child: _side(context, secondName, secondScore, secondServing, secondColor)),
          ],
        ),
      ),
    );
  }

  Widget _compact(
    BuildContext context,
    String firstName,
    String secondName,
    int firstScore,
    int secondScore,
    bool firstServing,
    bool secondServing,
    Color firstColor,
    Color secondColor,
    int firstSets,
    int secondSets,
  ) {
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
                  if (firstServing) ball(firstColor),
                  name(firstName, firstColor),
                  const SizedBox(width: 8),
                  points(firstScore, firstColor),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('${S.setN(setNumber)} · $firstSets–$secondSets',
                  style: text.labelLarge),
            ),
            Expanded(
              child: Row(
                children: [
                  points(secondScore, secondColor),
                  const SizedBox(width: 8),
                  name(secondName, secondColor),
                  if (secondServing) ball(secondColor),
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
