import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'model.dart';
import 'effects.dart';

class GameInfo { const GameInfo(this.id,this.icon,this.title,this.tag,this.description); final String id,icon,title,tag,description; }
const games=[
  GameInfo('orbit','◉','Лунный след','Зрительное слежение','Запомни отмеченный кристалл и найди его после перемешивания.'),
  GameInfo('echo','♫','Эхо-перехват','Слуховое внимание','Перехватывай восходящее двухнотное эхо, но не одиночный тон.'),
  GameInfo('wind','➤','Курьер ветра','Скорость и моторный ответ','Проводи пальцем в сторону яркого порыва.'),
  GameInfo('schulte','▦','Таблица Шульте','Поиск и темп','Находи числа от 1 до 25 по порядку.'),
  GameInfo('stroop','◈','Струп: цветовой обман','Избирательное внимание','Выбирай цвет букв, а не написанное слово.'),
  GameInfo('gono','✦','Страж сигнала','Торможение реакции','Коснись луны и удержись от нажатия на метеор.'),
];

class EggScreen extends StatefulWidget {
  const EggScreen({super.key, required this.s, required this.play, this.random});
  final ValleyState s;
  final void Function(String) play;
  final Random? random;
  @override State<EggScreen> createState() => _EggScreenState();
}

class _EggScreenState extends State<EggScreen> with TickerProviderStateMixin {
  late final Random random;
  late final AnimationController impact;
  late final AnimationController glow;
  late String shownEgg;
  late int shownTier;
  HatchResult? reward;
  bool busy = false, blackout = false;
  int? pointer;
  static const colors = [Color(0xffd6dce9), Color(0xff57b8ff), Color(0xffb66bff), Color(0xffffc65d), Color(0xffb51f4a)];

  @override void initState() {
    super.initState();
    random=widget.random ?? Random();
    shownEgg=widget.s.eggImage; shownTier=widget.s.tier;
    impact=AnimationController(vsync:this,duration:const Duration(milliseconds:450));
    glow=AnimationController(vsync:this,duration:const Duration(seconds:3))..repeat(reverse:true);
  }
  @override void dispose() { impact.dispose(); glow.dispose(); super.dispose(); }

  Future<void> hit() async {
    if (busy || reward != null || widget.s.eggs < 1) return;
    busy = true;
    impact.forward(from:0);
    final previousTier = widget.s.tier;
    final result = widget.s.hitEgg(random);
    widget.play(result != null ? 'egg_hatch' : widget.s.tier != previousTier ? 'egg_upgrade' : 'egg_tap_tier$previousTier');
    if (result == null) {
      setState(() { shownEgg=widget.s.eggImage; shownTier=widget.s.tier; });
      await Future<void>.delayed(const Duration(milliseconds:220));
      if (mounted) busy=false;
      return;
    }
    // Keep the last cracked shell on screen until the blackout; never flash
    // the reset silver egg before the reward is revealed.
    await Future<void>.delayed(const Duration(milliseconds:280));
    if (!mounted) return;
    setState(() => blackout=true);
    await Future<void>.delayed(const Duration(milliseconds:400));
    if (!mounted) return;
    setState(() => reward=result);
    await Future<void>.delayed(const Duration(milliseconds:120));
    if (!mounted) return;
    setState(() { blackout=false; busy=false; });
  }

  @override Widget build(BuildContext context) {
    final color=colors[shownTier];
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      Image.asset(reward == null ? 'assets/backgrounds/bg_egg_opening.webp' : 'assets/backgrounds/bg_egg_reveal.png',fit:BoxFit.cover),
      if(widget.s.particles) SparkleField(color:reward==null ? color : const Color(0xffffe4a0),count:36),
      if(reward==null) Center(child:AspectRatio(aspectRatio:1,child:Stack(alignment:Alignment.center,children:[
        AnimatedBuilder(animation:Listenable.merge([impact,glow]),builder:(context,child) {
          final pulse=.82+glow.value*.12+impact.value*(1-impact.value)*.35;
          return Transform.scale(scale:pulse,child:Container(decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[color.withValues(alpha:.36),color.withValues(alpha:.12),Colors.transparent]))));
        }),
        if(widget.s.particles) SparkleBurst(animation:impact,color:color),
        Listener(
          key:const ValueKey('ritual-egg'),
          onPointerDown:(event){ if(pointer==null) pointer=event.pointer; },
          onPointerUp:(event){ if(pointer==event.pointer){pointer=null;hit();} },
          onPointerCancel:(event){ if(pointer==event.pointer) pointer=null; },
          child:AnimatedBuilder(animation:impact,builder:(context,child) {
            final t=impact.value;
            final shake=sin(t*pi*5)*(1-t)*.06;
            final scale=1+sin(t*pi)*(1-t)*.09;
            return Transform.rotate(angle:shake,child:Transform.scale(scale:scale,child:child));
          },child:AnimatedSwitcher(duration:const Duration(milliseconds:200),child:Image.asset(shownEgg,key:ValueKey(shownEgg),height:MediaQuery.sizeOf(context).height*.82,fit:BoxFit.contain))),
        ),
      ]))) else IgnorePointer(ignoring:blackout || busy,child:SafeArea(child:Center(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Text(reward!.isNew?'НОВЫЙ ПИТОМЕЦ':'ДУБЛИКАТ КОЛЛЕКЦИИ',style:const TextStyle(fontSize:20,color:Colors.amberAccent,fontWeight:FontWeight.bold)),
        Expanded(child:Image.asset(reward!.pet.image())),
        Text('${reward!.pet.name} · ${rarityNames[reward!.pet.rarity]}',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
        Text(reward!.isNew?'Питомец добавлен в коллекцию':'+${reward!.gems} кристаллов'),
        FilledButton(onPressed:()=>Navigator.pop(context),child:const Text('Продолжить')),
      ])))),
      IgnorePointer(child:AnimatedOpacity(opacity:blackout?1:0,duration:const Duration(milliseconds:350),child:Container(color:Colors.black))),
    ]));
  }
}

