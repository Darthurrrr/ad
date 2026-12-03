import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/feature_scenes.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState state;
  setUp(() async {SharedPreferences.setMockInitialValues({});state=ValleyState(await SharedPreferences.getInstance())..particles=false;});
  void landscape(WidgetTester tester){
    tester.view.physicalSize=const Size(720,360);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  }
  testWidgets('summon asks before buying an egg and opens the ritual', (tester) async {
    landscape(tester);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:SummonScreen(state:state,play:(_){})));await tester.pump();
    expect(find.byKey(const ValueKey('summon-buy')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('summon-open')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(state.gems,60);expect(state.eggs,0);expect(find.text('Пробудить духов?'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('summon-confirm-purchase')));await tester.pump();await tester.pump(const Duration(milliseconds:400));await tester.pump(const Duration(milliseconds:400));
    expect(state.gems,0);expect(state.eggs,1);expect(state.summonRemaining,1);expect(find.byType(EggScreen),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('festival shows cycle progress and awards once', (tester) async {
    landscape(tester);var openGames=0;
    final now=DateTime(2026,11,4,12);
    state.history=List.generate(3,(i)=>{'time':DateTime(2026,11,2+i).toIso8601String()});
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:FestivalScreen(state:state,play:(_){},onGames:(){openGames++;},now:()=>now)));await tester.pump();
    expect(find.text('Лунные искры · 3 / 3'),findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('festival-claim')));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('festival-claim')));await tester.pump();
    expect(state.gems,80);expect(find.text('Награда получена'),findsOneWidget);
    expect(find.byKey(const ValueKey('festival-claim')),findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('festival-games')));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('festival-games')));await tester.pump();expect(openGames,1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('events can be switched without leaving the screen', (tester) async {
    landscape(tester);
    final now=DateTime(2026,11,4,12);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:FestivalScreen(state:state,play:(_){},onGames:(){},now:()=>now)));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('event-weekly')));await tester.pump();
    expect(find.textContaining('Тренировки ·'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('event-festival')));await tester.pump();
    expect(find.textContaining('Лунные искры ·'),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('small landscape and enlarged text can scroll the scenes', (tester) async {
    landscape(tester);
    for(final scene in [SummonScreen(state:state,play:(_){}),FestivalScreen(state:state,play:(_){},onGames:(){},now:()=>DateTime(2026,11,20))]){
      await tester.pumpWidget(MaterialApp(theme:valleyTheme(),builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:const TextScaler.linear(1.3)),child:child!),home:scene));
      await tester.pump();
      final button=scene is SummonScreen ? find.byKey(const ValueKey('summon-open')) : find.byKey(const ValueKey('festival-games'));
      await tester.ensureVisible(button);await tester.pump();
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
  testWidgets('event navigation from home opens scene then training selection', (tester) async {
    landscape(tester);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),navigatorObservers:[homeRouteObserver],home:Home(s:state,play:(_){})));await tester.pump();
    final entry=find.byWidgetPredicate((w)=>w is SidebarButton && w.label=='События');
    await tester.tap(entry);await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(FestivalScreen),findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('festival-games')));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('festival-games')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.text('Выбери тренировку. Правила появятся перед началом.'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('scene artwork uses the real current egg and selected pet', (tester) async {
    landscape(tester);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:SummonScreen(state:state,play:(_){})));await tester.pump();
    expect(find.byKey(const ValueKey('banner-classic')),findsOneWidget);
    expect(find.byKey(const ValueKey('banner-fenrir')),findsOneWidget);
    expect(find.byKey(const ValueKey('banner-special')),findsOneWidget);
    state.activePet='cloud_fox';state.progress['cloud_fox']={'level':1,'xp':0,'stage':0};state.update();
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:FestivalScreen(state:state,play:(_){},onGames:(){},now:()=>DateTime(2026,11,4))));await tester.pump();
    expect(tester.widget<FeatureScene>(find.byType(FeatureScene)).heroAsset,'assets/pets/cloud_fox_form1.png');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
