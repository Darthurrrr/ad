import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';
class Zero implements Random {
  @override int nextInt(int max)=>0;
  @override bool nextBool()=>false;
  @override double nextDouble()=>0;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  for(final id in ['fireflies','constellations']) {
    testWidgets('$id is playable as a journey node', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state=ValleyState(await SharedPreferences.getInstance())..particles=false..journeyCompleted=journeyGames.indexOf(id);
      tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(home:GameScreen(state:state,game:games.firstWhere((g)=>g.id==id),play:(_){},random:Zero(),journeyIndex:state.journeyCompleted)));
      await tester.tap(find.text('Начать'));await tester.pump();
      final total=id=='fireflies'?10:8;
      for(var i=0;i<total;i++){
        if(id=='constellations')await tester.pump(const Duration(milliseconds:1500));
        await tester.tap(find.byKey(ValueKey(id=='fireflies'?'firefly-0':'constellation-0')));await tester.pump();await tester.pump(const Duration(milliseconds:550));
      }
      expect(find.text('Опыт начислен · за прохождение узла +1 ♦'),findsOneWidget);expect(state.gems,61);
      expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
