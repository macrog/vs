import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../models/enums.dart';
import '../theme.dart';

class PlayerRoleBadge extends StatelessWidget {
  const PlayerRoleBadge({super.key, required this.role, this.compact = false});

  final PlayerRole role;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = (theme.extension<PlayerRolePalette>() ?? PlayerRolePalette.classic).color(role);
    final foreground = ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : Colors.black;
    final label = compact ? S.playerRoleAbbreviation(role) : S.playerRoleName(role);

    return Semantics(
      label: S.playerRoleName(role),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: theme.colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 8, vertical: compact ? 1 : 4),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (compact ? theme.textTheme.labelSmall : theme.textTheme.bodySmall)?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
