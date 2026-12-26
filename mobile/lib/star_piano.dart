import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'model.dart';
import 'training_music_scope.dart';

/// Separate voices let notes overlap the backing track without ducking it.
abstract class StarPianoAudio {
  void note(int index);
  void startComet(int index);
  void stopComet();
  void stopAll();
  void dispose();
}
class _PianoVoice {
  final AudioPlayer player=AudioPlayer();
  Future<void> queue=Future.value();
  void enqueue(Future<void> Function() action) {
    queue=queue.then((_)=>action()).catchError((Object _) {});
  }
  void start(String asset,{bool loop=false}) => enqueue(() async {
    await player.stop();
    await player.setReleaseMode(loop?ReleaseMode.loop:ReleaseMode.stop);
    await player.play(AssetSource('audio/$asset.wav'),volume:.55,
      ctx:AudioContext(android:const AudioContextAndroid(audioFocus:AndroidAudioFocus.none)));
  });
  void stop()=>enqueue(player.stop);
  void dispose()=>enqueue(player.dispose);
}
class PlayerStarPianoAudio implements StarPianoAudio {
  final voices=List.generate(5,(_)=>_PianoVoice());
  final comet=_PianoVoice();
  int next=0;
  @override void note(int index) {voices[next++%voices.length].start('star_note_$index');}
  @override void startComet(int index) {comet.start('star_comet_$index',loop:true);}
  @override void stopComet()=>comet.stop();
  @override void stopAll(){for(final voice in voices){voice.stop();}comet.stop();}
  @override void dispose(){for(final voice in voices){voice.dispose();}comet.dispose();}
}

/// Fixed chart so each note has a predictable musical time and trajectory.
class PianoCue {
  const PianoCue(this.time,this.lane,this.pitch,{this.endLane});
  final double time; final int lane,pitch; final int? endLane;
  bool get isLong=>endLane!=null;
}
const pianoChart=<PianoCue>[
  PianoCue(2.8,0,0),PianoCue(3.5,2,2),PianoCue(4.2,4,4),PianoCue(4.9,1,3,endLane:2),
  PianoCue(6.3,3,5),PianoCue(7.0,1,2),PianoCue(7.7,4,6),PianoCue(8.4,2,4,endLane:3),
  PianoCue(9.8,0,0),PianoCue(10.5,3,3),PianoCue(11.2,1,2),PianoCue(11.9,4,5,endLane:3),
  PianoCue(13.3,2,4),PianoCue(14.0,0,1),PianoCue(14.7,3,5),PianoCue(15.4,1,3,endLane:0),
  PianoCue(16.8,4,6),PianoCue(17.5,2,4),PianoCue(18.2,1,2),PianoCue(18.9,2,5),
];

/// Geometry shared by painting and hit testing. t=1 is the luminous hit arc.
Offset pianoPath(Size size,double lane,double t) {
  final x=size.width*(.14+lane*.18);
  return Offset(x,size.height*(.06+.72*t.clamp(0.0,1.0)));
}
// Broad lane-sized targets are more forgiving on compact touchscreens.
bool pianoInTarget(Size size,double lane,Offset position) {
  final target=pianoPath(size,lane,1);
  return (position.dx-target.dx).abs()<=size.width*.085 &&
      position.dy>=size.height*.65 && position.dy<=size.height;
}
const pianoLead=2.5, pianoWindow=.42, pianoHold=1.25;

