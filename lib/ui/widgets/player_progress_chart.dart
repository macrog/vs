import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/stats.dart';
import '../../models/match.dart';
import '../theme.dart';

class PlayerProgressChart extends StatefulWidget {
  const PlayerProgressChart({
    super.key,
    required this.playerId,
    required this.matches,
  });

  final String playerId;
  final List<VolleyMatch> matches;

  @override
  State<PlayerProgressChart> createState() => _PlayerProgressChartState();
}

class _PlayerProgressChartState extends State<PlayerProgressChart> {
  late final PageController _pageController;
  int _currentMetric = 0;
  int? _selectedMatch;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _selectedMatch = widget.matches.isEmpty ? null : widget.matches.length - 1;
  }

  @override
  void didUpdateWidget(covariant PlayerProgressChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playerId != widget.playerId) {
      _currentMetric = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
      _selectedMatch = widget.matches.isEmpty
          ? null
          : widget.matches.length - 1;
    } else if (widget.matches.isEmpty) {
      _selectedMatch = null;
    } else {
      _selectedMatch = (_selectedMatch ?? widget.matches.length - 1).clamp(
        0,
        widget.matches.length - 1,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final playerStats = [
      for (final match in widget.matches)
        computeStats([match]).player(widget.playerId),
    ];
    final color = StatColors.of(context).us;
    final metrics = <_ProgressMetric>[
      _ProgressMetric(
        id: 'points',
        label: S.progressPoints,
        description: S.progressPointsDescription,
        color: color,
        values: [for (final stats in playerStats) stats.points.toDouble()],
        format: (value) => value.toStringAsFixed(0),
        axisFormat: (value) => value.toStringAsFixed(1),
      ),
      _ProgressMetric(
        id: 'killPct',
        label: S.progressKillPct,
        description: S.progressKillPctDescription,
        color: color,
        values: [for (final stats in playerStats) stats.killPct],
        format: fmtPct,
        axisFormat: (value) => '${value.toStringAsFixed(1)}%',
      ),
      _ProgressMetric(
        id: 'acs',
        label: S.progressAcs,
        description: S.progressAcsDescription,
        color: color,
        values: [
          for (final stats in playerStats) stats.attackContributionScore,
        ],
        format: fmtAvg,
        axisFormat: (value) => value.toStringAsFixed(2),
      ),
      _ProgressMetric(
        id: 'serveEfficiency',
        label: S.progressServeEfficiency,
        description: S.progressServeEfficiencyDescription,
        color: color,
        values: [for (final stats in playerStats) stats.serveEfficiencyPct],
        format: fmtPct,
        axisFormat: (value) => '${value.toStringAsFixed(1)}%',
        canBeNegative: true,
      ),
      _ProgressMetric(
        id: 'receptionQuality',
        label: S.progressReceptionQuality,
        description: S.progressReceptionQualityDescription,
        color: color,
        values: [for (final stats in playerStats) stats.reception.qualityPct],
        format: fmtPct,
        axisFormat: (value) => '${value.toStringAsFixed(1)}%',
      ),
      _ProgressMetric(
        id: 'rcs',
        label: S.progressRcs,
        description: S.progressRcsDescription,
        color: color,
        values: [
          for (final stats in playerStats) stats.reception.contributionScore,
        ],
        format: fmtAvg,
        axisFormat: (value) => value.toStringAsFixed(2),
      ),
    ];
    final selectedMatch = _selectedMatch;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: widget.matches.isEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.playerProgressHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 12),
                  Text(S.playerProgressEmpty),
                ],
              )
            : Column(
                children: [
                  Text(S.playerProgressHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 350,
                    child: PageView.builder(
                      key: const ValueKey('playerProgressPages'),
                      controller: _pageController,
                      itemCount: metrics.length,
                      onPageChanged: (page) =>
                          setState(() => _currentMetric = page),
                      itemBuilder: (context, index) => _MetricProgressPage(
                        metric: metrics[index],
                        matches: widget.matches,
                        selectedMatch: selectedMatch,
                        onSelectMatch: (matchIndex) =>
                            setState(() => _selectedMatch = matchIndex),
                        gridColor: scheme.outlineVariant,
                        labelColor: scheme.onSurfaceVariant,
                        surfaceColor: scheme.surface,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: S.previousProgressMetric,
                        onPressed: _currentMetric == 0
                            ? null
                            : () => _pageController.previousPage(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              S.progressPage(
                                _currentMetric + 1,
                                metrics.length,
                              ),
                              style: theme.textTheme.labelSmall,
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (
                                  var index = 0;
                                  index < metrics.length;
                                  index++
                                )
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    width: index == _currentMetric ? 18 : 6,
                                    height: 6,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: index == _currentMetric
                                          ? color
                                          : scheme.outlineVariant,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: S.nextProgressMetric,
                        onPressed: _currentMetric == metrics.length - 1
                            ? null
                            : () => _pageController.nextPage(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _ProgressMetric {
  const _ProgressMetric({
    required this.id,
    required this.label,
    required this.description,
    required this.color,
    required this.values,
    required this.format,
    required this.axisFormat,
    this.canBeNegative = false,
  });

  final String id;
  final String label;
  final String description;
  final Color color;
  final List<double?> values;
  final String Function(double) format;
  final String Function(double) axisFormat;
  final bool canBeNegative;
}

class _MetricProgressPage extends StatelessWidget {
  const _MetricProgressPage({
    required this.metric,
    required this.matches,
    required this.selectedMatch,
    required this.onSelectMatch,
    required this.gridColor,
    required this.labelColor,
    required this.surfaceColor,
  });

  final _ProgressMetric metric;
  final List<VolleyMatch> matches;
  final int? selectedMatch;
  final ValueChanged<int> onSelectMatch;
  final Color gridColor;
  final Color labelColor;
  final Color surfaceColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = selectedMatch == null ? null : metric.values[selectedMatch!];
    final hasValues = metric.values.any((value) => value != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                metric.label,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(
              Icons.swipe,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(metric.description, style: theme.textTheme.bodySmall),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                selectedMatch == null
                    ? S.playerProgressEmpty
                    : '${S.gameNumber(selectedMatch! + 1)} · ${fmtDate(matches[selectedMatch!].createdAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value == null ? S.dash : metric.format(value),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: metric.color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: hasValues
              ? LayoutBuilder(
                  builder: (context, constraints) {
                    final chartSize = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    return GestureDetector(
                      key: ValueKey('playerProgressPlot-${metric.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        if (matches.length < 2) {
                          onSelectMatch(0);
                          return;
                        }
                        final plotWidth =
                            chartSize.width -
                            _ProgressChartPainter.leftInset -
                            _ProgressChartPainter.rightInset;
                        final x =
                            (details.localPosition.dx -
                                    _ProgressChartPainter.leftInset)
                                .clamp(0.0, plotWidth);
                        onSelectMatch(
                          (x / plotWidth * (matches.length - 1)).round(),
                        );
                      },
                      child: CustomPaint(
                        size: chartSize,
                        painter: _ProgressChartPainter(
                          metric: metric,
                          selectedMatch: selectedMatch,
                          matchCount: matches.length,
                          gridColor: gridColor,
                          labelColor: labelColor,
                          surfaceColor: surfaceColor,
                        ),
                      ),
                    );
                  },
                )
              : Center(
                  child: Text(
                    S.playerProgressMetricNoData,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ProgressChartPainter extends CustomPainter {
  const _ProgressChartPainter({
    required this.metric,
    required this.selectedMatch,
    required this.matchCount,
    required this.gridColor,
    required this.labelColor,
    required this.surfaceColor,
  });

  static const leftInset = 58.0;
  static const rightInset = 10.0;
  static const _topInset = 12.0;
  static const _bottomInset = 26.0;

  final _ProgressMetric metric;
  final int? selectedMatch;
  final int matchCount;
  final Color gridColor;
  final Color labelColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= leftInset + rightInset ||
        size.height <= _topInset + _bottomInset) {
      return;
    }
    final defined = metric.values.whereType<double>().toList();
    if (defined.isEmpty) return;

    final minValue = defined.reduce(math.min);
    final maxValue = defined.reduce(math.max);
    final valueRange = maxValue - minValue;
    final padding = valueRange == 0
        ? math.max(maxValue.abs() * 0.1, 0.5)
        : valueRange * 0.12;
    var minY = minValue - padding;
    var maxY = maxValue + padding;
    if (!metric.canBeNegative) minY = math.max(0, minY);
    if (metric.canBeNegative) {
      minY = math.min(0, minY);
      maxY = math.max(0, maxY);
    }
    if (maxY <= minY) maxY = minY + 1;

    final plot = Rect.fromLTRB(
      leftInset,
      _topInset,
      size.width - rightInset,
      size.height - _bottomInset,
    );
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var index = 0; index <= 2; index++) {
      final fraction = index / 2;
      final y = plot.bottom - fraction * plot.height;
      final tick = minY + (maxY - minY) * fraction;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _drawLabel(
        canvas,
        metric.axisFormat(tick),
        Offset(0, y - 6),
        width: leftInset - 8,
        align: TextAlign.right,
      );
    }

    if (selectedMatch case final index? when matchCount > 1) {
      final x = _xFor(index, plot);
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = metric.color.withAlpha(100)
          ..strokeWidth = 1,
      );
    }

    double yFor(double value) =>
        plot.bottom - ((value - minY) / (maxY - minY)) * plot.height;

    final linePaint = Paint()
      ..color = metric.color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var index = 0; index < metric.values.length - 1; index++) {
      final first = metric.values[index];
      final second = metric.values[index + 1];
      if (first == null || second == null) continue;
      canvas.drawLine(
        Offset(_xFor(index, plot), yFor(first)),
        Offset(_xFor(index + 1, plot), yFor(second)),
        linePaint,
      );
    }
    for (var index = 0; index < metric.values.length; index++) {
      final value = metric.values[index];
      if (value == null) continue;
      final point = Offset(_xFor(index, plot), yFor(value));
      canvas.drawCircle(point, 3.5, Paint()..color = metric.color);
      if (index == selectedMatch) {
        canvas.drawCircle(
          point,
          7,
          Paint()
            ..color = surfaceColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawCircle(point, 5, Paint()..color = metric.color);
      }
    }

    _drawLabel(canvas, '1', Offset(plot.left, plot.bottom + 5));
    if (matchCount > 1) {
      _drawLabel(
        canvas,
        '$matchCount',
        Offset(plot.right - 20, plot.bottom + 5),
        width: 20,
        align: TextAlign.right,
      );
    }
  }

  double _xFor(int index, Rect plot) => matchCount == 1
      ? plot.center.dx
      : plot.left + index / (matchCount - 1) * plot.width;

  void _drawLabel(
    Canvas canvas,
    String value,
    Offset offset, {
    double? width,
    TextAlign align = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(color: labelColor, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(maxWidth: width ?? double.infinity);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _ProgressChartPainter oldDelegate) =>
      oldDelegate.metric != metric ||
      oldDelegate.matchCount != matchCount ||
      oldDelegate.selectedMatch != selectedMatch ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.surfaceColor != surfaceColor;
}
