import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/effects.dart';
import 'package:lunar_valley/evolution_screen.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('underwater pet gets bubbles and selected older form can be restored', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s=ValleyState(await SharedPreferences.getInstance())..owned.add('daffnia')..activePet='daffnia';
    s.progress['daffnia']={'level':99,'xp':0,'stage':2};
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(navigatorObservers:[homeRouteObserver],home:Home(s:s,play:(_){})));await tester.pump();
    expect(find.byType(BubbleField),findsOneWidget);expect(find.byType(FloatingJelly),findsOneWidget);
    expect((tester.widget<Image>(find.byKey(const ValueKey('home-background-art'))).image as AssetImage).assetName,'assets/backgrounds/underwater.png');
    await tester.pumpWidget(MaterialApp(home:EvolutionScreen(state:s,play:(_){})));await tester.pump();
    await tester.tap(find.byTooltip('Предыдущая форма'));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('choose-appearance')));await tester.pump();
    expect(s.stage,1);expect(s.unlockedStage,2);expect(s.nextEvolutionLevel,isNull);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
}
