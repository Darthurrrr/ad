import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/feature_scenes.dart';
import 'package:lunar_valley/journey_screen.dart';
import 'package:lunar_valley/ornate_ui.dart';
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
    expect(find.text('Мира'),findsOneWidget);expect(find.text('УРОВЕНЬ 7'),findsNothing);
    expect(find.text('45 / 275 XP'),findsOneWidget);expect(find.text('831'),findsOneWidget);expect(find.text('69'),findsOneWidget);
    expect(find.text('ТВОЙ ПРОГРЕСС'),findsNothing);expect(find.text('Артур'),findsNothing);
    state.coins=999;state.gems=12;state.gamesPlayed=9;state.lastAccuracy=87;state.update();await tester.pump();
    expect(find.text('999'),findsOneWidget);expect(find.text('12'),findsOneWidget);expect(find.text('ТВОЙ ПРОГРЕСС'),findsNothing);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('new summon art remains a working entrance and settings retain tooltip', (tester) async {
    await showHome(tester);
    expect(find.byTooltip('Настройки'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-event-entry')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(SummonScreen),findsOneWidget);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('compact landscape lays out the supplied controls', (tester) async {
    await showHome(tester,size:const Size(720,360));
    expect(find.byType(ProfileAvatarFrame),findsOneWidget);expect(find.text('ТВОЙ ПРОГРЕСС'),findsNothing);
    expect(find.byType(SidebarButton),findsNWidgets(4));expect(find.text('Путь'),findsNothing);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('events badge reflects the available login gift', (tester) async {
    state.dailyClaimed=true;await showHome(tester);
    final events=find.byWidgetPredicate((w)=>w is SidebarButton && w.label=='События');
    expect(tester.widget<SidebarButton>(events).showBadge,isTrue);
    expect(state.claimCheckin(DateTime.now()),isTrue);await tester.pump();
    expect(tester.widget<SidebarButton>(events).showBadge,isFalse);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('calendar glows only when the current streak is saved', (tester) async {
    await showHome(tester);
    expect(find.byKey(const ValueKey('streak-saved-glow')),findsNothing);
    state.recordDailyLogin(DateTime.now());await tester.pump();
    expect(find.byKey(const ValueKey('streak-saved-glow')),findsOneWidget);
    state.lastLoginDay=DateTime(2000,1,1).toIso8601String();state.update();await tester.pump();
    expect(find.byKey(const ValueKey('streak-saved-glow')),findsNothing);
    expect(find.byTooltip('Календарь'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('start opens the journey instead of the games list', (tester) async {
    await showHome(tester);
    await tester.tap(find.byKey(const ValueKey('home-start')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(JourneyScreen),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('event entrance uses the same button for every featured hero', (tester) async {
    var tapped = 0;
    for (final hero in ['stella', 'daffnia', 'leviathan']) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(
        width: 200, child: HomeSummonEventButton(hero: hero, onTap: () => tapped++),
      )))));
      final button = find.byKey(const ValueKey('summon-event-button'));
      expect(button, findsOneWidget);
      final art = tester.widget<Image>(find.byKey(const ValueKey('summon-event-art')));
      expect((art.image as AssetImage).assetName, 'assets/backgrounds/${hero}_banner.png');
      expect(art.fit, BoxFit.cover);
      await tester.tap(button);
    }
    expect(tapped, 3);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
