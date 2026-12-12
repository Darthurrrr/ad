import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/journey_screen.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/parallax_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('old save is preserved and path starts without claiming old games',() async {
    final prefs=await SharedPreferences.getInstance();
    await prefs.setString(ValleyState.key,'{"name":"Вера","coins":230,"gems":42,"gamesPlayed":10,"owned":["shadow_cat"],"activePet":"shadow_cat"}');
    final state=ValleyState(prefs)..load();
    expect(state.profileRegistered,true);expect(state.name,'Вера');expect(state.gems,42);expect(state.gamesPlayed,10);expect(state.journeyCompleted,0);
  });
  test('only correct available game advances, chest and rewards are once-only and persist',() async {
    final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs);
    s.recordGame('outside',1,0,[],0);expect(s.journeyCompleted,0);expect(s.gems,60);
    s.recordGame('wrong',1,0,[],0,journeyIndex:1,gameId:journeyGames[1]);expect(s.journeyCompleted,0);
    s.recordGame('wrong game',1,0,[],0,journeyIndex:0,gameId:journeyGames[1]);expect(s.journeyCompleted,0);
    for(var i=0;i<5;i++) s.recordGame('real $i',1,0,[],0,journeyIndex:i,gameId:journeyGames[i]);
    expect(s.journeyCompleted,5);expect(s.gems,65);expect(s.claimJourneyChest(),true);expect(s.eggs,1);expect(s.claimJourneyChest(),false);
    s.recordGame('duplicate',1,0,[],0,journeyIndex:4,gameId:journeyGames[4]);expect(s.gems,65);
    await Future<void>.delayed(Duration.zero);final restored=ValleyState(prefs)..load();
    expect(restored.journeyCompleted,5);expect(restored.gems,65);expect(restored.eggs,1);expect(restored.claimJourneyChest(),false);
  });
  testWidgets('four nodes and progression between areas on landscape screen', (tester) async {
    final s=ValleyState(await SharedPreferences.getInstance())..particles=false;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:JourneyScreen(state:s,play:(_){})));await tester.pump();
    for(var i=0;i<4;i++) {expect(find.byKey(ValueKey('journey-node-$i')),findsOneWidget);expect(find.byKey(ValueKey('journey-island-$i')),findsOneWidget);}
    expect((tester.widget<Image>(find.byKey(const ValueKey('journey-island-0'))).image as AssetImage).assetName,'assets/ui/journey_crystal.png');
    expect((tester.widget<Image>(find.byKey(const ValueKey('journey-island-1'))).image as AssetImage).assetName,'assets/ui/journey_crystal_locked.png');
    expect(find.byKey(const ValueKey('journey-background')),findsOneWidget);
    final scene=tester.widget<ParallaxBackground>(find.byKey(const ValueKey('journey-background')));
    expect(scene.asset,'assets/backgrounds/journey_moonlit.png');
    expect(scene.enabled,true);
    expect(find.byKey(const ValueKey('journey-route')),findsOneWidget);
    expect(find.byKey(const ValueKey('journey-locked-1')),findsOneWidget);
    expect(find.byKey(const ValueKey('journey-locked-0')),findsNothing);
    expect(tester.widget<InkWell>(find.byKey(const ValueKey('journey-node-0'))).onTap,isNotNull);
    expect(tester.widget<InkWell>(find.byKey(const ValueKey('journey-node-1'))).onTap,isNull);
    expect(find.byKey(const ValueKey('journey-available-0')),findsOneWidget);
    expect(find.byKey(const ValueKey('journey-available-1')),findsNothing);
    s.backgroundMotion=false;s.journeyCompleted=1;s.update();await tester.pump();
    expect(tester.widget<ParallaxBackground>(find.byKey(const ValueKey('journey-background'))).enabled,false);
    expect(find.byKey(const ValueKey('journey-available-0')),findsNothing);
    expect(find.byKey(const ValueKey('journey-available-1')),findsOneWidget);
    expect(find.byKey(const ValueKey('journey-node-4')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.drag(find.byType(PageView),const Offset(-300,0));await tester.pump(const Duration(milliseconds:700));
    expect(find.byKey(const ValueKey('journey-node-0')),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    s.journeyCompleted=4;
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:JourneyScreen(state:s,play:(_){})));await tester.pump();
    for(var i=4;i<8;i++) expect(find.byKey(ValueKey('journey-node-$i')),findsOneWidget);
    await tester.tap(find.widgetWithIcon(IconButton,Icons.chevron_left));await tester.pump();await tester.pump(const Duration(milliseconds:700));
    expect(find.byKey(const ValueKey('journey-node-0')),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('finishing a real route game grants exactly one crystal', (tester) async {
    final s=ValleyState(await SharedPreferences.getInstance())..particles=false..journeyCompleted=6;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:JourneyScreen(state:s,play:(_){})));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('journey-node-6')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.text('Начать'));await tester.pump();
    for(var round=0;round<10;round++) {
      final colors=<Color>[];
      for(var i=0;i<16;i++) {
        final tile=tester.widget<InkWell>(find.byKey(ValueKey('shade-$i')));
        final decoration=(tile.child! as AnimatedContainer).decoration! as BoxDecoration;
        colors.add((decoration.gradient! as LinearGradient).colors.first);
      }
      final odd=colors.indexWhere((color)=>colors.where((other)=>other==color).length==1);
      expect(odd,greaterThanOrEqualTo(0));
      await tester.tap(find.byKey(ValueKey('shade-$odd')));await tester.pump();await tester.pump(const Duration(milliseconds:600));
    }
    expect(s.journeyCompleted,7);expect(s.gems,61);expect(s.gamesPlayed,1);
    await tester.tap(find.text('В долину'));await tester.pump();await tester.pump(const Duration(milliseconds:900));
    expect(find.byKey(const ValueKey('journey-node-7')),findsOneWidget);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
