import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/effects.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState state;
  late List<String> sounds;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    state = ValleyState(await SharedPreferences.getInstance());
    sounds = [];
  });

  Future<void> showHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [homeRouteObserver],
      home: Home(s: state, play: sounds.add, idleDelay: const Duration(seconds: 15)),
    ));
    await tester.pump();
  }

  bool hudHidden(WidgetTester tester) {
    final settings = find.byTooltip('Настройки');
    final ignore = find.ancestor(of: settings, matching: find.byType(IgnorePointer));
    return tester.widgetList<IgnorePointer>(ignore).any((widget) => widget.ignoring);
  }

  testWidgets('idle hides controls, pet stays interactive, background restores them', (tester) async {
    await showHome(tester);
    expect(hudHidden(tester), isFalse);
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));
    expect(hudHidden(tester), isTrue);
    await tester.tap(find.byKey(const ValueKey('pet')));
    await tester.pump();
    expect(state.affection, 1);
    expect(sounds, contains('pet_shadow_cat'));
    expect(hudHidden(tester), isTrue);
    await tester.drag(find.byKey(const ValueKey('pet')), const Offset(50, 0));
    await tester.pump();
    expect(state.affection, 2);
    expect(hudHidden(tester), isTrue);
    await tester.tapAt(const Offset(990, 490));
    await tester.pump(const Duration(milliseconds: 500));
    expect(hudHidden(tester), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('activity resets idle timeout and a dialog pauses it', (tester) async {
    await showHome(tester);
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.byKey(const ValueKey('pet')));
    await tester.pump(const Duration(seconds: 10));
    expect(hudHidden(tester), isFalse);
    await tester.tap(find.byTooltip('Настройки'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 20));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));
    expect(hudHidden(tester), isFalse);
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));
    expect(hudHidden(tester), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pet stretches during a swipe and relaxes on release or cancellation', (tester) async {
    await showHome(tester);
    final pet = find.byKey(const ValueKey('pet'));
    Transform stretch() => tester.widget<Transform>(find.byKey(const ValueKey('pet-stroke-stretch')));
    final gesture = await tester.startGesture(tester.getCenter(pet));
    await gesture.moveBy(const Offset(35, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(stretch().alignment, Alignment.bottomCenter);
    expect(stretch().transform.entry(0, 1), lessThan(-.06));
    expect(state.affection, 0); // Visual movement is not an extra interaction.
    expect(sounds, isEmpty);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(stretch().transform.entry(0, 1), closeTo(0, .0001));
    expect(state.affection, 1);
    expect(sounds, ['pet_shadow_cat']);

    final cancelled = await tester.startGesture(tester.getCenter(pet));
    await cancelled.moveBy(const Offset(0, -35));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(stretch().alignment, Alignment.bottomCenter);
    expect(stretch().transform.entry(1, 1), greaterThan(1.05));
    await cancelled.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(stretch().transform.entry(1, 1), closeTo(1, .0001));
    expect(state.affection, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });


  testWidgets('tap effect follows the actual tap in pet-local coordinates', (tester) async {
    await showHome(tester);
    final pet = find.byKey(const ValueKey('pet'));
    final topLeft = tester.getTopLeft(pet);
    await tester.tapAt(topLeft + const Offset(35, 45));
    await tester.pump();
    expect(tester.widget<SparkleBurst>(find.byType(SparkleBurst)).center, const Offset(35, 45));
    final size = tester.getSize(pet);
    final second = Offset(size.width - 40, size.height - 50);
    await tester.tapAt(topLeft + second);
    await tester.pump();
    expect(tester.widget<SparkleBurst>(find.byType(SparkleBurst)).center, second);
    expect(state.affection, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
