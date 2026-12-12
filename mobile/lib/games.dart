import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'model.dart';
import 'effects.dart';
import 'app_theme.dart';
import 'game_logic.dart';
import 'training_music_scope.dart';
import 'star_piano.dart';

class GameInfo { const GameInfo(this.id,this.icon,this.title,this.tag,this.description); final String id,icon,title,tag,description; }
const games=[
  GameInfo('star_piano','♫','Звёздное пианино','Музыкальное внимание','Нажимай ноты на светящейся дуге и веди длинные ноты по линии.'),
  GameInfo('orbit','◉','Лунный след','Зрительное слежение','Запомни отмеченный кристалл и найди его после перемешивания.'),
  GameInfo('echo','♫','Эхо-перехват','Слуховое внимание','Перехватывай восходящее двухнотное эхо, но не одиночный тон.'),
  GameInfo('wind','➤','Курьер ветра','Скорость и моторный ответ','Проводи пальцем в сторону яркого порыва.'),
  GameInfo('schulte','▦','Таблица Шульте','Поиск и темп','Находи числа от 1 до 25 по порядку.'),
  GameInfo('stroop','◈','Струп: цветовой обман','Избирательное внимание','Выбирай цвет букв, а не написанное слово.'),
  GameInfo('gono','✦','Страж сигнала','Торможение реакции','Коснись луны и удержись от нажатия на метеор.'),
  GameInfo('shade','◈','Найди отличающийся оттенок','Цветовое восприятие','Найди одну плитку, которая отличается тоном, насыщенностью или яркостью.'),
  GameInfo('crystal','✧','Кристальный маршрут','Зрительная память','Запомни порядок вспышек четырёх кристаллов и повтори его. Каждый этап добавляет один шаг.'),
  GameInfo('fireflies','✺','Ловец светлячков','Быстрая реакция','Поймай светлячка до того, как он исчезнет.'),
  GameInfo('constellations','✶','Созвездия долины','Зрительная память','Запомни созвездие и найди недостающую звезду.'),
];

class EggScreen extends StatefulWidget {
  const EggScreen({super.key, required this.s, required this.play, this.random, this.tutorial=false});
  final bool tutorial;
  final ValleyState s;
  final void Function(String) play;
  final Random? random;
  @override State<EggScreen> createState() => _EggScreenState();
}

class _EggScreenState extends State<EggScreen> with TickerProviderStateMixin {
  late final Random random;
  late final AnimationController impact;
  late final AnimationController glow;
  late final AnimationController revealFx;
  late String shownEgg;
  late int shownTier;
  HatchResult? reward;
  bool busy = false, blackout = false;
  static const colors = [Color(0xffd6dce9), Color(0xff57b8ff), Color(0xffb66bff), Color(0xffffc65d), Color(0xffb51f4a)];

  @override void initState() {
    super.initState();
    random=widget.random ?? Random();
    shownEgg=widget.s.eggImage; shownTier=widget.s.tier;
    if(widget.tutorial && widget.s.prologueStep==11) reward=HatchResult(pets.firstWhere((p)=>p.id=='shadow_cat'),true,0);
    impact=AnimationController(vsync:this,duration:const Duration(milliseconds:450));
    glow=AnimationController(vsync:this,duration:const Duration(seconds:3))..repeat(reverse:true);
    revealFx=AnimationController(vsync:this,duration:const Duration(milliseconds:2200));
  }
  @override void dispose() { impact.dispose(); glow.dispose(); revealFx.dispose(); super.dispose(); }

  Future<void> hit() async {
    if (busy || reward != null || widget.s.eggs < 1) return;
    busy = true;
    impact.forward(from:0);
    final previousTier = widget.s.tier;
    final result = widget.tutorial ? widget.s.hitStarterEgg() : widget.s.hitEgg(random);
    widget.play(result != null ? 'egg_hatch' : widget.s.tier != previousTier ? 'egg_crack_upgrade' : 'egg_tap_tier$previousTier');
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
    if (widget.s.particles && result.pet.rarity!='common') revealFx.forward(from:0);
  }

