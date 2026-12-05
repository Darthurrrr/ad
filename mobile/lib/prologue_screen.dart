import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'effects.dart';
import 'games.dart';
import 'model.dart';

/// The first-time experience is saved independently of the existing profile.
class PrologueScreen extends StatefulWidget {
  const PrologueScreen({super.key,required this.state,required this.play});
  final ValleyState state;final void Function(String) play;
  @override State<PrologueScreen> createState()=>_PrologueScreenState();
}
class _PrologueScreenState extends State<PrologueScreen> {
  final name=TextEditingController();String? error;
  @override void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted) widget.state.startPrologue();});}
  @override void dispose(){name.dispose();super.dispose();}
  void submit(){
    if(!widget.state.enterPrologueName(name.text)) {setState(()=>error='Введи имя, чтобы продолжить');return;}
    FocusManager.instance.primaryFocus?.unfocus();
  }
  @override Widget build(BuildContext context)=>PopScope(canPop:false,child:AnimatedBuilder(animation:widget.state,builder:(context,_){
    final s=widget.state;final step=s.prologueStep;
    if(step==0) return WakeScene(sound:s.sound,particles:s.particles,onFinished:s.finishWake);
    if(step==10 || step==11) return EggScreen(key:const ValueKey('starter-egg-screen'),s:s,play:widget.play,tutorial:true);
    final text=switch(step){
      1=>'Ха-ха! Вот теперь ты точно проснулся!',
      2=>'Меня зовут Нова. Я уже начал думать, что ты никогда не очнёшься.',
      3=>'Ты, наверное, совсем не понимаешь, где оказался?',
      4=>'Не переживай. Я всё тебе покажу! Но сначала…',
      5=>'Как тебя зовут?',
      6=>'Очень приятно, ${s.name}! Теперь мы знакомы.',
      7=>'Знаешь, я нашёл кое-что интересное, пока ждал твоего пробуждения…',
      8=>'Смотри! Это яйцо. Кажется, внутри кто-то есть!',
      9=>'Но оно не откроется само. Попробуешь?',
      12=>'Ух ты! Посмотри, кто появился! Это Сумрак!',
      13=>'Теперь вы будете вместе. Заботься о нём, играй, и он сможет развиваться вместе с тобой!',
      _=>'',
    };
    final face=step==3?'nova_thinking':step==8 || step==12?'nova_surprised':step==13?'nova_love':'nova_happy';
    return Scaffold(resizeToAvoidBottomInset:true,body:Stack(fit:StackFit.expand,children:[
      Image.asset('assets/backgrounds/prologue_world.png',fit:BoxFit.cover),
      const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x110a0d28),Color(0x88201139)]))),
      if(s.particles) const SparkleField(count:12,color:Color(0xffffe8c4)),
      SafeArea(child:LayoutBuilder(builder:(context,box)=>Stack(children:[
        AnimatedPositioned(duration:const Duration(milliseconds:600),curve:Curves.easeInOut,left:box.maxWidth*(step>=8 && step<=9 ? .54 : .08),top:box.maxHeight*.02,bottom:box.maxHeight*.30,width:box.maxWidth*.30,child:AnimatedSwitcher(duration:const Duration(milliseconds:300),child:Image.asset('assets/ui/nova/$face.png',key:ValueKey(face),fit:BoxFit.contain,alignment:Alignment.bottomCenter))),
        if(step==8 || step==9) Positioned(right:box.maxWidth*.16,top:box.maxHeight*.26,bottom:box.maxHeight*.30,child:Image.asset('assets/pets/egg_silver_stage1.png',fit:BoxFit.contain)),
        if(step==12 || step==13) Positioned(right:box.maxWidth*.13,top:box.maxHeight*.02,bottom:box.maxHeight*.30,child:Image.asset('assets/pets/reward/shadow_cat.png',fit:BoxFit.contain)),
        Positioned(left:0,right:0,bottom:0,child:NovaDialogFrame(text:text,isName:step==5,name:name,error:error,onSubmit:submit,onNext:s.advancePrologue,last:step==13)),
      ]))),
    ]));
  }));
}