class StarPianoScreen extends StatefulWidget {
  const StarPianoScreen({super.key,required this.state,this.random,this.audio});
  final ValleyState state;
  final math.Random? random;
  final StarPianoAudio? audio;
  @override State<StarPianoScreen> createState()=>_StarPianoScreenState();
}
class _StarPianoScreenState extends State<StarPianoScreen> with SingleTickerProviderStateMixin,WidgetsBindingObserver {
  late final StarPianoAudio audio;
  late final AnimationController clock;
  final done=<int>{};
  ValueChanged<bool>? pianoMusic;
  bool started=false,finished=false;
  int correct=0,errors=0;
  int? pointer,holding;
  Offset? finger;
  double lastGood=0;
  Size? fieldSize;
  static const colors=[Color(0xff80f3b2),Color(0xff84d9ff),Color(0xffdfb0ff),Color(0xffffd274),Color(0xffffa2cb)];
  double get time=>clock.value*21.0;
  @override void initState(){
    super.initState();audio=widget.audio??PlayerStarPianoAudio();widget.state.addListener(_settingsChanged);WidgetsBinding.instance.addObserver(this);
    clock=AnimationController(vsync:this,duration:const Duration(seconds:21),animationBehavior:AnimationBehavior.preserve)..addListener(_tick);
  }
  void _settingsChanged(){if(!widget.state.sound)audio.stopAll();}
  @override void didChangeDependencies(){super.didChangeDependencies();final next=TrainingMusicScope.maybeOf(context)?.onPianoChanged;if(next!=pianoMusic && started&&!finished){pianoMusic?.call(false);next?.call(true);}pianoMusic=next;}
  @override void didChangeAppLifecycleState(AppLifecycleState state){if(state!=AppLifecycleState.resumed && started&&!finished){clock.stop();audio.stopAll();pianoMusic?.call(false);setState((){started=false;pointer=null;holding=null;});}}
  void begin(){clock.stop();audio.stopAll();pianoMusic?.call(true);setState((){started=true;finished=false;correct=0;errors=0;pointer=null;holding=null;finger=null;done.clear();});clock.forward(from:0);}
  void _tick(){
    if(!started||finished)return;
    for(var i=0;i<pianoChart.length;i++){
      if(!done.contains(i)&&holding!=i&&time>pianoChart[i].time+pianoWindow){done.add(i);errors++;}
    }
    if(holding!=null){
      final cue=pianoChart[holding!];
      if(fieldSize!=null && finger!=null && pianoInTarget(fieldSize!,cue.lane.toDouble(),finger!)) lastGood=time;
      if(time>lastGood+.30){_endHold(false);}
      else if(time>=cue.time+pianoHold){_endHold(true);}
    }
    if(time>=20.5){finish();return;}
    setState((){});
  }
  void _endHold(bool success){
    if(holding==null)return;
    done.add(holding!);if(success){correct++;}else{errors++;}
    audio.stopComet();holding=null;pointer=null;finger=null;
  }
  void finish(){
    if(finished||!started)return;
    clock.stop();if(holding!=null)_endHold(false);audio.stopAll();pianoMusic?.call(false);
    widget.state.recordGame('Звёздное пианино',correct,errors,[],(time*1000).round(),gameId:'star_piano');
    setState(()=>finished=true);
  }
  void down(PointerDownEvent e,Size size){
    if(pointer!=null)return;
    int? best;double closest=double.infinity;
    for(var i=0;i<pianoChart.length;i++){
      final c=pianoChart[i];if(done.contains(i)||(time-c.time).abs()>pianoWindow)continue;
      final delta=(time-c.time).abs();
      if(pianoInTarget(size,c.lane.toDouble(),e.localPosition) && delta<closest){best=i;closest=delta;}
    }
    if(best==null)return;
    final cue=pianoChart[best];
    if(cue.isLong){pointer=e.pointer;holding=best;finger=e.localPosition;lastGood=time;if(widget.state.sound)audio.startComet(cue.pitch);}
    else {done.add(best);correct++;if(widget.state.sound)audio.note(cue.pitch);}
    setState((){});
  }
  void move(PointerMoveEvent e,Size size){
    if(pointer!=e.pointer||holding==null)return;
    finger=e.localPosition;
    if(pianoInTarget(size,pianoChart[holding!].lane.toDouble(),finger!))lastGood=time;
  }
  void up(PointerEvent e){if(pointer!=e.pointer)return;_endHold(false);setState((){});}
  @override void dispose(){clock.dispose();if(started&&!finished)pianoMusic?.call(false);widget.state.removeListener(_settingsChanged);WidgetsBinding.instance.removeObserver(this);audio.stopAll();audio.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final accuracy=(100*correct/math.max(1,correct+errors)).round();
    return Scaffold(body:DecoratedBox(decoration:const BoxDecoration(image:DecorationImage(image:AssetImage('assets/backgrounds/star_piano_scene.png'),fit:BoxFit.cover,colorFilter:ColorFilter.mode(Color(0x440a0818),BlendMode.darken))),child:SafeArea(child:Padding(padding:const EdgeInsets.all(10),child:Column(children:[
      Row(children:[TextButton.icon(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back),label:const Text('В долину')),const Expanded(child:Text('ЗВЁЗДНОЕ ПИАНИНО',textAlign:TextAlign.center,style:TextStyle(color:ValleyColors.gold,fontSize:18,fontWeight:FontWeight.bold))),Text(started&&!finished?'✦ $correct':'')]),
      Expanded(child:!started||finished?Center(child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('♫  ✦',style:TextStyle(color:ValleyColors.gold,fontSize:48)),Text(finished?'Поймано: $correct / ${pianoChart.length} · $accuracy%':'Нажимай на дорожку, когда нота достигнет светящейся линии. Цветную ноту удерживай на месте.',textAlign:TextAlign.center),
        const SizedBox(height:8),Text(finished?'Опыт игрока и питомца начислен.':'Ноты звучат поверх музыки. Пропуски не заканчивают игру.',textAlign:TextAlign.center,style:const TextStyle(color:ValleyColors.muted)),
        const SizedBox(height:10),FilledButton(onPressed:begin,child:Text(finished?'Повторить':'Начать')),
      ]))):LayoutBuilder(builder:(context,box){final size=Size(box.maxWidth,box.maxHeight);fieldSize=size;return ClipRRect(borderRadius:BorderRadius.circular(18),child:Listener(key:const ValueKey('star-piano-field'),behavior:HitTestBehavior.opaque,onPointerDown:(e)=>down(e,size),onPointerMove:(e)=>move(e,size),onPointerUp:up,onPointerCancel:up,child:CustomPaint(painter:_PianoPainter(time,done,holding),size:Size.infinite)));})),
    ])))));
  }
}

