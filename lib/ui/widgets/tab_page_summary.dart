import 'package:flutter/material.dart';

import '../theme.dart';

class TabPageSummary extends StatelessWidget {
  const TabPageSummary({super.key, this.badge, this.subtitle});

  final String? badge;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    if (badge == null && subtitle == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final color = StatColors.of(context).us;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (subtitle != null)
          Expanded(
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (subtitle != null && badge != null) const SizedBox(width: 8),
        if (subtitle == null && badge != null) const Spacer(),
        if (badge != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withAlpha(60)),
            ),
            child: Text(
              badge!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
