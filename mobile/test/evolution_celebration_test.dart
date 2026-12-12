import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/evolution_screen.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ValleyState> state() async {
    final s=ValleyState(await SharedPreferences.getInstance());
    s.progress['shadow_cat']={'level':10,'xp':0,'stage':0};
    s.inventory['evolutionStone']=2;
    s.backgroundMotion=false;
    return s;
  }

  testWidgets('successful evolutions use stage-specific cues and a temporary light', (tester) async {
    tester.view.physicalSize=const Size(1000,600);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final s=await state();final sounds=<String>[];
    await tester.pumpWidget(MaterialApp(home:EvolutionScreen(state:s,play:sounds.add)));
    expect(find.byKey(const ValueKey('evolution-celebration')),findsNothing);
    expect(find.byKey(const ValueKey('evolution-celebration-back')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('evolve-action')));await tester.pump();
    expect(s.stage,1);expect(s.inventory['evolutionStone'],1);
    expect(sounds,['evolution_stage1']);
    expect(find.byKey(const ValueKey('shadow_cat-1')),findsOneWidget);
    expect(find.byKey(const ValueKey('evolution-celebration')),findsOneWidget);
    expect(find.byKey(const ValueKey('evolution-celebration-back')),findsOneWidget);
    await tester.pump(const Duration(milliseconds:800));
    await tester.tap(find.byKey(const ValueKey('evolve-action')));await tester.pump();
    expect(s.stage,2);expect(s.inventory['evolutionStone'],0);
    expect(sounds,['evolution_stage1','evolution_stage2']);
    expect(find.byKey(const ValueKey('shadow_cat-2')),findsOneWidget);
    await tester.pump(const Duration(milliseconds:2300));
    expect(find.byKey(const ValueKey('evolution-celebration')),findsNothing);
    expect(find.byKey(const ValueKey('evolution-celebration-back')),findsNothing);
    expect(find.byKey(const ValueKey('evolve-action')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('disabled particles and sound skip the celebration and audio', (tester) async {
    tester.view.physicalSize=const Size(1000,600);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final s=(await state())..particles=false..sound=false;final sounds=<String>[];
    await tester.pumpWidget(MaterialApp(home:EvolutionScreen(state:s,play:sounds.add)));
    await tester.tap(find.byKey(const ValueKey('evolve-action')));await tester.pump();
    expect(s.stage,1);expect(sounds,isEmpty);
    expect(find.byKey(const ValueKey('evolution-celebration')),findsNothing);
    expect(find.byKey(const ValueKey('evolution-celebration-back')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reduced motion skips the light, but preserves the sound', (tester) async {
    tester.view.physicalSize=const Size(1000,600);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final s=await state();final sounds=<String>[];
    await tester.pumpWidget(MaterialApp(home:MediaQuery(data:const MediaQueryData(size:Size(1000,600),disableAnimations:true),child:EvolutionScreen(state:s,play:sounds.add))));
    await tester.tap(find.byKey(const ValueKey('evolve-action')));await tester.pump();
    expect(s.stage,1);expect(sounds,['evolution_stage1']);
    expect(find.byKey(const ValueKey('evolution-celebration')),findsNothing);
    expect(find.byKey(const ValueKey('evolution-celebration-back')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('unavailable evolution neither spends a stone nor plays effects', (tester) async {
    tester.view.physicalSize=const Size(1000,600);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final s=await state();s.progress['shadow_cat']={'level':4,'xp':0,'stage':0};final sounds=<String>[];
    await tester.pumpWidget(MaterialApp(home:EvolutionScreen(state:s,play:sounds.add)));
    await tester.tap(find.byKey(const ValueKey('evolve-action')));await tester.pump();
    expect(s.stage,0);expect(s.inventory['evolutionStone'],2);expect(sounds,isEmpty);
    expect(find.byKey(const ValueKey('evolution-celebration')),findsNothing);
    expect(find.byKey(const ValueKey('evolution-celebration-back')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