/// Art stays proportionate, and the speaker and dialogue are real text.
class NovaDialogFrame extends StatelessWidget {
  const NovaDialogFrame({super.key,required this.text,required this.isName,required this.name,required this.error,required this.onSubmit,required this.onNext,this.last=false});
  final String text;final bool isName,last;final TextEditingController name;final String? error;final VoidCallback onSubmit,onNext;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,outer){
    final width=outer.maxWidth;final height=width*270/1536;
    return SizedBox(width:width,height:height,child:Stack(children:[
      Positioned.fill(child:Image.asset('assets/ui/nova/dialog_frame.png',fit:BoxFit.contain)),
      Positioned(left:width*.12,top:height*.04,width:width*.16,height:height*.19,child:const FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text('Нова',key:ValueKey('nova-speaker'),style:TextStyle(color:Colors.white,fontFamily:'serif',fontSize:24,fontWeight:FontWeight.bold)))),
      Positioned(left:width*.12,right:width*.19,top:height*.31,bottom:height*.12,child:isName
        ? Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(text,style:const TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.bold)),
            Expanded(child:TextField(key:const ValueKey('prologue-name'),controller:name,maxLength:18,textCapitalization:TextCapitalization.words,textInputAction:TextInputAction.done,onSubmitted:(_)=>onSubmit(),style:const TextStyle(color:Colors.white,fontSize:14),decoration:InputDecoration(isDense:true,counterText:'',hintText:'Имя игрока',errorText:error,contentPadding:const EdgeInsets.symmetric(horizontal:8,vertical:5)))),
          ])
        : SingleChildScrollView(child:Text(text,key:const ValueKey('nova-dialogue'),style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w600,shadows:[Shadow(color:Colors.black,blurRadius:5)])))),
      Positioned(right:width*.035,bottom:height*.11,child:TextButton(key:const ValueKey('prologue-next'),onPressed:isName?onSubmit:onNext,style:TextButton.styleFrom(foregroundColor:Colors.white,backgroundColor:const Color(0xaa432477),padding:const EdgeInsets.symmetric(horizontal:10),minimumSize:const Size(50,38)),child:Text(isName?'Продолжить':last?'В путь':'Далее',style:const TextStyle(fontSize:12,fontWeight:FontWeight.bold)))),
    ]));
  });
}