class _PianoPainter extends CustomPainter {
  _PianoPainter(this.time,this.done,this.holding);
  final double time;final Set<int> done;final int? holding;
  @override void paint(Canvas canvas,Size size){
    final rect=Offset.zero&size;
    canvas.drawRect(rect,Paint()..shader=const RadialGradient(center:Alignment(0,-.8),radius:1.5,colors:[Color(0x773a315e),Color(0x660e152c),Color(0xaa231a36)]).createShader(rect));
    for(var i=0;i<45;i++){final x=((i*73)%997)/997*size.width,y=((i*137)%997)/997*size.height;canvas.drawCircle(Offset(x,y),i%7==0?1.5:.7,Paint()..color=const Color(0x88e8dfff));}
    final track=Paint()..color=const Color(0x527d99c6)..strokeWidth=1.1;
    for(var lane=0;lane<5;lane++)canvas.drawLine(pianoPath(size,lane.toDouble(),0),pianoPath(size,lane.toDouble(),1),track);
    final hitY=pianoPath(size,0,1).dy;
    canvas.drawLine(Offset(size.width*.06,hitY),Offset(size.width*.94,hitY),Paint()..color=const Color(0x88ffda88)..strokeWidth=8..maskFilter=const MaskFilter.blur(BlurStyle.normal,8));
    canvas.drawLine(Offset(size.width*.06,hitY),Offset(size.width*.94,hitY),Paint()..color=const Color(0xffffe8ad)..strokeWidth=2);
    for(var i=0;i<5;i++) {
      final center=pianoPath(size,i.toDouble(),1);
      final pad=RRect.fromRectAndRadius(Rect.fromCenter(center:Offset(center.dx,size.height*.85),width:size.width*.155,height:size.height*.24),const Radius.circular(14));
      canvas.drawRRect(pad,Paint()..color=_StarPianoScreenState.colors[i].withValues(alpha:.15));
      canvas.drawRRect(pad,Paint()..color=_StarPianoScreenState.colors[i].withValues(alpha:.7)..style=PaintingStyle.stroke..strokeWidth=1.5);
      canvas.drawCircle(center,4,Paint()..color=const Color(0xfffff7df));
    }
    for(var i=0;i<pianoChart.length;i++){
      if(done.contains(i))continue;final cue=pianoChart[i];final progress=1-(cue.time-time)/pianoLead;if(progress<0||(progress>1.15 && holding!=i))continue;
      final lane=cue.lane.toDouble();final color=_StarPianoScreenState.colors[cue.lane];
      if(cue.isLong){
        final tailProgress=(1-(cue.time+pianoHold-time)/pianoLead).clamp(0.0,1.0).toDouble();
        final head=holding==i?pianoPath(size,lane,1):pianoPath(size,lane,progress);
        final tail=pianoPath(size,lane,tailProgress);
        canvas.drawLine(tail,head,Paint()..color=color.withValues(alpha:.28)..strokeWidth=27..strokeCap=StrokeCap.round);
        canvas.drawLine(tail,head,Paint()..color=color.withValues(alpha:.8)..strokeWidth=2);
        _orb(canvas,tail,color,8);_orb(canvas,head,color,16);
      }else{_orb(canvas,pianoPath(size,lane,progress),const Color(0xffffc856),15);}
    }
  }
  void _orb(Canvas canvas,Offset p,Color color,double r){
    canvas.drawCircle(p,r+6,Paint()..color=color.withValues(alpha:.22)..maskFilter=const MaskFilter.blur(BlurStyle.normal,8));
    canvas.drawCircle(p,r+3,Paint()..color=const Color(0xfff6ecda));canvas.drawCircle(p,r+1,Paint()..color=const Color(0xff705782));canvas.drawCircle(p,r-1,Paint()..color=color);
    final star=Path()..moveTo(p.dx,p.dy-r*.60)..lineTo(p.dx+r*.19,p.dy-r*.19)..lineTo(p.dx+r*.60,p.dy)..lineTo(p.dx+r*.19,p.dy+r*.19)..lineTo(p.dx,p.dy+r*.60)..lineTo(p.dx-r*.19,p.dy+r*.19)..lineTo(p.dx-r*.60,p.dy)..lineTo(p.dx-r*.19,p.dy-r*.19)..close();canvas.drawPath(star,Paint()..color=Colors.white.withValues(alpha:.75));
  }
  @override bool shouldRepaint(covariant _PianoPainter old)=>true;
}
