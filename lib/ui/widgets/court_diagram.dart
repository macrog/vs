import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../models/team.dart';
import '../theme.dart';

/// Our half of the court seen from behind the baseline, net at the top.
class CourtDiagram extends StatelessWidget {
  const CourtDiagram({
    super.key,
    required this.lineup,
    required this.club,
    this.serverMarker = false,
    this.serverPosition = 1,
    this.onTapPosition,
    this.onLongPressPosition,
  });

  /// Player IDs in rotation order (index 0 = the server's position).
  final List<String?> lineup;
  final Club club;

  /// Marks position 1 as the current server.
  final bool serverMarker;

  /// 1-based lineup slot of the server.
  final int serverPosition;

  /// Callbacks receive the 1-based index in [lineup], not the court zone.
  final ValueChanged<int>? onTapPosition;
  final ValueChanged<int>? onLongPressPosition;

  /// Court zones used by each lineup slot, in rotation order.
  static List<int> zonesFor(int n) => switch (n) {
    2 => [1, 5],
    3 => [1, 3, 5],
    4 => [1, 3, 5, 6],
    5 => [1, 2, 3, 4, 5],
    _ => [for (var zone = 1; zone <= n; zone++) zone],
  };

  /// Returns the 1-based lineup slot assigned to [zone], if it is in use.
  static int? slotForZone(int n, int zone) {
    final slot = zonesFor(n).indexOf(zone);
    return slot < 0 ? null : slot + 1;
  }

  /// Front and back court zones, left to right (back right is zone 1).
  static List<List<int>> rowsFor(int n) {
    final zones = zonesFor(n).toSet();
    return [
      [
        for (final zone in [4, 3, 2])
          if (zones.contains(zone)) zone,
      ],
      [
        for (final zone in [5, 6, 1])
          if (zones.contains(zone)) zone,
      ],
    ];
  }

  static const _netHeight = 12.0;

  @override
  Widget build(BuildContext context) {
    final rows = rowsFor(lineup.length);
    final colors = StatColors.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: AspectRatio(
          aspectRatio: 1.25,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final h = c.maxHeight;
              // Front zone is 3 m of the 9 m half court.
              final attackY = _netHeight + (h - _netHeight) / 3;
              final frontY = (_netHeight + attackY) / 2;
              final backY = attackY + (h - attackY) / 2;
              final diameter = (w / 7).clamp(44.0, 68.0);

              List<Widget> place(List<int> row, double centerY) {
                if (row.isEmpty) return const [];
                final slot = w / row.length;
                final width = slot.clamp(0.0, 120.0);
                final height = diameter + 24;
                return [
                  for (final (i, pos) in row.indexed)
                    Positioned(
                      left: slot * (i + 0.5) - width / 2,
                      top: centerY - height / 2,
                      width: width,
                      height: height,
                      child: _player(context, pos, diameter),
                    ),
                ];
              }

              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CourtPainter(
                          netHeight: _netHeight,
                          attackY: attackY,
                          colors: colors,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: attackY + 3,
                      child: Text(
                        S.threeMeters,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.courtLine,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    ...place(rows.first, frontY),
                    ...place(rows.last, backY),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _player(BuildContext context, int pos, double d) {
    final text = Theme.of(context).textTheme;
    final colors = StatColors.of(context);
    final slot = slotForZone(lineup.length, pos)!;
    final id = lineup[slot - 1];
    final player = id == null ? null : club.playerById(id);
    final isServer = serverMarker && slot == serverPosition;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: isServer ? colors.highlight : Colors.white,
              elevation: 3,
              shape: CircleBorder(
                side: BorderSide(
                  color: isServer ? colors.serverRing : colors.discBorder,
                  width: 2,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTapPosition == null
                    ? null
                    : () => onTapPosition!(slot),
                onLongPress: onLongPressPosition == null
                    ? null
                    : () => onLongPressPosition!(slot),
                child: SizedBox.square(
                  dimension: d,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        S.positionShort(pos),
                        style: TextStyle(fontSize: 9, color: colors.discLabel),
                      ),
                      player == null
                          ? Icon(
                              Icons.add,
                              size: d * 0.4,
                              color: colors.discLabel,
                            )
                          : Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: d * 0.12,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${player.number}',
                                  style: TextStyle(
                                    fontSize: d * 0.36,
                                    height: 1.1,
                                    fontWeight: FontWeight.bold,
                                    color: colors.discNumber,
                                  ),
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ),
            if (isServer)
              Positioned(
                right: -4,
                top: -4,
                child: Icon(
                  Icons.sports_volleyball,
                  size: 20,
                  color: colors.discNumber,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: colors.nameplate,
            border: Border.all(color: colors.nameplateBorder),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            player?.name ?? S.emptySlot,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall,
          ),
        ),
      ],
    );
  }
}

class _CourtPainter extends CustomPainter {
  const _CourtPainter({
    required this.netHeight,
    required this.attackY,
    required this.colors,
  });

  final double netHeight;
  final double attackY;
  final StatColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 6.0;
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.court);
    canvas.drawRect(
      Rect.fromLTRB(0, netHeight, size.width, attackY),
      Paint()..color = colors.frontZone,
    );
    final line = Paint()
      ..color = colors.courtLine
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawRect(
      Rect.fromLTRB(inset, netHeight, size.width - inset, size.height - inset),
      line,
    );
    canvas.drawLine(
      Offset(inset, attackY),
      Offset(size.width - inset, attackY),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, netHeight),
      Paint()..color = colors.net,
    );
    // Net mesh.
    final mesh = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x, netHeight), mesh);
    }
  }

  @override
  bool shouldRepaint(_CourtPainter old) =>
      old.netHeight != netHeight ||
      old.attackY != attackY ||
      old.colors != colors;
}