/// Timed in-engine animation, not a prerendered video.
class WakeScene extends StatefulWidget {
  const WakeScene({super.key,required this.sound,required this.particles,required this.onFinished,this.duration=const Duration(seconds:18)});
  final bool sound,particles;final VoidCallback onFinished;final Duration duration;
  @override State<WakeScene> createState()=>_WakeSceneState();
}
class _WakeSceneState extends State<WakeScene> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController motion;
  final AudioPlayer voice=AudioPlayer(), ambience=AudioPlayer();
  final played=<String>{};bool foreground=true;
  static final contextNoFocus=AudioContext(android:const AudioContextAndroid(audioFocus:AndroidAudioFocus.none));
  @override void initState(){
    super.initState();WidgetsBinding.instance.addObserver(this);
    motion=AnimationController(vsync:this,duration:widget.duration)..addListener(tick)..addStatusListener((status){if(status==AnimationStatus.completed && mounted) widget.onFinished();})..forward();
    if(widget.sound) startAmbience();
  }
  Future<void> startAmbience() async {
    try {await ambience.setReleaseMode(ReleaseMode.loop);if(mounted && foreground) await ambience.play(AssetSource('audio/nova_ambience.wav'),volume:.5,ctx:contextNoFocus);} catch (_) {}
  }
  void tick(){
    if(!widget.sound || !foreground) return;
    for(final line in [('wake',.015),('found',.20),('welcome',.50)]) {
      if(motion.value>=line.$2 && played.add(line.$1)) voice.play(AssetSource('audio/nova_${line.$1}.wav'),volume:.8,ctx:contextNoFocus).catchError((Object _){});
    }
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    foreground=state==AppLifecycleState.resumed;
    if(!foreground){motion.stop();voice.pause();ambience.pause();}
    else {motion.forward();if(widget.sound){voice.resume();ambience.resume();}}
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);motion.dispose();voice.dispose();ambience.dispose();super.dispose();}
  double opening(double t){
    if(t<.16)return 0;
    if(t<.22)return (t-.16)/.06*.17;
    if(t<.31)return (1-(t-.22)/.09)*.17;
    if(t<.48)return ((t-.31)/.17).clamp(0.0,1.0).toDouble();
    return 1;
  }
  @override Widget build(BuildContext context)=>Scaffold(body:AnimatedBuilder(animation:motion,builder:(context,_){
    final t=motion.value;final open=opening(t);
    final blur=(8*(1-((t-.30)/.24).clamp(0.0,1.0))).toDouble();
    final visible=(t>=.16 && t<.74);final robotOpacity=visible?(t<.66?1.0:((.74-t)/.08).clamp(0.0,1.0).toDouble()):0.0;
    final retreat=((t-.50)/.16).clamp(0.0,1.0).toDouble();
    final caption=t<.17?'Эй… Ты меня слышишь?':t>=.20 && t<.34?'О! Кажется, получилось!':t>=.50 && t<.64?'Ну вот! Добро пожаловать!':'';
    return Stack(fit:StackFit.expand,children:[
      Transform.scale(scale:1.17-.17*t,alignment:Alignment.bottomCenter,child:ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:blur,sigmaY:blur),child:FittedBox(fit:BoxFit.cover,child:SizedBox(width:1376,height:768,child:Stack(fit:StackFit.expand,children:[
        Image.asset('assets/backgrounds/prologue_world.png',fit:BoxFit.cover),
        IgnorePointer(child:CustomPaint(painter:_WaterfallPainter(motion))),
      ]))))),
      if(widget.particles && t>.55) const SparkleField(count:14,color:Color(0xffffeac4)),
      if(t>.58) IgnorePointer(child:CustomPaint(painter:_BirdPainter(motion))),
      Align(alignment:Alignment(.12+.35*retreat,.62),child:Opacity(opacity:robotOpacity,child:Transform.rotate(angle:math.sin(t*math.pi*4)*.04,child:FractionallySizedBox(widthFactor:.54-.22*retreat,heightFactor:.88-.34*retreat,child:Image.asset('assets/ui/nova/nova_large.png',fit:BoxFit.contain))))),
      IgnorePointer(child:CustomPaint(painter:_EyelidPainter(open))),
      if(caption.isNotEmpty) Positioned(left:20,right:20,bottom:18,child:Text(caption,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w600,shadows:[Shadow(color:Colors.black,blurRadius:8),Shadow(color:Colors.black,blurRadius:3)]))),
    ]);
  }));
}
class _EyelidPainter extends CustomPainter {
  _EyelidPainter(this.open);final double open;
  @override void paint(Canvas canvas,Size size){
    final h=size.height*(1-open)/2;final paint=Paint()..color=Colors.black;
    canvas.drawRect(Rect.fromLTWH(0,0,size.width,h),paint);canvas.drawRect(Rect.fromLTWH(0,size.height-h,size.width,h),paint);
  }
  @override bool shouldRepaint(covariant _EyelidPainter old)=>old.open!=open;
}
class _BirdPainter extends CustomPainter {
  _BirdPainter(this.motion):super(repaint:motion);final Animation<double> motion;
  @override void paint(Canvas canvas,Size size){
    final p=Paint()..color=const Color(0x99607699)..style=PaintingStyle.stroke..strokeWidth=1.4..strokeCap=StrokeCap.round;
    for(var i=0;i<5;i++){
      final x=((i*.21+motion.value*.25)%1)*size.width;final y=size.height*(.16+(i%3)*.055);final wing=2+2*math.sin(motion.value*math.pi*15+i);
      final path=Path()..moveTo(x-5,y-wing)..quadraticBezierTo(x-2,y+1,x,y)..quadraticBezierTo(x+2,y+1,x+5,y-wing);canvas.drawPath(path,p);
    }
  }
  @override bool shouldRepaint(covariant _BirdPainter old)=>old.motion!=motion;
}

/// Fine glints travel down the waterfalls in the painted panorama.
class _WaterfallPainter extends CustomPainter {
  _WaterfallPainter(this.motion):super(repaint:motion);final Animation<double> motion;
  @override void paint(Canvas canvas,Size size){
    final paint=Paint()..color=const Color(0x77d8f5ff)..strokeWidth=2..strokeCap=StrokeCap.round;
    for(final fall in [(488.0,467.0,75.0,90.0),(1318.0,410.0,34.0,200.0),(84.0,280.0,21.0,61.0),(1075.0,626.0,15.0,66.0)]) {
      for(var i=0;i<7;i++){
        final x=fall.$1+(i*13%fall.$3);final phase=(motion.value*3+i*.17)%1;
        final y=fall.$2+fall.$4*phase;
        canvas.drawLine(Offset(x,y),Offset(x,y+5+4*phase),paint);
      }
    }
  }
  @override bool shouldRepaint(covariant _WaterfallPainter old)=>old.motion!=motion;
}
