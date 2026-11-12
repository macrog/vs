import 'dart:math' as math;

import 'package:flutter/material.dart';

typedef PlayerSkill = ({
  String label,
  double? player,
  double? average,
  String playerText,
  String averageText,
});

double? _relativeValue(double? value, double? average) {
  if (value == null || average == null) return null;
  if (average == 0) return value == 0 ? 0.5 : 0.5 + value / (2 * value.abs());
  return (value / (2 * average)).clamp(0.0, 1.0);
}

class PlayerSkillsRadar extends StatefulWidget {
  const PlayerSkillsRadar({
    super.key,
    required this.skills,
    required this.playerName,
    required this.averageLabel,
  });

  final List<PlayerSkill> skills;
  final String playerName;
  final String averageLabel;

  @override
  State<PlayerSkillsRadar> createState() => _PlayerSkillsRadarState();
}

class _PlayerSkillsRadarState extends State<PlayerSkillsRadar> {
  int? _selectedSkill;

  int? _skillAt(Offset position, Size size) {
    if (widget.skills.isEmpty) return null;
    final center = Offset(size.width / 2, size.height / 2 + 5);
    final radius = math.min(size.width * 0.32, size.height * 0.32);
    var closestIndex = -1;
    var closestDistance = 28.0;
    for (var i = 0; i < widget.skills.length; i++) {
      final skill = widget.skills[i];
      final angle = -math.pi / 2 + i * 2 * math.pi / widget.skills.length;
      for (final value in [skill.player, skill.average]) {
        final scale = _relativeValue(value, skill.average);
        if (scale == null) continue;
        final point = center + Offset(math.cos(angle), math.sin(angle)) * radius * scale;
        final distance = (position - point).distance;
        if (distance < closestDistance) {
          closestDistance = distance;
          closestIndex = i;
        }
      }
    }
    return closestIndex < 0 ? null : closestIndex;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final playerColor = theme.colorScheme.primary;
    final averageColor = theme.colorScheme.onSurface.withValues(alpha: 0.22);
    final selected = _selectedSkill;
    return Column(
      children: [
        SizedBox(
          height: 340,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, 340);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) =>
                    setState(() => _selectedSkill = _skillAt(details.localPosition, size)),
                child: CustomPaint(
                  painter: _RadarPainter(
                    skills: widget.skills,
                    playerColor: playerColor,
                    averageColor: averageColor,
                    labelColor: theme.colorScheme.onSurface,
                  ),
                ),
              );
            },
          ),
        ),
        if (selected case final index?) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.skills[index].label, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: _SkillValue(
                        label: widget.playerName,
                        value: widget.skills[index].playerText,
                      ),
                    ),
                    Expanded(
                      child: _SkillValue(
                        label: widget.averageLabel,
                        value: widget.skills[index].averageText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 4,
          children: [
            _LegendItem(color: playerColor, label: widget.playerName),
            _LegendItem(color: averageColor, label: widget.averageLabel),
          ],
        ),
      ],
    );
  }
}

class _SkillValue extends StatelessWidget {
  const _SkillValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall,
      ),
      Text(
        value,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    ],
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({
    required this.skills,
    required this.playerColor,
    required this.averageColor,
    required this.labelColor,
  });

  final List<PlayerSkill> skills;
  final Color playerColor;
  final Color averageColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (skills.length < 3) return;
    final center = Offset(size.width / 2, size.height / 2 + 5);
    final radius = math.min(size.width * 0.32, size.height * 0.32);
    final angles = [
      for (var i = 0; i < skills.length; i++) -math.pi / 2 + i * 2 * math.pi / skills.length,
    ];
    Offset pointAt(int index, double r) =>
        center + Offset(math.cos(angles[index]), math.sin(angles[index])) * radius * r;
    final gridPaint = Paint()
      ..color = labelColor.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final scale in [0.25, 0.5, 0.75, 1.0]) {
      final path = Path();
      for (var i = 0; i < skills.length; i++) {
        final point = pointAt(i, scale);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }
    for (var i = 0; i < skills.length; i++) {
      canvas.drawLine(center, pointAt(i, 1), gridPaint);
    }

    void drawSeries(List<double?> values, Color color, {bool fill = false}) {
      final path = Path();
      var first = true;
      var count = 0;
      for (var i = 0; i < values.length; i++) {
        final value = values[i];
        if (value == null) {
          first = true;
          continue;
        }
        final point = pointAt(i, value.clamp(0, 1));
        if (first) {
          path.moveTo(point.dx, point.dy);
          first = false;
        } else {
          path.lineTo(point.dx, point.dy);
        }
        count++;
        if (count == values.length) path.close();
      }
      if (count >= 3 && fill) {
        canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.10));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      for (var i = 0; i < values.length; i++) {
        final value = values[i];
        if (value == null) continue;
        canvas.drawCircle(pointAt(i, value.clamp(0, 1)), 3, Paint()..color = color);
      }
    }

    drawSeries([for (final skill in skills) skill.average == null ? null : 0.5], averageColor);
    drawSeries(
      [for (final skill in skills) _relativeValue(skill.player, skill.average)],
      playerColor,
      fill: true,
    );

    for (var i = 0; i < skills.length; i++) {
      final angle = angles[i];
      final labelCenter = center + Offset(math.cos(angle), math.sin(angle)) * (radius + 40);
      final text = TextPainter(
        text: TextSpan(
          text: skills[i].label,
          style: TextStyle(color: labelColor, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
        textAlign: math.cos(angle) > 0.35
            ? TextAlign.left
            : math.cos(angle) < -0.35
            ? TextAlign.right
            : TextAlign.center,
        maxLines: 2,
      )..layout(maxWidth: 105);
      final dx = (labelCenter.dx - text.width / 2).clamp(0.0, size.width - text.width);
      final dy = (labelCenter.dy - text.height / 2).clamp(0.0, size.height - text.height);
      text.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.skills != skills ||
      old.playerColor != playerColor ||
      old.averageColor != averageColor ||
      old.labelColor != labelColor;
}
