import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/main.dart';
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
    expect(sounds, contains('pet_cuddle'));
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
}