class GameScreen extends StatefulWidget {const GameScreen({super.key,required this.state,required this.game,required this.play});final ValleyState state;final GameInfo game;final void Function(String) play;@override State<GameScreen> createState()=>_GameScreenState();}
class _GameScreenState extends State<GameScreen> {
  final rng=Random(); final timers=<Timer>[]; final times=<int>[]; final stopwatch=Stopwatch();
  int round=0,correct=0,errors=0, next=1, target=0, word=0, ink=0; bool started=false,finished=false,locked=false,signal=false,responded=false,answerReady=false,showTarget=false; String feedback='';
  List<int> order=[]; List<bool> echoTrials=[]; int onset=0; Offset? pointer;
  int get total => switch(widget.game.id){'orbit'=>8,'echo'=>12,'wind'=>12,'schulte'=>25,'stroop'=>10,_=>16};
  void later(int ms,void Function() fn){timers.add(Timer(Duration(milliseconds:ms),(){if(mounted && !finished)fn();}));}
  void cancelTimers(){for(final t in timers){t.cancel();}timers.clear();}
  void begin(){cancelTimers();setState((){started=true;finished=false;round=0;correct=0;errors=0;next=1;times.clear();feedback='';stopwatch..reset()..start();}); if(widget.game.id=='schulte'){order=List.generate(25,(i)=>i+1)..shuffle(rng); onset=stopwatch.elapsedMilliseconds;setState((){});} else if(widget.game.id=='echo'){echoTrials=[...List.filled(4,true),...List.filled(8,false)]..shuffle(rng); nextRound();} else {nextRound();}}
  void nextRound(){if(round>=total){finish();return;}setState((){round++;locked=false;responded=false;signal=false;answerReady=false;feedback='';});
    switch(widget.game.id){
      case 'orbit': target=rng.nextInt(5);order=List.generate(5,(i)=>i);showTarget=true;setState((){}); later(950,(){setState(()=>showTarget=false); shuffleOrbit(0);});
      case 'wind': target=rng.nextInt(4);onset=stopwatch.elapsedMilliseconds;setState((){});later(980-(round-1)*32,(){if(!locked)answer(false);});
      case 'stroop': word=rng.nextInt(4);do{ink=rng.nextInt(4);}while(ink==word);onset=stopwatch.elapsedMilliseconds;setState((){});
      case 'gono': target=rng.nextDouble()<.52?1:0;onset=stopwatch.elapsedMilliseconds;setState((){});later(850,(){if(!responded){if(target==0){correct++;}else{errors++;}}nextRound();});
      case 'echo': target=echoTrials[round-1]?1:0;later(500+rng.nextInt(450),(){signal=true;onset=stopwatch.elapsedMilliseconds;widget.play(target==1?'echo_target':'echo_decoy');setState((){});later(650,(){signal=false;if(!responded){if(target==1){errors++;}else{correct++;}}setState((){});later(360,nextRound);});});
    }
  }
  void shuffleOrbit(int step){ if(step==4){onset=stopwatch.elapsedMilliseconds;setState(()=>answerReady=true);return;} final a=rng.nextInt(5); var b=rng.nextInt(5); while(b==a){b=rng.nextInt(5);} final tmp=order[a];order[a]=order[b];order[b]=tmp;setState((){});later(500,()=>shuffleOrbit(step+1)); }
  void reaction(){final ms=stopwatch.elapsedMilliseconds-onset;if(ms>0&&ms<10000)times.add(ms);}
  void answer(bool ok){if(locked)return; locked=true; if(ok){correct++;reaction();widget.play('correct');}else{errors++;widget.play('error');}setState(()=>feedback=ok?'Верно!':'Попробуй ещё раз');later(400,nextRound);}
  void finish(){cancelTimers();stopwatch.stop();widget.state.recordGame(widget.game.title,correct,errors,times,stopwatch.elapsedMilliseconds);setState(()=>finished=true);widget.play('reward');}
  void tapSignal(){if(widget.game.id=='echo'&&!signal){errors++;setState(()=>feedback='Слишком рано');return;}if(responded)return;responded=true;final ok=target==1;if(ok){correct++;reaction();}else{errors++;}widget.play(ok?'correct':'error');setState(()=>feedback=ok?'Верный сигнал':'Ложный сигнал');}
  @override void dispose(){cancelTimers();stopwatch.stop();super.dispose();}
  @override Widget build(BuildContext context){final accuracy=(100*correct/max(1,correct+errors)).round(); return Scaffold(body:SafeArea(child:Padding(padding:const EdgeInsets.symmetric(horizontal:24,vertical:8),child:Column(children:[Row(children:[TextButton.icon(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back),label:const Text('В долину')),Expanded(child:Text(widget.game.title,textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold))),Text(finished?'Результат':started?'${widget.game.id=='schulte'?next:round} / $total':'Готов?')]),Text(widget.game.description,textAlign:TextAlign.center),Expanded(child:Center(child:!started?Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(widget.game.icon,style:const TextStyle(fontSize:54)),const Text('Готов к испытанию?'),FilledButton(onPressed:begin,child:const Text('Начать'))]):finished?Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('$accuracy%',style:const TextStyle(fontSize:40,color:Colors.amberAccent)),Text('Верно: $correct · Ошибки: $errors · Средний ответ: ${times.isEmpty?'—':'${(times.reduce((a,b)=>a+b)/times.length).round()} мс'}'),const Text('XP игроку и питомцу начислен.'),FilledButton(onPressed:begin,child:const Text('Повторить'))]):gameBody())),SizedBox(height:24,child:Text(feedback,style:const TextStyle(color:Colors.amberAccent))) ]))));}
  Widget gameBody(){switch(widget.game.id){
    case 'orbit': return Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(answerReady?'Выбери отмеченный кристалл':'Следи за отмеченным кристаллом'),const SizedBox(height:12),SizedBox(width:350,height:75,child:Stack(children:List.generate(5,(id)=>AnimatedPositioned(duration:const Duration(milliseconds:450),curve:Curves.easeInOut,left:order.indexOf(id)*70.0,top:0,child:GestureDetector(onTap:answerReady?()=>answer(id==target):null,child:Container(width:60,height:60,alignment:Alignment.center,decoration:BoxDecoration(color:showTarget&&id==target?Colors.amber:const Color(0xff6c568f),borderRadius:BorderRadius.circular(30)),child:const Text('◇',style:TextStyle(fontSize:28))))))))]);
    case 'echo': return Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(signal?'◉':'○',style:TextStyle(fontSize:55,color:signal?Colors.amber:Colors.white54)),Text(widget.state.sound?'Два тона вверх — цель. Один тон — отвлекающий сигнал.':'Включи звуковые эффекты в настройках для этой игры.'),FilledButton(onPressed:tapSignal,child:const Text('ПЕРЕХВАТИТЬ СИГНАЛ'))]);
    case 'wind': const arrows=['↑','→','↓','←'];return Listener(onPointerDown:(e)=>pointer=e.position,onPointerUp:(e){if(pointer==null)return;final delta=e.position-pointer!;pointer=null;if(delta.distance<50){answer(false);return;}final dir=delta.dx.abs()>delta.dy.abs()?(delta.dx>0?1:3):(delta.dy>0?2:0);answer(dir==target);},onPointerCancel:(_)=>pointer=null,child:Container(width:300,height:180,alignment:Alignment.center,decoration:BoxDecoration(color:Colors.deepPurple.withValues(alpha:.5),borderRadius:BorderRadius.circular(20)),child:Text(arrows[target],style:const TextStyle(fontSize:90,color:Colors.amberAccent))));
    case 'schulte': return AspectRatio(aspectRatio:1,child:GridView.count(crossAxisCount:5,physics:const NeverScrollableScrollPhysics(),children:order.map((n)=>Padding(padding:const EdgeInsets.all(2),child:FilledButton.tonal(style:FilledButton.styleFrom(padding:EdgeInsets.zero),onPressed:n<next?null:(){if(n==next){correct++;reaction();onset=stopwatch.elapsedMilliseconds;next++;if(next>25){finish();return;}}else{errors++;}setState((){});},child:Text('$n')))).toList()));
    case 'stroop': const names=['КРАСНЫЙ','СИНИЙ','ЗЕЛЁНЫЙ','ЖЁЛТЫЙ']; const colors=[Color(0xfff05a72),Color(0xff57a8f4),Color(0xff4bd49a),Color(0xffffce61)]; return Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(names[word],style:TextStyle(fontSize:40,fontWeight:FontWeight.bold,color:colors[ink])),Wrap(spacing:12,children:List.generate(4,(i)=>Semantics(label:names[i],button:true,child:IconButton.filled(onPressed:()=>answer(i==ink),style:IconButton.styleFrom(backgroundColor:colors[i]),icon:const Icon(Icons.circle,color:Colors.transparent)) )))]);
    default: return Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(target==1?'Лунный сигнал — перехвати!':'Метеор — не нажимай!'),IconButton(onPressed:tapSignal,icon:Text(target==1?'☾':'◆',style:TextStyle(fontSize:80,color:target==1?Colors.tealAccent:Colors.pinkAccent)),iconSize:100)]);
  }}
}
