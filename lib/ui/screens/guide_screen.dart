import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  static const List<String?> _images = [
    'assets/guide/01_create_player.png',
    'assets/guide/02_create_team_assign_players.png',
    'assets/guide/03_new_match_rotation.png',
    'assets/guide/04_service_reception.png',
    'assets/guide/05_attack_in_play.png',
    'assets/guide/06_point_choices.png',
    'assets/guide/06_point_choices.png',
    'assets/guide/07_substitution.png',
    'assets/guide/08_end_set_menu.png',
    null,
  ];

  static const Map<int, String> _spanishGifs = {
    3: 'assets/guide/service-reception-es.gif',
    4: 'assets/guide/attack-in-play-es.gif',
    5: 'assets/guide/attack-kill-es.gif',
    6: 'assets/guide/attack-error-es.gif',
  };

  final _pages = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage == _images.length - 1) {
      Navigator.of(context).pop();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _showImage(String image) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(S.guide),
            leading: IconButton(
              tooltip: S.guideClose,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ),
          body: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4,
            child: Center(child: Image.asset(image, fit: BoxFit.contain)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(S.guide)),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_currentPage + 1) / _images.length,
              minHeight: 3,
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _images.length,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemBuilder: (context, page) {
                  final gif = S.lang == AppLanguage.es
                      ? _spanishGifs[page]
                      : null;
                  final image = gif ?? _images[page];
                  final imageWidth = gif == null
                      ? 240.0
                      : math
                            .min(320.0, MediaQuery.sizeOf(context).width - 40)
                            .toDouble();
                  final imageHeight = gif == null ? 450.0 : imageWidth * 2.18;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          page < 3
                              ? S.guideBasics
                              : page < 7
                              ? S.guideRecordStats
                              : page < 9
                              ? S.guideMoreActions
                              : S.guideStatsSummary,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          S.guidePageTitle(page),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          S.guidePageBody(page),
                          style: theme.textTheme.bodyLarge,
                        ),
                        if (image != null) ...[
                          const SizedBox(height: 18),
                          Center(
                            child: Column(
                              children: [
                                Material(
                                  color: scheme.surface,
                                  elevation: 2,
                                  borderRadius: BorderRadius.circular(14),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => _showImage(image),
                                    child: Image.asset(
                                      image,
                                      width: imageWidth,
                                      height: imageHeight,
                                      fit: BoxFit.contain,
                                      semanticLabel: S.guidePageTitle(page),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  S.guideTapImage,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 20),
                          Text(
                            S.guideStatsReference,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLow,
                              border: Border.all(color: scheme.outlineVariant),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                for (final (index, definition)
                                    in S.statsLegend.indexed) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: '${definition.$1}: ',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            TextSpan(text: definition.$2),
                                          ],
                                        ),
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                  ),
                                  if (index < S.statsLegend.length - 1)
                                    Divider(
                                      height: 1,
                                      indent: 12,
                                      endIndent: 12,
                                      color: scheme.outlineVariant,
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  IconButton(
                    tooltip: S.guidePrevious,
                    onPressed: _currentPage == 0
                        ? null
                        : () => _pages.previousPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Text(S.guidePageCount(_currentPage + 1, _images.length)),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _next,
                    icon: Icon(
                      _currentPage == _images.length - 1
                          ? Icons.check
                          : Icons.arrow_forward,
                    ),
                    label: Text(
                      _currentPage == _images.length - 1
                          ? S.guideDone
                          : S.guideNext,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
