import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/parallax_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('all prepared scene layers are bundled', () async {
    for (final name in parallaxLayers.values) {
      for (final layer in ['far', if (name == 'journey_moonlit') 'moon', 'middle', 'front']) {
        final bytes = await rootBundle.load('assets/parallax/${name}_$layer.png');
        expect(bytes.lengthInBytes, greaterThan(1000));
      }
    }
  });

  test('every current full-screen background has prepared planes', () {
    const sceneArt = <String>{
      'sunlit_valley.png', 'sakura_valley.jpg', 'underwater.png',
      'journey_moonlit.png', 'quest_moon_valley.png', 'summon_hall.jpg',
      'shop_art.jpg', 'collection_art.jpg', 'inventory_art.jpg',
      'festival_scene.jpg', 'prologue_world.png', 'egg_opening_user.png',
      'bg_egg_reveal.png',
    };
    expect(sceneArt.length,13);
    expect(parallaxLayers.containsKey('assets/backgrounds/training_art.jpg'),isTrue);
    for (final art in sceneArt) {
      expect(parallaxLayers.containsKey('assets/backgrounds/$art'),isTrue,reason:art);
    }
  });

  test('motion preference survives reload and reset', () async {
    final prefs = await SharedPreferences.getInstance();
    var state = ValleyState(prefs);
    expect(state.backgroundMotion, true);
    state.backgroundMotion = false;state.update();
    await Future<void>.delayed(Duration.zero);
    state = ValleyState(prefs)..load();
    expect(state.backgroundMotion, false);
    state.reset();expect(state.backgroundMotion, true);
  });

  testWidgets('tilt moves the three planes at different speeds and disabling restores art', (tester) async {
    final samples = StreamController<Offset>.broadcast();
    addTearDown(samples.close);
    Future<void> show(bool enabled, {bool reduced = false}) => tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduced),child: child!),
      home: ParallaxBackground(asset: 'assets/backgrounds/sunlit_valley.png', enabled: enabled, samples: samples.stream)));
    await show(true);
    for (var i = 0; i < 50 && !samples.hasListener; i++) { await tester.pump(const Duration(milliseconds: 100)); }
    expect(samples.hasListener, true);
    samples.add(Offset.zero);await tester.pump();
    samples.add(const Offset(4, 2));await tester.pump();
    Offset offset(String layer) {
      final matrix = tester.widget<Transform>(find.byKey(ValueKey('parallax-$layer'))).transform;
      return Offset(matrix.entry(0, 3), matrix.entry(1, 3));
    }
    expect(offset('far').dx.abs(), greaterThan(0));
    expect(offset('front').dx.abs(), greaterThan(offset('middle').dx.abs()));
    expect(offset('middle').dx.abs(), greaterThan(offset('far').dx.abs()));
    await show(false);await tester.pump();
    expect(find.byKey(const ValueKey('home-background-art')), findsOneWidget);
    expect(find.byKey(const ValueKey('parallax-front')), findsNothing);
    expect(samples.hasListener, false);
    await show(true, reduced:true);await tester.pump();
    expect(find.byKey(const ValueKey('home-background-art')), findsOneWidget);
    expect(samples.hasListener, false);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('covered routes and paused app release the motion listener', (tester) async {
    final samples = StreamController<Offset>.broadcast();
    addTearDown(samples.close);
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey:nav,home:ParallaxBackground(
      asset:'assets/backgrounds/journey_moonlit.png',enabled:true,samples:samples.stream)));
    Future<void> waitForListener(bool expected) async {
      for (var i=0;i<50 && samples.hasListener!=expected;i++) {
        await tester.pump(const Duration(milliseconds:100));
      }
      expect(samples.hasListener,expected);
    }
    await waitForListener(true);
    samples.add(Offset.zero);await tester.pump();
    expect(find.byKey(const ValueKey('parallax-front')),findsOneWidget);
    expect(find.byKey(const ValueKey('parallax-moon')),findsOneWidget);
    samples.add(const Offset(4,2));await tester.pump();
    final far=tester.widget<Transform>(find.byKey(const ValueKey('parallax-far'))).transform.entry(0,3).abs();
    final moon=tester.widget<Transform>(find.byKey(const ValueKey('parallax-moon'))).transform.entry(0,3).abs();
    final middle=tester.widget<Transform>(find.byKey(const ValueKey('parallax-middle'))).transform.entry(0,3).abs();
    expect(moon,greaterThan(far));expect(middle,greaterThan(moon));
    nav.currentState!.push(MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:Text('next'))));
    await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await waitForListener(false);
    nav.currentState!.pop();await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await waitForListener(true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await tester.pump();
    expect(samples.hasListener,false);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pump();
    await waitForListener(true);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('unknown scenes remain static without opening sensor stream', (tester) async {
    final samples=StreamController<Offset>.broadcast();
    addTearDown(samples.close);
    await tester.pumpWidget(MaterialApp(home:ParallaxBackground(
      asset:'assets/backgrounds/path_islands.jpg',enabled:true,samples:samples.stream)));
    await tester.pump();
    expect(find.byKey(const ValueKey('home-background-art')),findsOneWidget);
    expect(samples.hasListener,false);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
