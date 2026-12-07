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

  testWidgets('direction follows a stroke and cancellation does not count it', (tester) async {
    var strokes = 0, taps = 0, ends = 0;
    final directions = <Offset>[], tapsAt = <Offset>[];
    await tester.pumpWidget(MaterialApp(home: Center(child: StrokeInteraction(
      onStroke: () => strokes++, onTap: () => taps++,
      onStrokeMove: directions.add, onStrokeEnd: () => ends++, onTapPosition: tapsAt.add,
      child: const SizedBox(width: 200, height: 200),
    ))));
    final center = tester.getCenter(find.byType(StrokeInteraction));
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(25, 0));
    expect(directions.last.dx, closeTo(1, .001));
    expect(directions.last.dy, closeTo(0, .001));
    expect(strokes, 0);
    await gesture.moveBy(const Offset(-25, 0));
    expect(directions.last.dx, closeTo(-1, .001));
    expect(strokes, 1); // Existing reversal counting is unchanged.
    await gesture.up();
    expect(strokes, 2);
    expect(taps, 0);
    expect(ends, 1);

    final cancelled = await tester.startGesture(center);
    await cancelled.moveBy(const Offset(0, -30));
    expect(directions.last.dx, closeTo(0, .001));
    expect(directions.last.dy, closeTo(-1, .001));
    await cancelled.cancel();
    expect(strokes, 2);
    expect(ends, 2);
    final count = directions.length;
    await tester.tap(find.byType(StrokeInteraction));
    expect(directions.length, count);
    expect(taps, 1);
    expect(tapsAt, [const Offset(100, 100)]);
  });

}
