import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/effects.dart';

void main() {
  testWidgets('tap and stroke have distinct callbacks without changing egg defaults', (tester) async {
    var strokes = 0, taps = 0;
    await tester.pumpWidget(MaterialApp(home: Center(child: StrokeInteraction(
      onStroke: () => strokes++, onTap: () => taps++, child: const SizedBox(width: 180, height: 180),
    ))));
    await tester.tap(find.byType(StrokeInteraction));
    expect(taps, 1); expect(strokes, 0);
    await tester.drag(find.byType(StrokeInteraction), const Offset(45, 0));
    expect(taps, 1); expect(strokes, 1);
    await tester.pumpWidget(MaterialApp(home: Center(child: StrokeInteraction(
      onStroke: () => strokes++, child: const SizedBox(width: 180, height: 180),
    ))));
    await tester.tap(find.byType(StrokeInteraction));
    expect(strokes, 2);
  });
}
