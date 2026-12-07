import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/star_piano.dart';
import 'package:lunar_valley/training_music_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FixedRandom implements Random {
  @override bool nextBool()=>false;
  @override double nextDouble()=>0;
  @override int nextInt(int max)=>0;
}
class FakePianoAudio implements StarPianoAudio {
  final calls=<String>[];
  @override void note(int index)=>calls.add('note:$index');
  @override void startComet(int index)=>calls.add('start:$index');
  @override void stopComet()=>calls.add('stop-comet');
  @override void stopAll()=>calls.add('stop-all');
  @override void dispose()=>calls.add('dispose');
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  Future<ValleyState> makeState() async => ValleyState(await SharedPreferences.getInstance());
  Future<void> show(WidgetTester tester,ValleyState state,FakePianoAudio audio,List<bool> music) async {
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:TrainingMusicScope(onTrainingChanged:(_){},onPianoChanged:music.add,child:StarPianoScreen(state:state,random:FixedRandom(),audio:audio))));
    await tester.tap(find.text('Начать'));await tester.pump();
  }
  testWidgets('touching a falling star plays a note over the game music',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);expect(music,[true]);
    await tester.pump(const Duration(seconds:1));
    final field=find.byKey(const ValueKey('star-piano-field'));final size=tester.getSize(field);final top=tester.getTopLeft(field);
    await tester.tapAt(top+Offset(size.width*.1,size.height*.25));await tester.pump();
    expect(audio.calls,contains('note:0'));expect(find.text('✦ 1'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(music,[true,false]);expect(audio.calls.last,'dispose');
  });
  testWidgets('comet needs an upward trace; release stops its sustained note',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);await tester.pump(const Duration(milliseconds:4200));
    final field=find.byKey(const ValueKey('star-piano-field'));final size=tester.getSize(field);final top=tester.getTopLeft(field);
    // The first comet is green, in lane zero, born at about 3.15 seconds.
    final gesture=await tester.startGesture(top+Offset(size.width*.1,size.height*.26));
    await tester.pump();expect(audio.calls,contains('start:3'));
    await gesture.moveBy(Offset(0,-mathMin(65,size.height*.22)-2));await tester.pump();
    expect(audio.calls,contains('stop-comet'));
    expect(find.text('✦ 1'),findsOneWidget);
    await gesture.up();await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('a short comet touch releases its sound without awarding a point',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);await tester.pump(const Duration(milliseconds:4200));
    final field=find.byKey(const ValueKey('star-piano-field'));final size=tester.getSize(field);final top=tester.getTopLeft(field);
    final gesture=await tester.startGesture(top+Offset(size.width*.1,size.height*.26));
    await tester.pump();await gesture.moveBy(const Offset(0,-8));await gesture.up();await tester.pump();
    expect(audio.calls,contains('start:3'));expect(audio.calls,contains('stop-comet'));
    expect(find.text('✦ 0'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('misses do not stop a session and only one reward is recorded',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);await tester.pump(const Duration(seconds:10));
    expect(find.byKey(const ValueKey('star-piano-field')),findsOneWidget);expect(s.gamesPlayed,0);
    await tester.pump(const Duration(seconds:20));await tester.pump();
    expect(find.textContaining('Поймано: 0 / 20'),findsOneWidget);
    expect(s.gamesPlayed,1);expect(music,[true,false]);
    await tester.pump(const Duration(seconds:5));expect(s.gamesPlayed,1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('muted sound and interrupted session stop audio without reward',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    s.sound=false;await show(tester,s,audio,music);await tester.pump(const Duration(seconds:1));
    final field=find.byKey(const ValueKey('star-piano-field'));final size=tester.getSize(field);final top=tester.getTopLeft(field);
    await tester.tapAt(top+Offset(size.width*.1,size.height*.25));await tester.pump();
    expect(audio.calls.where((c)=>c.startsWith('note:')),isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await tester.pump();
    expect(s.gamesPlayed,0);expect(music,[true,false]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
double mathMin(double a,double b)=>a<b?a:b;
