import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/prologue_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  void reachEgg(ValleyState s) {reachName(s);expect(s.enterPrologueName('  Луна  '),isTrue);for(var i=0;i<4;i++) {s.advancePrologue();}}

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
    state.advancePrologue();state.advancePrologue();state.advancePrologue();
    state=reload();expect(state.prologueComplete,isTrue);expect(state.name,'Луна');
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
    for(var i=0;i<4;i++) {await tester.tap(find.byKey(const ValueKey('prologue-next')));await tester.pump(const Duration(milliseconds:250));}
    expect(state.prologueStep,10);
    await tester.tap(find.byKey(const ValueKey('ritual-egg')));await tester.pump();expect(state.hits,0);
    for(var i=0;i<5;i++) {await tester.drag(find.byKey(const ValueKey('ritual-egg')),const Offset(80,0));await tester.pump(const Duration(milliseconds:250));}
    await tester.pump(const Duration(seconds:1));expect(state.prologueStep,11);
    await tester.tap(find.byKey(const ValueKey('hatch-continue')));await tester.pump();expect(state.prologueStep,12);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
