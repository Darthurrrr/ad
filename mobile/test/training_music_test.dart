import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/training_music_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState state;
  final events=<bool>[];
  setUp(() async {SharedPreferences.setMockInitialValues({});state=ValleyState(await SharedPreferences.getInstance())..particles=false;events.clear();});
  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:TrainingMusicScope(onTrainingChanged:events.add,child:GameScreen(state:state,game:games.firstWhere((g)=>g.id=='schulte'),play:(_){}))));
    await tester.pump();
  }
  testWidgets('lowers on start and restores after game finishes', (tester) async {
    await show(tester);expect(events,isEmpty);
    await tester.tap(find.text('Начать'));await tester.pump();expect(events,[true]);
    for(var i=1;i<=25;i++){await tester.tap(find.text('$i'));await tester.pump();}
    expect(events,[true,false]);expect(state.gamesPlayed,1);
    await tester.pumpWidget(const SizedBox.shrink());expect(events,[true,false]);
  });
  testWidgets('leaving an unfinished game restores volume', (tester) async {
    await show(tester);await tester.tap(find.text('Начать'));await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());expect(events,[true,false]);
  });
  testWidgets('background interruption restores non-training volume before resume', (tester) async {
    await show(tester);await tester.tap(find.text('Начать'));await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await tester.pump();
    expect(events,[true,false]);expect(find.text('Начать'),findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());expect(events,[true,false]);
  });
}
