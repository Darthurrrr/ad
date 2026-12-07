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

class _FallingNote {
  _FallingNote(this.id,this.lane,this.note,this.comet,this.born);
  final int id,lane,note;final bool comet;final double born;
  bool done=false;
}

class StarPianoScreen extends StatefulWidget {
  const StarPianoScreen({super.key,required this.state,this.random,this.audio});
  final ValleyState state;
  final math.Random? random;
  /// Optional output for deterministic tests; ownership remains with this screen.
  final StarPianoAudio? audio;
  @override State<StarPianoScreen> createState()=>_StarPianoScreenState();
}
class _StarPianoScreenState extends State<StarPianoScreen> with WidgetsBindingObserver {
  static const int noteCount=20;
  static const double spacing=1.05,fallTime=4.0;
  static const colors=[Color(0xff8fffbc),Color(0xff7edcff),Color(0xffffa7dd),Color(0xffffdd83),Color(0xffc2a5ff)];
  late final StarPianoAudio audio;
  late final math.Random random;
  final notes=<_FallingNote>[];
  Timer? timer;
  ValueChanged<bool>? pianoMusic;
  bool started=false,finished=false;
  int correct=0,errors=0,spawned=0;
  double time=0;
  int? pointer,heldId;
  Offset? dragOrigin;
  double dragDistance=0;
  @override void initState(){super.initState();audio=widget.audio??PlayerStarPianoAudio();random=widget.random??math.Random();widget.state.addListener(_settingsChanged);WidgetsBinding.instance.addObserver(this);}
  void _settingsChanged(){if(!widget.state.sound) audio.stopAll();}
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    final next=TrainingMusicScope.maybeOf(context)?.onPianoChanged;
    if(next!=pianoMusic && started && !finished){pianoMusic?.call(false);next?.call(true);}
    pianoMusic=next;
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state!=AppLifecycleState.resumed && started && !finished){
      timer?.cancel();audio.stopAll();pianoMusic?.call(false);
      setState((){started=false;pointer=null;heldId=null;});
    }
  }
  void begin(){
    timer?.cancel();audio.stopAll();pianoMusic?.call(true);
    setState((){started=true;finished=false;time=0;correct=0;errors=0;spawned=0;pointer=null;heldId=null;notes.clear();});
    _spawn();
    timer=Timer.periodic(const Duration(milliseconds:50),(_)=>_tick());
  }
  void _spawn(){
    final id=spawned++;
    final comet=id%4==3;
    // Each session includes green and the other four tail colours.
    final lane=comet ? (id~/4)%5 : random.nextInt(5);
    notes.add(_FallingNote(id,lane,id%7,comet,time));
  }
  void _tick(){
    if(!mounted || !started || finished) return;
    setState((){
      time+=.05;
      if(spawned<noteCount && time>=spawned*spacing) _spawn();
      for(final n in notes){
        if(!n.done && time-n.born>=fallTime){
          n.done=true;errors++;
          if(heldId==n.id){audio.stopComet();heldId=null;pointer=null;}
        }
      }
      notes.removeWhere((n)=>n.done && n.id!=heldId);
    });
    if(spawned==noteCount && notes.isEmpty) finish();
  }
  void finish(){
    if(finished || !started) return;
    timer?.cancel();audio.stopAll();pianoMusic?.call(false);
    widget.state.recordGame('Звёздное пианино',correct,errors,[],(time*1000).round(),gameId:'star_piano');
    setState((){finished=true;pointer=null;heldId=null;});
  }
  Offset position(_FallingNote n,Size size){
    return Offset(size.width*(n.lane+.5)/5, size.height*((time-n.born)/fallTime));
  }
  void down(PointerDownEvent e,Size size){
    if(pointer!=null) return;
    for(final n in notes.reversed){
      if(n.done || (position(n,size)-e.localPosition).distance>32) continue;
      if(!n.comet){
        n.done=true;correct++;if(widget.state.sound) audio.note(n.note);setState((){});
      } else {
        pointer=e.pointer;heldId=n.id;dragOrigin=e.localPosition;dragDistance=0;
        if(widget.state.sound) audio.startComet(n.note);
        setState((){});
      }
      return;
    }
  }
  void move(PointerMoveEvent e,Size size){
    if(pointer!=e.pointer || heldId==null || dragOrigin==null) return;
    final origin=dragOrigin!;
    // Trace upward along the tail, not merely a tap or a sideways swipe.
    if((e.localPosition.dx-origin.dx).abs()>size.width/5*.65) return;
    dragDistance=math.max(dragDistance,origin.dy-e.localPosition.dy);
    if(dragDistance>=math.min(65.0,size.height*.22)){
      final matches=notes.where((n)=>n.id==heldId);
      if(matches.isNotEmpty && !matches.first.done){matches.first.done=true;correct++;}
      audio.stopComet();pointer=null;heldId=null;setState((){});
    }
  }
  void up(PointerEvent e){
    if(e.pointer!=pointer) return;
    audio.stopComet();pointer=null;heldId=null;dragOrigin=null;setState((){});
  }
  @override void dispose(){timer?.cancel();if(started&&!finished)pianoMusic?.call(false);widget.state.removeListener(_settingsChanged);WidgetsBinding.instance.removeObserver(this);audio.stopAll();audio.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final accuracy=(100*correct/math.max(1,correct+errors)).round();
    return Scaffold(body:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
      Row(children:[TextButton.icon(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back),label:const Text('В долину')),
        const Expanded(child:Text('ЗВЁЗДНОЕ ПИАНИНО',textAlign:TextAlign.center,style:TextStyle(color:ValleyColors.gold,fontSize:18,fontWeight:FontWeight.bold))),
        Text(started&&!finished?'✦ $correct':'')]),
      Expanded(child:!started || finished ? Center(child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('♫ ✦',style:TextStyle(color:ValleyColors.gold,fontSize:48)),
        Text(finished?'Поймано: $correct / $noteCount · $accuracy%':'Касайся падающих звёзд, а по цветным следам комет проводи вверх.',textAlign:TextAlign.center),
        const SizedBox(height:8),Text(finished?'Опыт игрока и питомца начислен.':'Ноты звучат поверх фоновой музыки. Пропуски не останавливают игру.',textAlign:TextAlign.center,style:const TextStyle(color:ValleyColors.muted)),
        const SizedBox(height:10),FilledButton(onPressed:begin,child:Text(finished?'Повторить':'Начать')),
      ]))) : LayoutBuilder(builder:(context,box){
        final size=Size(box.maxWidth,box.maxHeight);
        return ClipRRect(borderRadius:BorderRadius.circular(18),child:Listener(key:const ValueKey('star-piano-field'),behavior:HitTestBehavior.opaque,
          onPointerDown:(e)=>down(e,size),onPointerMove:(e)=>move(e,size),onPointerUp:up,onPointerCancel:up,
          child:CustomPaint(painter:_PianoPainter(notes:notes,time:time,heldId:heldId),size:Size.infinite)));
      })),
    ]))));
  }
}

