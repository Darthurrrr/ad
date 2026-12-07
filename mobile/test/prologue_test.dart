import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/parallax_background.dart';
import 'package:lunar_valley/prologue_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNovaDialogueAudio implements NovaDialogueAudio {
  final events=<String>[];
  bool _playing=false,_paused=false;
  @override bool get playing=>_playing;
  @override bool get paused=>_paused;
  @override Future<void> play(int step) async {events.add('play:$step');_playing=true;_paused=false;}
  @override Future<void> stop() async {events.add('stop');_playing=false;_paused=false;}
  @override Future<void> pause() async {events.add('pause');_playing=false;_paused=true;}
  @override Future<void> resume() async {events.add('resume');_playing=true;_paused=false;}
  @override Future<void> dispose() async {events.add('dispose');_playing=false;_paused=false;}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late ValleyState state;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs=await SharedPreferences.getInstance();
    state=ValleyState(prefs)..load();
  });
  ValleyState reload()=>ValleyState(prefs)..load();
  void reachName(ValleyState s) {s.startPrologue();s.finishWake();for(var i=0;i<4;i++) {s.advancePrologue();}}
  void reachEgg(ValleyState s) {reachName(s);expect(s.enterPrologueName('  Луна  '),isTrue);for(var i=0;i<2;i++) {s.advancePrologue();}}

  test('new profile persists name, cracks, hatch and continuation in one save', () {
    reachEgg(state);
    expect(state.name,'Луна');expect(state.prologueStep,10);expect(state.eggs,1);
    expect(state.owned, isNot(contains('shadow_cat')));
    expect(state.classicHatches,0);expect(state.eventHatches,0);
    state.hitStarterEgg();state.hitStarterEgg();
    state=reload();expect(state.prologueStep,10);expect(state.hits,2);expect(state.owned,isNot(contains('shadow_cat')));
    HatchResult? result;
    for(var i=2;i<eggActions[0];i++) {result=state.hitStarterEgg();}
    expect(result!.pet.id,'shadow_cat');expect(result!.isNew,isTrue);
    expect(state.eggs,0);expect(state.owned.where((id)=>id=='shadow_cat').length,1);
    state=reload();expect(state.prologueStep,11);expect(state.owned,contains('shadow_cat'));
    expect(state.hitStarterEgg(),isNull);expect(state.classicHatches,0);expect(state.eventHatches,0);
    state.advancePrologue();state.advancePrologue();state.advancePrologue();state.advancePrologue();
    state=reload();expect(state.prologueComplete,isTrue);expect(state.name,'Луна');
  });
  test('old in-progress dialogue resumes without duplicating the starter egg', () async {
    for(final oldStep in [8,9,10,11,12,13]) {
      final hasPet=oldStep>=11;
      await prefs.setString(ValleyState.key,jsonEncode({
        'prologueStarted':true,'prologueComplete':false,'prologueStep':oldStep,
        'profileRegistered':true,'name':'Луна','journeyRewardBaseline':0,
        'owned':hasPet?['shadow_cat']:[], 'progress':hasPet?{'shadow_cat':{'level':1,'xp':0,'stage':0}}:{},
        'eggs':oldStep==10?1:0,'hits':oldStep==10?3:0,
      }));
      var s=reload();expect(s.prologueStep,oldStep==8 || oldStep==9?7:oldStep);
      if(oldStep==8 || oldStep==9) {s.advancePrologue();expect(s.eggs,1);expect(s.prologueStep,10);}
      if(oldStep==10) {expect(s.eggs,1);expect(s.hits,3);}
      if(hasPet) {expect(s.owned.where((id)=>id=='shadow_cat').length,1);expect(s.eggs,0);}
      s.update();s=reload();expect(s.prologueStep,oldStep==8 || oldStep==9?10:oldStep);
    }
  });
  test('completed earlier prologues stay completed', () async {
    await prefs.setString(ValleyState.key,jsonEncode({'prologueStarted':true,'prologueComplete':true,'profileRegistered':true,'prologueStep':13,'owned':['shadow_cat']}));
    final s=reload();expect(s.prologueComplete,isTrue);expect(s.prologueStep,13);
    expect(s.owned,contains('shadow_cat'));
  });
  test('registration cannot skip name and is resumable', () {
    reachName(state);expect(state.enterPrologueName('  '),isFalse);expect(state.prologueStep,5);
    state=reload();expect(state.prologueStep,5);expect(state.enterPrologueName('Ира'),isTrue);
    state=reload();expect(state.prologueStep,6);expect(state.profileRegistered,isTrue);expect(state.prologueComplete,isFalse);
  });
  test('previous registered and unregistered profiles keep their progress', () async {
    for(final registered in [true,false]) {
      await prefs.setString(ValleyState.key,jsonEncode({'profileRegistered':registered,'owned':['shadow_cat','moss_turtle'], 'progress':{'shadow_cat':{'level':9,'xp':3,'stage':1}},'eggs':3,'tier':1,'hits':2,'name':'Друг'}));
      final s=reload();s.startPrologue();
      expect(s.owned,['shadow_cat','moss_turtle']);expect(s.petData('shadow_cat')['level'],9);
      expect(s.eggs,3);expect(s.tier,1);expect(s.hits,2);expect(s.name,'Друг');
      expect(registered ? s.prologueComplete : s.legacyRegistration,isTrue);
      s.update();final again=reload();expect(again.legacyRegistration,!registered);
    }
  });
  test('a save made during loading still starts a new profile correctly', () {
    state.recordDailyLogin(DateTime(2026,1,1));state=reload();state.startPrologue();
    expect(state.owned,isNot(contains('shadow_cat')));expect(reload().owned,isEmpty);
  });
  testWidgets('dialogue voices follow the current page, replay and pause', (tester) async {
    tester.view.physicalSize=const Size(900,450);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final voice=FakeNovaDialogueAudio();state.particles=false;state.startPrologue();state.finishWake();
    await tester.pumpWidget(MaterialApp(home:PrologueScreen(state:state,play:(_){},dialogueAudio:voice)));
    await tester.pump();await tester.pump();expect(voice.events,contains('play:1'));
    state.update();await tester.pump();expect(voice.events.where((e)=>e=='play:1').length,1);
    await tester.tap(find.byKey(const ValueKey('prologue-next')));await tester.pump();await tester.pump();
    expect(voice.events,contains('play:2'));
    await tester.tap(find.byKey(const ValueKey('nova-replay')));await tester.pump();await tester.pump();
    expect(voice.events.where((e)=>e=='play:2').length,2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await tester.pump();await tester.pump();expect(voice.events,contains('pause'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pump();await tester.pump();expect(voice.events,contains('resume'));
    state.prologueStep=10;state.eggs=1;state.update();await tester.pump();await tester.pump();expect(voice.playing,isFalse);
    for(final step in [12,13,14]) {state.prologueStep=step;state.update();await tester.pump();await tester.pump();expect(voice.events,contains('play:$step'));}
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();expect(voice.events,contains('dispose'));
  });
  testWidgets('wake panorama uses the motion preference without changing Nova', (tester) async {
    tester.view.physicalSize=const Size(900,450);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:WakeScene(sound:false,particles:false,backgroundMotion:false,onFinished:(){})));
    await tester.pump();
    final scene=tester.widget<ParallaxBackground>(find.byKey(const ValueKey('wake-background')));
    expect(scene.asset,'assets/backgrounds/prologue_world.png');expect(scene.enabled,false);
    expect(find.byKey(const ValueKey('home-background-art')),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Nova remains visible in the panorama before dialogue', (tester) async {
    tester.view.physicalSize=const Size(900,450);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:WakeScene(sound:false,particles:false,onFinished:(){})));
    await tester.pump(const Duration(seconds:1));await tester.pump(const Duration(seconds:15));
    final nova=find.image(const AssetImage('assets/ui/nova/nova_large.png'));
    expect(nova,findsOneWidget);
    for(final opacity in tester.widgetList<Opacity>(find.ancestor(of:nova,matching:find.byType(Opacity)))) {expect(opacity.opacity,greaterThan(0));}
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('name entry and tutorial egg respond to real input', (tester) async {
    tester.view.physicalSize=const Size(900,450);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    state.sound=false;state.particles=false;reachName(state);
    await tester.pumpWidget(MaterialApp(home:PrologueScreen(state:state,play:(_){})));
    await tester.pump();await tester.tap(find.byKey(const ValueKey('prologue-next')));await tester.pump();
    expect(state.prologueStep,5);expect(find.text('Введи имя, чтобы продолжить'),findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('prologue-name')),'Луна');
    await tester.tap(find.byKey(const ValueKey('prologue-next')));await tester.pump();
    expect(state.prologueStep,6);expect(find.textContaining('Луна'),findsOneWidget);
    for(var i=0;i<2;i++) {await tester.tap(find.byKey(const ValueKey('prologue-next')));await tester.pump(const Duration(milliseconds:250));}
    expect(state.prologueStep,10);
    await tester.tap(find.byKey(const ValueKey('ritual-egg')));await tester.pump();expect(state.hits,0);
    for(var i=0;i<5;i++) {await tester.drag(find.byKey(const ValueKey('ritual-egg')),const Offset(80,0));await tester.pump(const Duration(milliseconds:250));}
    await tester.pump(const Duration(seconds:1));expect(state.prologueStep,11);
    await tester.tap(find.byKey(const ValueKey('hatch-continue')));await tester.pump();expect(state.prologueStep,12);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
