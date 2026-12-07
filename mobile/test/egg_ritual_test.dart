import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/parallax_background.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HighRandom implements Random {
  @override int nextInt(int max) => max-1;
  @override bool nextBool() => true;
  @override double nextDouble() => .99;
}

class ZeroRandom implements Random {
  @override int nextInt(int max) => 0;
  @override bool nextBool() => false;
  @override double nextDouble() => 0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('shell cracks progressively and upgrade starts with an intact blue egg', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state=ValleyState(await SharedPreferences.getInstance())..eggs=1;
    tester.view.physicalSize=const Size(1000,500);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sounds=<String>[];
    await tester.pumpWidget(MaterialApp(home:EggScreen(s:state,play:sounds.add,random:ZeroRandom())));
    expect(find.byKey(const ValueKey('assets/pets/egg_silver_stage1.png')), findsOneWidget);
    Future<void> hit() async {
      await tester.tap(find.byKey(const ValueKey('ritual-egg')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
    }
    await hit();
    await hit();
    expect(state.eggStage,2);
    expect(find.byKey(const ValueKey('assets/pets/egg_silver_stage2.png')), findsOneWidget);
    await hit();
    await hit();
    expect(state.eggStage,3);
    expect(find.byKey(const ValueKey('assets/pets/egg_silver_stage3.png')), findsOneWidget);
    await hit();
    expect(state.tier,1);
    expect(sounds,contains('egg_tap_tier0'));expect(sounds,contains('egg_crack_upgrade'));
    expect(find.byKey(const ValueKey('assets/pets/egg_blue_stage1.png')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('one swipe on the egg counts as one hit', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state=ValleyState(await SharedPreferences.getInstance())..eggs=1;
    tester.view.physicalSize=const Size(1000,500);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:EggScreen(s:state,play:(_){},random:ZeroRandom())));
    await tester.drag(find.byKey(const ValueKey('ritual-egg')),const Offset(80,0));
    await tester.pump();
    expect(state.hits,1);
    await tester.pump(const Duration(milliseconds:250));
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('mythic reward shows five stars and tap advances the queue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state=ValleyState(await SharedPreferences.getInstance())..eggs=5..particles=false;
    expect(state.startSummonBatch(5,featured:'stella'),true);
    state.tier=4;state.hits=eggActions[4]-1;
    tester.view.physicalSize=const Size(1000,500);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:EggScreen(s:state,play:(_){},random:ZeroRandom())));
    await tester.tap(find.byKey(const ValueKey('ritual-egg')));await tester.pump();
    await tester.pump(const Duration(milliseconds:280));await tester.pump(const Duration(milliseconds:400));
    await tester.pump(const Duration(milliseconds:120));await tester.pump(const Duration(milliseconds:400));
    final scene=tester.widget<ParallaxBackground>(find.byType(ParallaxBackground));
    expect(scene.asset,'assets/backgrounds/bg_egg_reveal.png');expect(scene.enabled,true);
    expect(find.text('★★★★★'),findsOneWidget);expect(find.text('Стелла'),findsOneWidget);
    final rewardImage=tester.widget<Image>(find.byKey(const ValueKey('reward-pet')));
    expect((rewardImage.image as AssetImage).assetName,'assets/pets/reward/stella.png');
    final size=tester.getSize(find.byKey(const ValueKey('reward-pet')));
    expect(size.width,size.height);expect(size.height,lessThan(500*.85));
    expect(find.textContaining('Следующее яйцо'),findsNothing);expect(state.summonRemaining,4);
    await tester.tapAt(const Offset(15,250));await tester.pump();
    expect(find.byKey(const ValueKey('ritual-egg')),findsOneWidget);
    expect(state.summonRemaining,4);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('slime reward uses the same proportional square as other pets', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state=ValleyState(await SharedPreferences.getInstance())..eggs=1..tier=1..hits=6..particles=false;
    tester.view.physicalSize=const Size(1000,500);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:EggScreen(s:state,play:(_){},random:HighRandom())));
    await tester.tap(find.byKey(const ValueKey('ritual-egg')));await tester.pump();
    await tester.pump(const Duration(milliseconds:280));await tester.pump(const Duration(milliseconds:400));
    await tester.pump(const Duration(milliseconds:120));await tester.pump(const Duration(milliseconds:400));
    final image=tester.widget<Image>(find.byKey(const ValueKey('reward-pet')));
    expect((image.image as AssetImage).assetName,'assets/pets/reward/ember_wisp.png');
    final size=tester.getSize(find.byKey(const ValueKey('reward-pet')));
    expect(size.width,size.height);expect(size.height,closeTo(500*.82,.01));expect(image.fit,BoxFit.contain);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
}