class _PianoPainter extends CustomPainter {
  _PianoPainter({required this.notes,required this.time,required this.heldId});
  final List<_FallingNote> notes;final double time;final int? heldId;
  @override void paint(Canvas canvas,Size size){
    canvas.drawRect(Offset.zero&size,Paint()..shader=const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff11132f),Color(0xff352350)]).createShader(Offset.zero&size));
    for(var i=0;i<5;i++){
      final x=size.width*(i+.5)/5;
      canvas.drawLine(Offset(x,0),Offset(x,size.height),Paint()..color=const Color(0x188db5ff)..strokeWidth=1);
    }
    for(final n in notes){
      if(n.done) continue;
      final pos=Offset(size.width*(n.lane+.5)/5,size.height*((time-n.born)/_StarPianoScreenState.fallTime));
      final color=_StarPianoScreenState.colors[n.lane];
      if(n.comet){
        final tail=Rect.fromLTRB(pos.dx-7,pos.dy-math.min(65.0,size.height*.22),pos.dx+7,pos.dy);
        canvas.drawRRect(RRect.fromRectAndRadius(tail,const Radius.circular(7)),Paint()..shader=LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[color.withValues(alpha:.06),color.withValues(alpha:.65)]).createShader(tail));
      }
      canvas.drawCircle(pos,19,Paint()..color=color.withValues(alpha:.16)..maskFilter=const MaskFilter.blur(BlurStyle.normal,8));
      final path=Path();
      for(var i=0;i<10;i++){
        final angle=-math.pi/2+i*math.pi/5,r=i.isEven?14.0:6.0;
        final p=pos+Offset(math.cos(angle)*r,math.sin(angle)*r);
        if(i==0){path.moveTo(p.dx,p.dy);}else{path.lineTo(p.dx,p.dy);}
      }
      path.close();canvas.drawPath(path,Paint()..color=n.id==heldId?Colors.white:color);
    }
  }
  @override bool shouldRepaint(covariant _PianoPainter old)=>true;
}
