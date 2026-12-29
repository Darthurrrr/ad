import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/parallax_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState state;
  setUp(() async {SharedPreferences.setMockInitialValues({});state=ValleyState(await SharedPreferences.getInstance());});
  Future<void> showGame(WidgetTester tester, String id) async {
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final game=games.firstWhere((g)=>g.id==id);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:GameScreen(state:state,game:game,play:(_){})));
    await tester.pump();
  }
  testWidgets('training panel has the prepared background and honours the preference', (tester) async {
    state.backgroundMotion=false;await showGame(tester,'wind');
    final bg=tester.widget<ParallaxBackground>(find.byKey(const ValueKey('training-stage-background')));
    expect(bg.asset,'assets/backgrounds/training_stage.png');expect(bg.enabled,false);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Начать')).onPressed,isNotNull);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('old wind deadline cannot penalize the next round', (tester) async {
    await showGame(tester,'wind');
    await tester.tap(find.text('Начать'));await tester.pump();
    await tester.drag(find.byKey(const ValueKey('wind-pad')),const Offset(80,0));await tester.pump();
    await tester.pump(const Duration(milliseconds:600));
    expect(find.text('2 / 12'),findsOneWidget);
    await tester.pump(const Duration(milliseconds:1250));
    expect(find.text('Время вышло. Попробуй ещё раз.'),findsNothing);
    expect(find.text('2 / 12'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('sound is required to start the listening game', (tester) async {
    state.sound=false;
    await showGame(tester,'echo');
    final start=tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Начать'));
    expect(start.onPressed,isNull);
    await tester.tap(find.text('Включить звук для этой игры'));await tester.pump();
    expect(state.sound,true);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Начать')).onPressed,isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for(final size in [const Size(720,360),const Size(900,420)]) {
    for(final id in ['wind','fireflies','crystal','star_piano']) {
      testWidgets('$id stage fits ${size.width}x${size.height} and starts', (tester) async {
        tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
        addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
        state.particles=false;state.backgroundMotion=false;
        await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:GameScreen(state:state,game:games.firstWhere((g)=>g.id==id),play:(_){})));
        expect(find.byKey(const ValueKey('training-stage-frame')),findsOneWidget);
        expect(tester.takeException(),isNull);
        await tester.ensureVisible(find.text('Начать'));await tester.tap(find.text('Начать'));await tester.pump();
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
  for(final game in games){
    testWidgets('${game.id} opens at landscape phone size without layout errors',(tester) async {
      await showGame(tester,game.id);
      await tester.tap(find.text('Начать'));await tester.pump();
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
