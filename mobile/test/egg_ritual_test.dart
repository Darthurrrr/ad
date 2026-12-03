import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    await tester.pumpWidget(MaterialApp(home:EggScreen(s:state,play:(_){},random:ZeroRandom())));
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
    expect(find.text('★★★★★'),findsOneWidget);expect(find.text('Стелла'),findsOneWidget);
    expect(find.textContaining('Следующее яйцо'),findsNothing);expect(state.summonRemaining,4);
    await tester.tapAt(const Offset(15,250));await tester.pump();
    expect(find.byKey(const ValueKey('ritual-egg')),findsOneWidget);
    expect(state.summonRemaining,4);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
