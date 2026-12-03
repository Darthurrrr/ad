import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/home_hud.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/feature_scenes.dart';
import 'package:lunar_valley/journey_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState state;
  setUp(() async {SharedPreferences.setMockInitialValues({});state=ValleyState(await SharedPreferences.getInstance())..particles=false;});
  Future<void> showHome(WidgetTester tester,{Size size=const Size(900,420)}) async {
    tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),navigatorObservers:[homeRouteObserver],home:Home(s:state,play:(_){})));await tester.pump();
  }
  testWidgets('profile, balances and progress use live values, not the asset example', (tester) async {
    state.name='Мира';state.playerLevel=7;state.playerXp=45;state.coins=831;state.gems=69;state.gamesPlayed=8;state.lastAccuracy=93;
    await showHome(tester);
    expect(find.text('Мира'),findsOneWidget);expect(find.text('Ур. 7'),findsOneWidget);
    expect(find.text('45 / 275 XP'),findsOneWidget);expect(find.text('831'),findsOneWidget);expect(find.text('69'),findsOneWidget);
    expect(find.text('8 игр · 93%'),findsOneWidget);expect(find.text('Артур'),findsNothing);
    state.coins=999;state.gems=12;state.gamesPlayed=9;state.lastAccuracy=87;state.update();await tester.pump();
    expect(find.text('999'),findsOneWidget);expect(find.text('12'),findsOneWidget);expect(find.text('9 игр · 87%'),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('new summon art remains a working entrance and settings retain tooltip', (tester) async {
    await showHome(tester);
    expect(find.byTooltip('Настройки'),findsOneWidget);
    await tester.tap(find.byType(HomeSummonBanner));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(SummonScreen),findsOneWidget);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('compact landscape lays out the supplied controls', (tester) async {
    await showHome(tester,size:const Size(720,360));
    expect(find.byType(HomeProfile),findsOneWidget);expect(find.byType(HomeProgress),findsOneWidget);
    expect(find.byType(SidebarButton),findsNWidgets(4));expect(find.text('Путь'),findsNothing);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('start opens the journey instead of the games list', (tester) async {
    await showHome(tester);
    await tester.tap(find.byKey(const ValueKey('home-start')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(JourneyScreen),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('weekly promotional banner shows the correct featured character', (tester) async {
    await tester.pumpWidget(MaterialApp(home:HomeSummonBanner(featured:'stella',width:200,onTap:(){})));
    expect(find.byWidgetPredicate((w)=>w is Image && w.image is AssetImage && (w.image as AssetImage).assetName=='assets/ui/home/event_banner.png'),findsOneWidget);
    await tester.pumpWidget(MaterialApp(home:HomeSummonBanner(featured:'fenrir',width:200,onTap:(){})));
    expect(find.byWidgetPredicate((w)=>w is Image && w.image is AssetImage && (w.image as AssetImage).assetName=='assets/backgrounds/fenrir_banner.jpg'),findsOneWidget);
    expect(find.text('Событие · Фенрир'),findsOneWidget);await tester.pumpWidget(const SizedBox.shrink());
  });
}
