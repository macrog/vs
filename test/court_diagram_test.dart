import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_stats/models/team.dart';
import 'package:volleyball_stats/ui/widgets/court_diagram.dart';

void main() {
  test('court zones match the selected player count', () {
    expect(CourtDiagram.zonesFor(2), [1, 5]);
    expect(CourtDiagram.zonesFor(3), [1, 3, 5]);
    expect(CourtDiagram.zonesFor(4), [1, 3, 5, 6]);
    expect(CourtDiagram.zonesFor(5), [1, 2, 3, 4, 5]);
    expect(CourtDiagram.zonesFor(6), [1, 2, 3, 4, 5, 6]);
  });

  test('court rows and lineup slots preserve their zone assignments', () {
    expect(CourtDiagram.rowsFor(2), [
      [],
      [5, 1],
    ]);
    expect(CourtDiagram.rowsFor(3), [
      [3],
      [5, 1],
    ]);
    expect(CourtDiagram.rowsFor(4), [
      [3],
      [5, 6, 1],
    ]);
    expect(CourtDiagram.rowsFor(5), [
      [4, 3, 2],
      [5, 1],
    ]);
    expect(CourtDiagram.rowsFor(6), [
      [4, 3, 2],
      [5, 6, 1],
    ]);

    expect(CourtDiagram.slotForZone(2, 5), 2);
    expect(CourtDiagram.slotForZone(4, 6), 4);
    expect(CourtDiagram.slotForZone(4, 2), isNull);
  });

  testWidgets('zone taps still target the matching rotation slot', (
    tester,
  ) async {
    var selectedSlot = 0;
    final club = Club(
      players: [
        Player(id: 'a', name: 'Player 1', number: 1),
        Player(id: 'b', name: 'Player 2', number: 2),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CourtDiagram(
            lineup: const ['a', 'b'],
            club: club,
            onTapPosition: (slot) => selectedSlot = slot,
          ),
        ),
      ),
    );

    expect(find.text('P5'), findsOneWidget);
    expect(find.text('Player 2'), findsOneWidget);
    await tester.tap(find.text('P5'));
    expect(selectedSlot, 2);
  });
}
