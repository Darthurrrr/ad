import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/checkin_event_screen.dart';
import 'package:lunar_valley/feature_scenes.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  void landscape(WidgetTester tester){
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  }
  testWidgets('daily login is an event and claims the existing rewards once', (tester) async {
    landscape(tester);var now=DateTime(2026,3,1,12);
    final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs)..particles=false;
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:FestivalScreen(state:s,play:(_){},onGames:(){},now:()=>now)));await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('event-checkin')));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('event-checkin')));await tester.pump();
    expect(find.byType(CheckinEventScreen),findsOneWidget);expect(find.byKey(const ValueKey('checkin-nova')),findsOneWidget);
    expect(find.byWidgetPredicate((w)=>w is Image && w.image is AssetImage && (w.image as AssetImage).assetName=='assets/backgrounds/quest_moon_valley.png'),findsOneWidget);
    for(var day=1;day<=7;day++) {expect(find.byKey(ValueKey('checkin-day-$day')),findsOneWidget);}
    expect(find.byKey(const ValueKey('checkin-available-1')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('checkin-day-2')));await tester.pump();expect(s.coins,120);expect(s.gems,60);
    await tester.tap(find.byKey(const ValueKey('checkin-day-1')));await tester.pump();
    expect(s.gems,65);expect(s.checkinDay,1);expect(find.byKey(const ValueKey('checkin-claimed-1')),findsOneWidget);
    expect(find.byKey(const ValueKey('checkin-available-1')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('checkin-day-1')));await tester.pump();expect(s.gems,65);
    now=DateTime(2026,3,2,12);await tester.pump(const Duration(seconds:30));
    expect(find.byKey(const ValueKey('checkin-available-2')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('checkin-day-2')));await tester.pump();expect(s.coins,220);expect(s.checkinDay,2);
    now=DateTime(2026,3,4,12);await tester.pump(const Duration(seconds:30));
    expect(find.byKey(const ValueKey('checkin-available-1')),findsOneWidget);
    expect(find.byKey(const ValueKey('checkin-claimed-1')),findsNothing);
    await Future<void>.delayed(Duration.zero);final restored=ValleyState(prefs)..load();expect(restored.checkinDay,2);expect(restored.coins,220);
    await tester.tap(find.byKey(const ValueKey('event-weekly')));await tester.pump();
    expect(find.byType(CheckinEventScreen),findsNothing);expect(find.textContaining('Тренировки ·'),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('seventh day awards an unowned epic, then shows claimed state', (tester) async {
    landscape(tester);final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs)..particles=false;
    for(var day=1;day<=6;day++) {expect(s.claimCheckin(DateTime(2026,4,day)),isTrue);}
    final remaining=pets.firstWhere((p)=>p.rarity=='epic' && p.summonable && !s.owned.contains(p.id));
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:CheckinEventScreen(state:s,now:DateTime(2026,4,7),play:(_){},onSelectEvent:(_){})));await tester.pump();
    expect(find.byKey(const ValueKey('checkin-available-7')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('checkin-day-7')));await tester.pump();
    expect(s.owned,contains(remaining.id));expect(s.checkinDay,7);expect(s.claimCheckin(DateTime(2026,4,7)),isFalse);
    // This screen normally receives changes through FestivalScreen's AnimatedBuilder.
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:CheckinEventScreen(state:s,now:DateTime(2026,4,7),play:(_){},onSelectEvent:(_){})));await tester.pump();
    expect(find.byKey(const ValueKey('checkin-claimed-7')),findsOneWidget);expect(find.byKey(const ValueKey('checkin-available-7')),findsNothing);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('seventh day shows diamond fallback when all epics are owned', (tester) async {
    landscape(tester);final s=ValleyState(await SharedPreferences.getInstance())..particles=false;
    s.owned.addAll(pets.where((p)=>p.rarity=='epic' && p.summonable && !s.owned.contains(p.id)).map((p)=>p.id));
    for(var day=1;day<=6;day++) {s.claimCheckin(DateTime(2026,5,day));}
    final before=s.gems;
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:CheckinEventScreen(state:s,now:DateTime(2026,5,7),play:(_){},onSelectEvent:(_){})));await tester.pump();
    expect(find.text('20 ♦'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('checkin-day-7')));await tester.pump();
    expect(s.gems,before+20);expect(s.checkinDay,7);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });

}