  @override Widget build(BuildContext context) {
    final color=colors[shownTier];
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:reward == null ? 'assets/backgrounds/egg_opening_user.png' : 'assets/backgrounds/bg_egg_reveal.png',enabled:widget.s.backgroundMotion),
      if(widget.s.particles) SparkleField(color:reward==null ? color : const Color(0xffffe4a0),count:25),
      if(widget.s.particles && reward!=null && reward!.pet.rarity!='common') RareReveal(animation:revealFx),
      if(reward==null) Center(child:AspectRatio(aspectRatio:1,child:Stack(alignment:Alignment.center,children:[
        AnimatedBuilder(animation:Listenable.merge([impact,glow]),builder:(context,child) {
          final pulse=.82+glow.value*.12+impact.value*(1-impact.value)*.35;
          return Transform.scale(scale:pulse,child:Container(decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[color.withValues(alpha:.36),color.withValues(alpha:.12),Colors.transparent]))));
        }),
        if(widget.s.particles) EggEmbers(animation:glow),
        if(widget.s.particles) EggOrbit(animation:glow,color:color),
        if(widget.s.particles) SparkleBurst(animation:impact,color:const Color(0xffffe6aa)),
        SizedBox.square(dimension:MediaQuery.sizeOf(context).height*.82,child:SlashEffectOverlay(enabled:widget.s.particles,child:StrokeInteraction(
          key:const ValueKey('ritual-egg'),onStroke:hit,allowTap:!widget.tutorial,
          child:AnimatedBuilder(animation:impact,builder:(context,child) {
            final t=impact.value;
            final shake=sin(t*pi*5)*(1-t)*.06;
            final scale=1+sin(t*pi)*(1-t)*.09;
            return Transform.rotate(angle:shake,child:Transform.scale(scale:scale,child:child));
          },child:AnimatedSwitcher(duration:const Duration(milliseconds:200),child:Image.asset(shownEgg,key:ValueKey(shownEgg),height:MediaQuery.sizeOf(context).height*.82,fit:BoxFit.contain))),
        ))),
      ]))) else IgnorePointer(ignoring:blackout || busy,child:GestureDetector(
        key:const ValueKey('hatch-continue'),behavior:HitTestBehavior.opaque,onTap:(){
          if(widget.tutorial) {widget.s.advancePrologue();return;}
          if(widget.s.summonRemaining>0) {setState((){reward=null;shownEgg=widget.s.eggImage;shownTier=widget.s.tier;blackout=false;busy=false;});revealFx.reset();}
          else {Navigator.pop(context);}
        },child:SafeArea(child:LayoutBuilder(builder:(context,box)=>Stack(fit:StackFit.expand,children:[
          Center(child:SizedBox.square(dimension:min(box.maxWidth*.56,box.maxHeight*.82),child:Image.asset('assets/pets/reward/${reward!.pet.id}.png',key:const ValueKey('reward-pet'),fit:BoxFit.contain))),
          Positioned(left:box.maxWidth*.035,bottom:box.maxHeight*.19,width:box.maxWidth*.30,child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
            Text(reward!.isNew?'НОВЫЙ ПИТОМЕЦ':'ДУБЛИКАТ',style:const TextStyle(fontSize:11,color:Color(0xffffd898),fontWeight:FontWeight.w900,shadows:[Shadow(color:Colors.black,blurRadius:8)])),
            const SizedBox(height:4),Text(reward!.pet.name,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900,color:Colors.white,shadows:[Shadow(color:Colors.black,blurRadius:9),Shadow(color:Colors.black,blurRadius:4)])),
            Text('★' * (eggRarities.indexOf(reward!.pet.rarity)+1),key:const ValueKey('hatch-stars'),style:const TextStyle(fontSize:20,color:Color(0xffffd37e),letterSpacing:2,shadows:[Shadow(color:Colors.black,blurRadius:6)])),
            Text(rarityNames[reward!.pet.rarity]!,style:const TextStyle(color:Colors.white,fontSize:14,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:8)])),
            Text(reward!.isNew?'В коллекции':'+${reward!.gems} алмазов',style:const TextStyle(color:Colors.white,fontSize:11,shadows:[Shadow(color:Colors.black,blurRadius:8)])),
          ])),
          Positioned(bottom:5,left:0,right:0,child:Text(widget.s.summonRemaining>0?'Коснись экрана · осталось ${widget.s.summonRemaining}':'Коснись экрана, чтобы продолжить',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:11,shadows:[Shadow(color:Colors.black,blurRadius:6)]))),
        ]))))),
      IgnorePointer(child:AnimatedOpacity(opacity:blackout?1:0,duration:const Duration(milliseconds:350),child:Container(color:Colors.black))),
      if(widget.tutorial && reward==null && !blackout) SafeArea(child:Align(alignment:Alignment.topLeft,child:Padding(padding:const EdgeInsets.all(8),child:SizedBox(width:MediaQuery.sizeOf(context).width*.24,child:Column(mainAxisSize:MainAxisSize.min,children:[Image.asset('assets/ui/nova/nova_surprised.png',height:MediaQuery.sizeOf(context).height*.25,fit:BoxFit.contain),const Text('Нова: проведи пальцем по яйцу!',textAlign:TextAlign.center,style:TextStyle(color:Colors.white,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:5)]))]))))),
      if(!widget.tutorial && reward==null && !blackout) SafeArea(child:Align(alignment:Alignment.topLeft,child:IconButton(key:const ValueKey('ritual-back'),tooltip:'Позже',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back,color:Colors.white)))),
    ]));
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key,required this.state,required this.game,required this.play,this.random,this.journeyIndex});
  final ValleyState state; final GameInfo game; final void Function(String) play; final Random? random; final int? journeyIndex;
  @override State<GameScreen> createState()=>_GameScreenState();
}
class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final Random rng; late final CrystalSequence crystalSequence; ShadePuzzle? shadePuzzle;
  int crystalLit=-1, crystalCursor=0;
  final timers=<Timer>[]; final times=<int>[]; final stopwatch=Stopwatch();
  int round=0,correct=0,errors=0,next=1,target=0,word=0,ink=0,epoch=0;
  bool started=false,finished=false,locked=false,signal=false,responded=false,answerReady=false,showTarget=false,early=false,waiting=false,journeyAwarded=false;
  String feedback=''; List<int> order=[]; List<bool> echoTrials=[]; int onset=0; Offset? pointer;
  int? liftedA, liftedB;
  ValueChanged<bool>? _trainingMusic;
  int get total => switch(widget.game.id){'orbit'=>8,'echo'=>12,'wind'=>12,'schulte'=>25,'stroop'=>10,'shade'=>10,'crystal'=>6,'fireflies'=>10,'constellations'=>8,_=>16};
  int get windLimit => 1800-(round-1)*50;
  @override void initState(){super.initState();rng=widget.random ?? Random();crystalSequence=CrystalSequence(rng);WidgetsBinding.instance.addObserver(this);}
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    final next=TrainingMusicScope.maybeOf(context)?.onTrainingChanged;
    if(next!=_trainingMusic && started && !finished) { _trainingMusic?.call(false); next?.call(true); }
    _trainingMusic=next;
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state!=AppLifecycleState.resumed && started && !finished){
      cancelTimers(); stopwatch.stop(); _trainingMusic?.call(false);
      setState((){started=false;feedback='Тренировка прервана. Начни заново, когда будешь готов.';});
    }
  }
  void later(int ms,void Function() fn){final current=epoch;timers.add(Timer(Duration(milliseconds:ms),(){if(mounted && started && !finished && current==epoch)fn();}));}
  void cancelTimers(){epoch++;for(final t in timers){t.cancel();}timers.clear();}
  void begin(){
    if(widget.game.id=='echo' && !widget.state.sound) return;
    _trainingMusic?.call(true);
    cancelTimers();crystalSequence.reset();setState((){started=true;finished=false;round=0;correct=0;errors=0;next=1;times.clear();feedback='';stopwatch..reset()..start();});
    if(widget.game.id=='schulte'){order=List.generate(25,(i)=>i+1)..shuffle(rng);onset=stopwatch.elapsedMilliseconds;setState((){});}
    else if(widget.game.id=='echo'){echoTrials=[...List.filled(4,true),...List.filled(8,false)]..shuffle(rng);nextRound();}
    else {nextRound();}
  }
  void nextRound(){
    // Cancel old response deadlines before starting the next round.
    cancelTimers();
    if(round>=total){finish();return;}
    setState((){round++;locked=false;responded=false;signal=false;answerReady=false;early=false;feedback='';liftedA=null;liftedB=null;});
    switch(widget.game.id){
      case 'fireflies': target=rng.nextInt(12);onset=stopwatch.elapsedMilliseconds;setState((){});later(1800,(){if(!locked) answer(false,missed:true);});
      case 'constellations': target=rng.nextInt(9);order=List.generate(9,(i)=>i)..shuffle(rng);showTarget=true;onset=stopwatch.elapsedMilliseconds;setState((){});later(1500,(){setState(()=>showTarget=false);onset=stopwatch.elapsedMilliseconds;});
      case 'shade': shadePuzzle=ShadePuzzle.create(rng,round);onset=stopwatch.elapsedMilliseconds;setState((){});
      case 'crystal': crystalSequence.advance();crystalCursor=0;showCrystalStep(0);
      case 'orbit': target=rng.nextInt(5);order=List.generate(5,(i)=>i);showTarget=true;setState((){});later(1300,(){setState(()=>showTarget=false);shuffleOrbit(0);});
      case 'wind': target=rng.nextInt(4);onset=stopwatch.elapsedMilliseconds;setState((){});later(windLimit,(){if(!locked)answer(false,missed:true);});
      case 'stroop': word=rng.nextInt(4);if(rng.nextDouble()<.2){ink=word;}else{do{ink=rng.nextInt(4);}while(ink==word);}onset=stopwatch.elapsedMilliseconds;setState((){});
      case 'gono': target=rng.nextDouble()<.55?1:0;onset=stopwatch.elapsedMilliseconds;setState((){});later(1400,(){if(!responded){responded=true;if(target==0){correct++;feedback='Верно, метеор пропущен!';}else{errors++;feedback='Лунный сигнал пропущен.';}setState((){});}later(350,nextRound);});
      case 'echo': target=echoTrials[round-1]?1:0;waiting=true;later(700+rng.nextInt(500),(){waiting=false;signal=true;onset=stopwatch.elapsedMilliseconds;widget.play(target==1?'echo_target':'echo_decoy');setState((){});later(1100,(){signal=false;if(!responded){if(target==1){errors++;}else{correct++;}}setState((){});later(450,nextRound);});});
    }
  }
  void showCrystalStep(int index) {
    if(index>=crystalSequence.steps.length) {
      setState((){crystalLit=-1;answerReady=true;onset=stopwatch.elapsedMilliseconds;});
      return;
    }
    setState((){answerReady=false;crystalLit=crystalSequence.steps[index];});
    widget.play('ui_tap');
    later(600,(){setState(()=>crystalLit=-1);later(300,()=>showCrystalStep(index+1));});
  }
  void crystalTap(int index) {
    if(!answerReady || locked) return;
    if(index!=crystalSequence.steps[crystalCursor]) {
      errors++;answerReady=false;crystalCursor=0;widget.play('error');
      setState((){crystalLit=-1;feedback='Не совпало. Посмотри маршрут ещё раз.';});
      later(850,(){setState(()=>feedback='');showCrystalStep(0);});
      return;
    }
    crystalCursor++;widget.play('correct');
    setState((){crystalLit=index;feedback='Шаг $crystalCursor / ${crystalSequence.steps.length}';});
    if(crystalCursor==crystalSequence.steps.length) {
      locked=true;answerReady=false;correct++;reaction();
      setState(()=>feedback='Маршрут пройден!');later(700,nextRound);
    } else {
      later(220,(){if(crystalLit==index) setState(()=>crystalLit=-1);});
    }
  }
  void shuffleOrbit(int step){
    if(step>=3+round~/4){onset=stopwatch.elapsedMilliseconds;setState(()=>answerReady=true);return;}
    final a=rng.nextInt(5);var b=rng.nextInt(5);while(b==a){b=rng.nextInt(5);}
    liftedA=order[a];liftedB=order[b];setState((){});
    later(300,(){final tmp=order[a];order[a]=order[b];order[b]=tmp;setState((){});later(500,(){setState((){liftedA=null;liftedB=null;});later(350,()=>shuffleOrbit(step+1));});});
  }
  void reaction(){final ms=stopwatch.elapsedMilliseconds-onset;if(ms>0&&ms<10000)times.add(ms);}
  void answer(bool ok,{bool missed=false}){
    if(locked)return;locked=true;
    if(ok){correct++;reaction();widget.play('correct');}else{errors++;widget.play('error');}
    if(widget.game.id=='orbit') showTarget=true;
    setState(()=>feedback=ok?'Отлично!':missed?'Время вышло. Попробуй ещё раз.':'Не совсем, попробуй в следующем раунде.');later(550,nextRound);
  }
  void finish(){cancelTimers();stopwatch.stop();_trainingMusic?.call(false);final before=widget.state.journeyCompleted;widget.state.recordGame(widget.game.title,correct,errors,times,stopwatch.elapsedMilliseconds,journeyIndex:widget.journeyIndex,gameId:widget.game.id);setState((){finished=true;journeyAwarded=widget.state.journeyCompleted>before;});widget.play('reward');}
  void tapSignal(){
    if(widget.game.id=='echo'&&!signal){if(waiting&&!early&&!responded){early=true;errors++;setState(()=>feedback='Слишком рано — дождись сигнала.');}return;}
    if(responded)return;responded=true;final ok=target==1;
    if(ok){correct++;reaction();}else{errors++;}widget.play(ok?'correct':'error');setState(()=>feedback=ok?'Верный сигнал':'Ложный сигнал');
  }
  @override void dispose(){if(started && !finished) _trainingMusic?.call(false);cancelTimers();stopwatch.stop();WidgetsBinding.instance.removeObserver(this);super.dispose();}
  @override Widget build(BuildContext context){
    if(widget.game.id=='star_piano') return StarPianoScreen(state:widget.state,random:widget.random);
    final accuracy=(100*correct/max(1,correct+errors)).round();
    final progress=widget.game.id=='schulte'?next-1:round;
    return Scaffold(body:Stack(fit:StackFit.expand,children:[
      ParallaxBackground(asset:'assets/backgrounds/sakura_valley.jpg',enabled:widget.state.backgroundMotion),Container(color:const Color(0xd9181030)),
      if(widget.state.particles) const SparkleField(color:Color(0xffdec9ff),count:7),
      SafeArea(child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),child:ValleyPanel(art:'assets/backgrounds/training_art.jpg',backgroundMotion:widget.state.backgroundMotion,padding:const EdgeInsets.symmetric(horizontal:16,vertical:10),child:Column(children:[
        Row(children:[TextButton.icon(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.arrow_back),label:const Text('В долину')),Expanded(child:Text(widget.game.title,textAlign:TextAlign.center,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold,color:ValleyColors.gold))),const SizedBox(width:8),Text(finished?'Итог':started?'$progress / $total':'',style:const TextStyle(fontWeight:FontWeight.bold))]),
        if(started&&!finished) LinearProgressIndicator(value:progress/total,minHeight:3,color:ValleyColors.gold,backgroundColor:const Color(0xff4c3b62)),
        Expanded(child:LayoutBuilder(builder:(context,box){
          if(!started || finished) return SingleChildScrollView(child:ConstrainedBox(constraints:BoxConstraints(minHeight:box.maxHeight),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
            Container(width:66,height:66,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:const RadialGradient(colors:[Color(0xff8063a7),Color(0xff3b2858)]),border:Border.all(color:ValleyColors.gold),boxShadow:const [BoxShadow(color:Color(0x66bd98ed),blurRadius:16)]),child:Text(finished?'✦':widget.game.icon,style:const TextStyle(fontSize:36,color:ValleyColors.gold))),
            Text(finished?'$accuracy%':widget.game.tag,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
            const SizedBox(height:5),
            Text(finished?'Верно: $correct · Ошибки: $errors · Средний ответ: ${times.isEmpty?'—':'${(times.reduce((a,b)=>a+b)/times.length).round()} мс'}':widget.game.description,textAlign:TextAlign.center,style:const TextStyle(color:ValleyColors.muted)),
            if(finished) Text(journeyAwarded?'Опыт начислен · за прохождение узла +1 ♦':'Опыт игрока и питомца начислен.',textAlign:TextAlign.center),
            if(!started && widget.game.id=='echo' && widget.state.sound) Wrap(alignment:WrapAlignment.center,spacing:8,children:[TextButton(onPressed:()=>widget.play('echo_target'),child:const Text('♫ Послушать цель')),TextButton(onPressed:()=>widget.play('echo_decoy'),child:const Text('♪ Послушать помеху'))]),
            if(!started && widget.game.id=='echo' && !widget.state.sound) TextButton(onPressed:(){widget.state.sound=true;widget.state.update();setState((){});},child:const Text('Включить звук для этой игры')),
            const SizedBox(height:6),FilledButton(onPressed:widget.game.id=='echo'&&!widget.state.sound?null:begin,child:Text(finished?'Повторить':'Начать')),
          ])));
          return gameBody(box);
        })),
        SizedBox(height:22,child:Text(feedback,textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:ValleyColors.gold))),
      ]))))
    ]));
  }
  Widget gameBody(BoxConstraints box){
    switch(widget.game.id){
      case 'fireflies':
        return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
          const Text('Поймай светлячка, пока он светится'),
          Expanded(child:Center(child:AspectRatio(aspectRatio:3,child:GridView.count(
            crossAxisCount:6,physics:const NeverScrollableScrollPhysics(),
            children:List.generate(12,(i)=>InkWell(
              key:ValueKey('firefly-$i'),onTap:locked?null:()=>answer(i==target),
              child:Center(child:AnimatedContainer(
                duration:const Duration(milliseconds:200),width:40,height:40,alignment:Alignment.center,
                decoration:BoxDecoration(shape:BoxShape.circle,color:i==target?const Color(0xffddc750):const Color(0x334c527d),boxShadow:i==target?const [BoxShadow(color:Color(0xccfff7ac),blurRadius:15)]:[]),
                child:Text(i==target?'✺':'·',style:const TextStyle(color:Colors.white,fontSize:24)),
              )),
            )),
          )))),
        ]);
      case 'constellations':
        return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
          Text(showTarget?'Запомни отмеченную звезду':'Найди отмеченную звезду'),
          Expanded(child:Center(child:AspectRatio(aspectRatio:1,child:GridView.count(
            crossAxisCount:3,physics:const NeverScrollableScrollPhysics(),
            children:List.generate(9,(i)=>InkWell(
              key:ValueKey('constellation-$i'),onTap:showTarget || locked?null:()=>answer(i==target),
              child:Center(child:Text(showTarget && i==target?'✦':'✧',style:TextStyle(fontSize:32,color:showTarget && i==target?ValleyColors.gold:Colors.white70))),
            )),
          )))),
        ]);
      case 'shade':
        final puzzle=shadePuzzle!;
        return Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          Flexible(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Text('Одна плитка отличается',textAlign:TextAlign.center,style:TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.bold)),const SizedBox(height:6),Text('Раунд $round / $total',textAlign:TextAlign.center),const Text('Выбери её',style:TextStyle(color:ValleyColors.muted))])),
          const SizedBox(width:12),
          Flexible(flex:3,child:AspectRatio(aspectRatio:1,child:GridView.count(crossAxisCount:4,physics:const NeverScrollableScrollPhysics(),children:List.generate(16,(i){
            final color=(i==puzzle.oddIndex?puzzle.odd:puzzle.base).toColor();
            return Padding(padding:const EdgeInsets.all(3),child:Semantics(button:true,label:'Плитка ${i+1}',child:InkWell(key:ValueKey('shade-$i'),onTap:locked?null:()=>answer(i==puzzle.oddIndex),borderRadius:BorderRadius.circular(10),child:AnimatedContainer(duration:const Duration(milliseconds:180),decoration:BoxDecoration(borderRadius:BorderRadius.circular(10),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[color,Color.lerp(color,Colors.black,.13)!]),border:Border.all(color:locked && i==puzzle.oddIndex?ValleyColors.gold:Colors.white24,width:locked && i==puzzle.oddIndex?2:1))))));
          })))),
        ]);
      case 'crystal':
        const crystalColors=[Color(0xffc691ed),Color(0xff70cdd9),Color(0xffffc879),Color(0xfff28baf)];
        return Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          Flexible(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(answerReady?'Повтори маршрут':'Запомни маршрут',textAlign:TextAlign.center,style:const TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.bold)),const SizedBox(height:6),Text('Шагов: ${crystalSequence.steps.length}',textAlign:TextAlign.center),if(answerReady) Text('Введено: $crystalCursor',textAlign:TextAlign.center,style:const TextStyle(color:ValleyColors.muted))])),
          const SizedBox(width:12),
          Flexible(flex:3,child:AspectRatio(aspectRatio:1,child:GridView.count(crossAxisCount:2,physics:const NeverScrollableScrollPhysics(),children:List.generate(4,(i){
            final lit=crystalLit==i; final color=crystalColors[i];
            return Padding(padding:const EdgeInsets.all(4),child:Semantics(button:true,label:'Кристалл ${i+1}',enabled:answerReady,child:InkWell(key:ValueKey('crystal-$i'),onTap:answerReady?()=>crystalTap(i):null,borderRadius:BorderRadius.circular(16),child:AnimatedContainer(duration:const Duration(milliseconds:160),alignment:Alignment.center,decoration:BoxDecoration(borderRadius:BorderRadius.circular(16),gradient:RadialGradient(colors:[color.withValues(alpha:lit?1:.55),const Color(0xff35234e)]),border:Border.all(color:lit?Colors.white:color,width:lit?3:1),boxShadow:lit?[BoxShadow(color:color.withValues(alpha:.8),blurRadius:20)]:[]),child:Text('✦',style:TextStyle(color:lit?Colors.white:color,fontSize:42,shadows:lit?const [Shadow(color:Colors.white,blurRadius:14)]:[]))))));
          })))),
        ]);
      case 'orbit':
        final width=min(520.0,box.maxWidth);final cell=width/5;final diameter=min(58.0,cell-8);
        return Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(answerReady?'Выбери кристалл, за которым следил':'Следи за отмеченным кристаллом',textAlign:TextAlign.center),const SizedBox(height:4),SizedBox(width:width,height:130,child:Stack(children:List.generate(5,(id)=>AnimatedPositioned(duration:const Duration(milliseconds:300),curve:Curves.easeInOut,left:order.indexOf(id)*cell+(cell-diameter)/2,top:liftedA==id?0:liftedB==id?70:35,child:InkWell(onTap:answerReady?()=>answer(id==target):null,borderRadius:BorderRadius.circular(40),child:Container(width:diameter,height:diameter,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[showTarget&&id==target?ValleyColors.gold:const Color(0xffa88bd2),const Color(0xff51406f)]),border:Border.all(color:showTarget&&id==target?Colors.white:ValleyColors.border,width:2)),child:const Text('◇',style:TextStyle(fontSize:27,color:Colors.white))))))))]);
      case 'echo':
        return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
          AnimatedContainer(duration:const Duration(milliseconds:180),width:74,height:74,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[signal?ValleyColors.gold:const Color(0xffa48bc8),const Color(0xff44315c)]),border:Border.all(color:signal?Colors.white:ValleyColors.border),boxShadow:signal?const [BoxShadow(color:Color(0xaae8c76b),blurRadius:22)]:[]),child:Text(signal?'♫':'♪',style:const TextStyle(fontSize:36,color:Colors.white))),
          const SizedBox(height:6),const Text('Два восходящих тона — нажми. Один тон — пропусти.',textAlign:TextAlign.center),const SizedBox(height:8),FilledButton(onPressed:tapSignal,child:const Text('ПЕРЕХВАТИТЬ')),
        ]);
      case 'wind':
        const arrows=['↑','→','↓','←'];
        return Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Text('Следуй яркому порыву. Бледные стрелки отвлекают.'),const SizedBox(height:4),
          Expanded(child:Center(child:Listener(key:const ValueKey('wind-pad'),onPointerDown:(e)=>pointer=e.position,onPointerUp:(e){if(pointer==null)return;final delta=e.position-pointer!;pointer=null;if(delta.distance<35){answer(false);return;}final dir=delta.dx.abs()>delta.dy.abs()?(delta.dx>0?1:3):(delta.dy>0?2:0);answer(dir==target);},onPointerCancel:(_)=>pointer=null,
            child:Container(width:min(320.0,box.maxWidth),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff3b285d),Color(0xff664b85)]),borderRadius:BorderRadius.circular(20),border:Border.all(color:ValleyColors.border)),child:Stack(alignment:Alignment.center,children:[
              const Positioned(left:25,top:10,child:Text('↗',style:TextStyle(fontSize:35,color:Color(0x668fadd0)))),
              const Positioned(right:25,bottom:10,child:Text('↙',style:TextStyle(fontSize:35,color:Color(0x668fadd0)))),
              Text(arrows[target],style:const TextStyle(fontSize:78,color:ValleyColors.gold,shadows:[Shadow(color:ValleyColors.gold,blurRadius:18)])),
            ]))))),const SizedBox(height:6),TweenAnimationBuilder<double>(key:ValueKey(round),tween:Tween(begin:1,end:0),duration:Duration(milliseconds:windLimit),builder:(_,value,__)=>LinearProgressIndicator(value:value,color:ValleyColors.gold)),
        ]);
      case 'schulte':
        return Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          Flexible(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('Найди: $next',style:const TextStyle(fontSize:18,color:ValleyColors.gold,fontWeight:FontWeight.bold)),Text('Ошибки: $errors'),const Text('По порядку',style:TextStyle(color:ValleyColors.muted))])),
          Flexible(flex:3,child:AspectRatio(aspectRatio:1,child:GridView.count(crossAxisCount:5,physics:const NeverScrollableScrollPhysics(),children:order.map((n)=>Padding(padding:const EdgeInsets.all(2),child:InkWell(borderRadius:BorderRadius.circular(8),onTap:n<next?null:(){if(n==next){correct++;reaction();onset=stopwatch.elapsedMilliseconds;widget.play('correct');next++;if(next>25){finish();return;}}else{errors++;widget.play('error');feedback='Следующее число: $next';}setState((){});},child:AnimatedContainer(duration:const Duration(milliseconds:180),alignment:Alignment.center,decoration:BoxDecoration(color:n<next?const Color(0xff383249):const Color(0xff67518a),borderRadius:BorderRadius.circular(8),border:Border.all(color:n<next?Colors.transparent:ValleyColors.border)),child:Text('$n',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:n<next?ValleyColors.muted:Colors.white)))))).toList()))),
        ]);
      case 'stroop': const names=['КРАСНЫЙ','СИНИЙ','ЗЕЛЁНЫЙ','ЖЁЛТЫЙ'];const labels=['Красный','Синий','Зелёный','Жёлтый'];const colors=[Color(0xfff05a72),Color(0xff57a8f4),Color(0xff4bd49a),Color(0xffffce61)];return Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Text('Выбери цвет букв, а не слово'),Text(names[word],style:TextStyle(fontSize:34,fontWeight:FontWeight.bold,color:colors[ink])),Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:4,children:List.generate(4,(i)=>OutlinedButton.icon(onPressed:()=>answer(i==ink),style:OutlinedButton.styleFrom(foregroundColor:ValleyColors.text,backgroundColor:const Color(0xff493562),side:const BorderSide(color:ValleyColors.border),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),icon:Icon(Icons.circle,color:colors[i],size:20),label:Text(labels[i]))))]);
      default:
        final moon=target==1;
        return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
          const Text('Нажми на луну ☾ · Пропусти метеор ◆',textAlign:TextAlign.center),
          Expanded(child:Center(child:InkWell(onTap:tapSignal,borderRadius:BorderRadius.circular(80),child:AnimatedContainer(key:ValueKey(round),duration:const Duration(milliseconds:250),width:110,height:110,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[moon?const Color(0xff84ded0):const Color(0xffe27998),const Color(0xff3a2758)]),border:Border.all(color:moon?Colors.tealAccent:Colors.pinkAccent,width:2),boxShadow:[BoxShadow(color:(moon?Colors.tealAccent:Colors.pinkAccent).withValues(alpha:.35),blurRadius:20)]),child:Text(moon?'☾':'◆',style:const TextStyle(fontSize:65,color:Colors.white)))))),
        ]);

    }
  }
}
