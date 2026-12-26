import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/star_piano.dart';
import 'package:lunar_valley/training_music_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    await tester.pumpWidget(MaterialApp(home:TrainingMusicScope(onTrainingChanged:(_){},onPianoChanged:music.add,child:StarPianoScreen(state:state,random:Random(1),audio:audio))));
    await tester.tap(find.text('Начать'));await tester.pump();
  }
  Offset point(WidgetTester tester,double lane){final f=find.byKey(const ValueKey('star-piano-field'));return tester.getTopLeft(f)+pianoPath(tester.getSize(f),lane,1);}
  test('chart uses five vertical lanes and separates long notes from following notes',(){
    final size=const Size(800,300);
    expect(pianoPath(size,0,0).dx,pianoPath(size,0,1).dx);
    expect(pianoPath(size,4,0).dx,pianoPath(size,4,1).dx);
    expect(pianoPath(size,2,1).dy,pianoPath(size,0,1).dy);
    expect(pianoInTarget(size,0,Offset(size.width*.14,size.height*.96)),isTrue);
    expect(pianoInTarget(size,0,Offset(size.width*.50,size.height*.96)),isFalse);
    for(var i=0;i<pianoChart.length-1;i++) {
      expect(pianoChart[i+1].time-pianoChart[i].time,greaterThanOrEqualTo(pianoChart[i].isLong?pianoHold:.5));
    }
  });
  testWidgets('early tap is ignored, a note at the arc plays',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);await tester.pump(const Duration(seconds:1));
    await tester.tapAt(point(tester,0));await tester.pump();expect(audio.calls.where((x)=>x.startsWith('note:')),isEmpty);
    await tester.pump(const Duration(milliseconds:1800));await tester.tapAt(point(tester,0));await tester.pump();
    expect(audio.calls,contains('note:0'));expect(find.text('✦ 1'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());expect(music,[true,false]);expect(audio.calls.last,'dispose');
  });
  testWidgets('a long note can be held on its lane and sustains its sound',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);await tester.pump(const Duration(milliseconds:4900));
    final gesture=await tester.startGesture(point(tester,1));await tester.pump();expect(audio.calls,contains('start:3'));
    for(var i=1;i<=13;i++){await tester.pump(const Duration(milliseconds:100));await gesture.moveTo(point(tester,1));}
    await tester.pump();expect(audio.calls,contains('stop-comet'));expect(find.text('✦ 1'),findsOneWidget);
    await gesture.up();await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('early release stops the note and gives no point',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);await tester.pump(const Duration(milliseconds:4900));
    final gesture=await tester.startGesture(point(tester,1));await tester.pump();await gesture.up();await tester.pump();
    expect(audio.calls,contains('stop-comet'));expect(find.text('✦ 0'),findsOneWidget);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('misses do not end the game, completion records once',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];
    await show(tester,s,audio,music);await tester.pump(const Duration(seconds:10));
    expect(find.byKey(const ValueKey('star-piano-field')),findsOneWidget);expect(s.gamesPlayed,0);
    await tester.pump(const Duration(seconds:11));await tester.pump();
    expect(find.textContaining('Поймано: 0 / 20'),findsOneWidget);expect(s.gamesPlayed,1);expect(music,[true,false]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('muted notes and interrupted session stop without reward',(tester) async {
    final s=await makeState();final audio=FakePianoAudio();final music=<bool>[];s.sound=false;
    await show(tester,s,audio,music);await tester.pump(const Duration(milliseconds:2800));
    await tester.tapAt(point(tester,0));await tester.pump();expect(audio.calls.where((c)=>c.startsWith('note:')),isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await tester.pump();expect(s.gamesPlayed,0);expect(music,[true,false]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpWidget(const SizedBox.shrink());
  });
}
