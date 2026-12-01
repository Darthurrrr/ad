import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ZeroRandom implements Random {
  @override int nextInt(int max)=>0;
  @override bool nextBool()=>false;
  @override double nextDouble()=>0;
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState state;
  setUp(() async {SharedPreferences.setMockInitialValues({});state=ValleyState(await SharedPreferences.getInstance());state.particles=false;});
  Future<void> open(WidgetTester tester,String id) async {
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:GameScreen(state:state,game:games.firstWhere((g)=>g.id==id),play:(_){},random:ZeroRandom())));
    await tester.tap(find.text('Начать'));await tester.pump();
  }
  testWidgets('shade game has one odd tile and saves a completed result', (tester) async {
    await open(tester,'shade');
    for(var round=0;round<10;round++) {
      final colors=<Color>[];
      for(var i=0;i<16;i++) {
        final tile=tester.widget<InkWell>(find.byKey(ValueKey('shade-$i')));
        final container=tile.child! as AnimatedContainer;
        final decoration=container.decoration! as BoxDecoration;
        colors.add((decoration.gradient! as LinearGradient).colors.first);
      }
      final odd=colors.indexWhere((c)=>colors.where((other)=>other==c).length==1);
      expect(odd,greaterThanOrEqualTo(0));
      await tester.tap(find.byKey(ValueKey('shade-$odd')));await tester.pump();
      await tester.pump(const Duration(milliseconds:600));
    }
    expect(find.text('100%'),findsOneWidget);
    expect(state.gamesPlayed,1);
    expect(state.history.first['title'],'Найди отличающийся оттенок');
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('four crystals replay errors, grow the route and save result', (tester) async {
    await open(tester,'crystal');
    for(var i=0;i<4;i++) {expect(find.byKey(ValueKey('crystal-$i')),findsOneWidget);}
    expect(find.byKey(const ValueKey('crystal-4')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('crystal-0')),warnIfMissed:false);await tester.pump();
    expect(find.text('Введено: 0'),findsNothing); // input blocked during playback
    Future<void> showSequence(int steps) async {
      for(var i=0;i<steps;i++){await tester.pump(const Duration(milliseconds:600));await tester.pump(const Duration(milliseconds:300));}
    }
    for(var stage=1;stage<=6;stage++) {
      await showSequence(stage);
      expect(find.text('Шагов: $stage'),findsOneWidget);
      if(stage==2){
        await tester.tap(find.byKey(const ValueKey('crystal-1')));await tester.pump();
        expect(find.text('Не совпало. Посмотри маршрут ещё раз.'),findsOneWidget);
        await tester.pump(const Duration(milliseconds:850));
        await showSequence(stage);
      }
      for(var i=0;i<stage;i++){
        await tester.tap(find.byKey(const ValueKey('crystal-0')));await tester.pump();
        if(i<stage-1) await tester.pump(const Duration(milliseconds:250));
      }
      await tester.pump(const Duration(milliseconds:750));
    }
    expect(state.gamesPlayed,1);
    expect(state.history.first['title'],'Кристальный маршрут');
    expect(state.history.first['errors'],1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
