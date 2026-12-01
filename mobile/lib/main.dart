import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'model.dart';
import 'games.dart';
import 'effects.dart';
import 'app_theme.dart';
import 'profile_dialog.dart';

final RouteObserver<ModalRoute<dynamic>> homeRouteObserver = RouteObserver<ModalRoute<dynamic>>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  final state=ValleyState(await SharedPreferences.getInstance())..load();
  runApp(ValleyApp(state: state));
}

class ValleyApp extends StatefulWidget {
  const ValleyApp({super.key, required this.state});
  final ValleyState state;
  @override State<ValleyApp> createState()=>_ValleyAppState();
}
class _ValleyAppState extends State<ValleyApp> with WidgetsBindingObserver {
  final AudioPlayer music=AudioPlayer();
  final AudioPlayer effect=AudioPlayer();
  ValleyState get s=>widget.state;
  @override void initState(){super.initState(); WidgetsBinding.instance.addObserver(this); s.addListener(syncMusic); syncMusic();}
  bool musicPlaying=false, foreground=true, disposed=false;
  Future<void> musicQueue = Future.value();
  void syncMusic() {
    // Serialize transitions so a quick mute/background event cannot race
    // an asynchronous player startup and leave music playing in the background.
    musicQueue = musicQueue.then((_) async {
      if (disposed) return;
      if (s.music && foreground && !musicPlaying) {
        await music.setReleaseMode(ReleaseMode.loop);
        if (disposed || !s.music || !foreground) return;
        await music.play(AssetSource('audio/valley_music.wav'), volume: .35);
        musicPlaying = true;
      } else if ((!s.music || !foreground) && musicPlaying) {
        await music.pause();
        musicPlaying = false;
      }
    }).catchError((Object _) { musicPlaying = false; });
  }
  void play(String name) {
    if (!s.sound || !foreground || disposed) return;
    effect.stop().then((_) async {
      if (s.sound && foreground && !disposed) {
        await effect.play(AssetSource('audio/$name.wav'), volume: .65);
      }
    }).catchError((Object _) {});
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) effect.stop();
    syncMusic();
  }
  @override void dispose(){disposed=true; WidgetsBinding.instance.removeObserver(this); s.removeListener(syncMusic); music.dispose(); effect.dispose(); super.dispose();}
  @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false, title:'Лунная долина', theme:valleyTheme(), navigatorObservers: [homeRouteObserver], home: Home(s:s, play:play));
}

class Home extends StatefulWidget {
  const Home({super.key, required this.s, required this.play, this.idleDelay = const Duration(seconds: 15)});
  final ValleyState s;
  final void Function(String) play;
  final Duration idleDelay;
  @override State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with RouteAware, WidgetsBindingObserver, SingleTickerProviderStateMixin {
  ValleyState get s => widget.s;
  void Function(String) get play => widget.play;
  Timer? _idleTimer;
  late final AnimationController _petPulse;
  bool _hidden = false, _routeActive = true, _foreground = true;
  ModalRoute<dynamic>? _route;

  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _petPulse = AnimationController(vsync:this,duration:const Duration(milliseconds:600));
    _scheduleIdle();
  }
  @override void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _route) {
      if (_route != null) homeRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) homeRouteObserver.subscribe(this, route);
    }
  }
  void _scheduleIdle() {
    _idleTimer?.cancel();
    if (!_routeActive || !_foreground || _hidden) return;
    _idleTimer = Timer(widget.idleDelay, () {
      if (mounted && _routeActive && _foreground) setState(() => _hidden = true);
    });
  }
  void _showInterface() {
    if (_hidden) setState(() => _hidden = false);
    _scheduleIdle();
  }
  @override void didPushNext() { _routeActive = false; _idleTimer?.cancel(); }
  @override void didPopNext() { _routeActive = true; _showInterface(); }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) { if (_routeActive) _showInterface(); } else { _idleTimer?.cancel(); }
  }
  @override void dispose() {
    _idleTimer?.cancel();
    _petPulse.dispose();
    homeRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  Widget _hud(Widget child) => IgnorePointer(
    ignoring: _hidden,
    child: ExcludeSemantics(excluding: _hidden, child: AnimatedOpacity(
      opacity: _hidden ? 0 : 1, duration: const Duration(milliseconds: 450), child: child)),
  );
  void _petInteraction() {
    s.affection++; s.update();
    _petPulse.forward(from:0);
    play(s.affection.isEven ? 'pet_happy' : 'pet_cuddle');
    if (!_hidden) _scheduleIdle();
  }
  void page(BuildContext context, String title, Widget child) { play('soft_ui'); showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:title,child:child)); }
  void message(BuildContext c,String text) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(text),duration:const Duration(seconds:2)));
  void open(BuildContext context,String section) {
    Widget content() => AnimatedBuilder(animation:s,builder:(context,_) {
      Widget row(String icon,String title,String subtitle,Widget action)=>Card(child:ListTile(leading:Text(icon,style:const TextStyle(fontSize:28)),title:Text(title),subtitle:Text(subtitle),trailing:action));
      Widget button(String text,VoidCallback fn)=>FilledButton(onPressed:fn,child:Text(text));
      switch(section) {
        case 'Игры': return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          const Padding(padding:EdgeInsets.only(bottom:8),child:Text('Выбери тренировку. Правила появятся перед началом.',style:TextStyle(color:ValleyColors.muted))),
          ...games.map((g)=>Card(margin:const EdgeInsets.only(bottom:8),child:InkWell(borderRadius:BorderRadius.circular(14),onTap:(){Navigator.pop(context); Navigator.push(context,MaterialPageRoute(builder:(_)=>GameScreen(state:s,game:g,play:play)));},child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[
            Container(width:48,height:48,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,color:const Color(0xff4c3668),border:Border.all(color:ValleyColors.gold)),child:Text(g.icon,style:const TextStyle(fontSize:25,color:ValleyColors.gold))),
            const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(g.title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),Text(g.description,style:const TextStyle(color:ValleyColors.muted,fontSize:13)),Text(g.tag,style:const TextStyle(color:Color(0xffb6e7df),fontSize:12,fontWeight:FontWeight.bold))])),const Icon(Icons.chevron_right,color:ValleyColors.gold),
          ]))))),
        ]);
        case 'Коллекция': return Wrap(spacing:8,runSpacing:8,children:pets.map((p){final owned=s.owned.contains(p.id); final data=s.petData(p.id); return SizedBox(width:150,child:Card(child:InkWell(onTap:(){if(!owned){message(context,'Этот дух пока скрыт в яйце');return;} s.activePet=p.id;s.update();Navigator.pop(context);},child:Column(children:[Image.asset(p.image(owned?(data['stage'] as int? ?? 0):0),height:100),Text(p.name),Text(rarityNames[p.rarity]!),Text(owned?'Ур. ${data['level']} · форма ${(data['stage'] as int)+1}/3':'Пока не найден',style:const TextStyle(fontSize:11)),if(p.id==s.activePet) const Text('Выбран',style:TextStyle(color:Colors.amberAccent))]))));}).toList());
        case 'Призыв': return LayoutBuilder(builder:(context,box) {
          final preview=Column(mainAxisSize:MainAxisSize.min,children:[Container(height:130,width:180,decoration:const BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[Color(0x66e8c76b),Colors.transparent])),child:Image.asset(s.eggImage,fit:BoxFit.contain)),Text('${rarityNames[eggRarities[s.tier]]} · ${s.eggs} яиц',style:const TextStyle(color:ValleyColors.gold,fontWeight:FontWeight.bold)),Text('Прогресс ${s.hits} / ${eggActions[s.tier]}',style:const TextStyle(color:ValleyColors.muted))]);
          final details=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('Пробуждение духа',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),const SizedBox(height:6),const Text('Один тап или свайп — один удар. На пороге яйцо может улучшиться или вылупиться.',style:TextStyle(color:ValleyColors.muted)),const SizedBox(height:8),LinearProgressIndicator(value:s.hits/eggActions[s.tier],backgroundColor:const Color(0xff4c3b62),color:ValleyColors.gold),const SizedBox(height:8),Text('Шанс улучшения: ${eggChances[s.tier]}%'),const SizedBox(height:8),Wrap(spacing:8,runSpacing:8,children:[button('Купить · 60 ♦',(){if(!s.buyEgg()) message(context,'Нужно 60 кристаллов');}),if(s.eggs>0) button('Начать открытие',(){Navigator.pop(context); Navigator.push(context,MaterialPageRoute(builder:(_)=>EggScreen(s:s,play:play)));})])]);
          if(box.maxWidth<450) return Column(children:[preview,const SizedBox(height:12),details]);
          return Row(crossAxisAlignment:CrossAxisAlignment.center,children:[preview,const SizedBox(width:20),Expanded(child:details)]);
        });
        case 'Магазин': return Column(children:[row('🥚','Серебряное яйцо','Может улучшиться до мифического',button('60 ♦',(){if(!s.buyEgg()) message(context,'Нужно 60 кристаллов');})),row('✨','Пыль сияния','Косметический предмет',button('30 ♦',(){if(s.gems<30){message(context,'Не хватает кристаллов');return;}s.gems-=30;s.inventory['trail']=(s.inventory['trail']??0)+1;s.update();})),row('🏮','Лунный фонарь','Декоративный предмет',button('180 ◉',(){if(s.coins<180){message(context,'Не хватает монет');return;}s.coins-=180;s.inventory['lantern']=(s.inventory['lantern']??0)+1;s.update();}))]);
        case 'Инвентарь': return Column(children:[Text('Яиц: ${s.eggs}'),...['trail','lantern','evolutionStone'].where((k)=>(s.inventory[k]??0)>0).map((k)=>row('✨',{'trail':'Пыль сияния','lantern':'Лунный фонарь','evolutionStone':'Камень эволюции'}[k]!, 'Количество: ${s.inventory[k]}',k=='evolutionStone'?const SizedBox.shrink():button('Применить',(){s.inventory[k]--;s.inventory['active_$k']=true;s.update();message(context,'Предмет применён');}))),if(s.inventory.isEmpty) const Text('Купленные предметы будут храниться здесь.')]);
        case 'Эволюция': final data=s.petData(s.activePet); final stage=data['stage'] as int; final level=data['level'] as int; final next=stage==0?33:66; return Column(children:[Image.asset(s.pet.image(stage),height:130),Text('${s.pet.name} · уровень $level · форма ${stage+1}/3'),Text(stage==2?'Достигнута последняя форма':'Следующая форма: уровень $next и камень эволюции'),if(stage<2) button('Эволюция',(){if(level<next || (s.inventory['evolutionStone']??0)<1){message(context,'Нужны уровень $next и камень эволюции');return;} data['stage']=stage+1;s.progress[s.activePet]=data;s.inventory['evolutionStone']--;s.update();})]);
        case 'Задания': final tasks=[('games','Заверши 3 тренировки',s.gamesPlayed,3,'20 ♦'),('accuracy','Точность от 80%',s.lastAccuracy,80,'100 ◉'),('pet','Погладь духа 5 раз',s.affection,5,'10 ♦')]; return Column(children:tasks.map((t)=>row('✦',t.$2,'${min(t.$3,t.$4)} / ${t.$4} · ${t.$5}',s.claimedQuests.contains(t.$1)?const Text('Получено'):FilledButton(onPressed:t.$3<t.$4?null:(){s.claimedQuests.add(t.$1);if(t.$1=='games')s.gems+=20; if(t.$1=='accuracy')s.coins+=100; if(t.$1=='pet')s.gems+=10;s.update();},child:const Text('Забрать')))).toList());
        case 'Достижения': final list=[('Первый шаг',s.gamesPlayed>=1),('Следопыт',s.gamesPlayed>=10),('Точный ответ',s.lastAccuracy>=90),('Собиратель',s.owned.length>=5),('Мифический след',s.owned.any((id)=>id=='kitsune'||id=='fenrir'))]; return Column(children:list.map((x)=>row(x.$2?'🏆':'🔒',x.$1,x.$2?'Получено':'Ещё впереди',const SizedBox.shrink())).toList());
        case 'Аналитика': final avg=s.history.isEmpty?0:(s.history.map((h)=>h['accuracy'] as int).reduce((a,b)=>a+b)/s.history.length).round(); return Column(children:[Text('Игр: ${s.gamesPlayed}    Средняя точность: ${s.history.isEmpty?'—':'$avg%'}    Лучшая реакция: ${s.bestReaction==0?'—':'${s.bestReaction} мс'}'),if(s.history.isEmpty) const Text('История появится после первой тренировки.'),...s.history.take(8).map((h)=>row('✦',h['title'],'Ошибок: ${h['errors']} · ${h['avg']} мс',Text('${h['accuracy']}%')))]);
        case 'Настройки': return Column(children:[SwitchListTile(title:const Text('Музыка долины'),value:s.music,onChanged:(v){s.music=v;s.update();}),SwitchListTile(title:const Text('Звуковые эффекты'),value:s.sound,onChanged:(v){s.sound=v;s.update();}),SwitchListTile(title:const Text('Частицы и лепестки'),value:s.particles,onChanged:(v){s.particles=v;s.update();}),const Text('Прогресс хранится на этом устройстве.'),TextButton(onPressed:() async {final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Удалить прогресс?'),content:const Text('Это действие нельзя отменить.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Отмена')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Удалить'))]));if(yes==true){s.reset(); if(context.mounted){Navigator.pop(context); message(context,'Прогресс сброшен');}}},child:const Text('Сбросить локальный прогресс'))]);
        case 'Почта': return row('🎁','Подарок долины','10 кристаллов',s.mailClaimed?const Text('Получено'):button('Забрать',(){s.mailClaimed=true;s.gems+=10;s.update();}));
        case 'Календарь': return row('🌱','Приветственный бонус','50 монет',s.dailyClaimed?const Text('Получено'):button('Забрать',(){s.dailyClaimed=true;s.coins+=50;s.update();}));
        case 'События': return StreamBuilder<DateTime>(stream:Stream.periodic(const Duration(seconds:30),(_)=>DateTime.now()),initialData:DateTime.now(),builder:(context,snapshot) {
          final now=snapshot.data ?? DateTime.now(); final festival=FestivalWindow(now); final count=min(3,s.festivalGames(now)); final claimed=s.festivalClaimed==festival.key;
          return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(festival.active?'Лунный фестиваль идёт':'Фестиваль завершён',style:const TextStyle(fontSize:22,color:ValleyColors.gold,fontWeight:FontWeight.bold)),
            Text('${festival.active?'До конца':'Следующий фестиваль через'}: ${festivalCountdown(festival.deadline.difference(now))}',style:const TextStyle(color:ValleyColors.muted)),
            const SizedBox(height:12),
            Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('🌙  Лунные искры',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),const Text('Пройди 3 тренировки во время фестиваля',style:TextStyle(color:ValleyColors.muted)),const SizedBox(height:8),LinearProgressIndicator(value:count/3,color:ValleyColors.gold),const SizedBox(height:8),Text('$count / 3 · награда: 20 ♦'),const SizedBox(height:8),if(claimed) const Text('Награда получена',style:TextStyle(color:ValleyColors.gold)) else FilledButton(onPressed:festival.active && count>=3?(){if(s.claimFestival(DateTime.now())) play('reward');}:null,child:const Text('Забрать награду'))]))),
          ]);
        });
        default: return const SizedBox.shrink();
      }
    });
    page(context,section,content());
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:s,builder:(context,_) {
    final hour=DateTime.now().hour; final day=hour>=5&&hour<17;
    return Scaffold(body:Listener(onPointerDown: (_) { if (!_hidden) _scheduleIdle(); }, child:Stack(fit:StackFit.expand,children:[Image.asset('assets/backgrounds/${day?'sunlit_valley.png':'sakura_valley.jpg'}',fit:BoxFit.cover),Container(decoration:BoxDecoration(gradient:RadialGradient(radius:1.1,colors:[Colors.transparent,Colors.black.withValues(alpha:.52)]))),if(s.particles) const SparkleField(),if(s.inventory['active_lantern']==true) const Positioned(right:20,bottom:70,child:Text('🏮',style:TextStyle(fontSize:36))),if(s.inventory['active_trail']==true) const Positioned(left:120,bottom:80,child:Text('✨',style:TextStyle(fontSize:30))),Positioned.fill(child: GestureDetector(key: const ValueKey('background'), behavior: HitTestBehavior.opaque, onTap: _showInterface)),SafeArea(child:LayoutBuilder(builder:(context,box)=>Stack(children:[
      Positioned(top:4,left:8,right:8,child:_hud(Row(children:[IconButton(onPressed:()=>_profile(context),icon:CircleAvatar(backgroundImage:AssetImage(s.avatar))),Expanded(child:GestureDetector(onTap:()=>_profile(context),child:Text('${s.name} ✎  ·  УР. ${s.playerLevel}\n${s.playerXp} / ${100+s.playerLevel*25} XP',style:const TextStyle(fontWeight:FontWeight.bold,shadows:[Shadow(blurRadius:5)])))),ResourceCapsule(icon:'coin_icon.png',value:s.coins,onTap:()=>open(context,'Магазин')),const SizedBox(width:4),ResourceCapsule(icon:'gem_icon.png',value:s.gems,onTap:()=>open(context,'Магазин')),for(final e in [('Почта',Icons.mail),('Календарь',Icons.calendar_month),('Настройки',Icons.settings)]) IconButton(tooltip:e.$1,onPressed:()=>open(context,e.$1),icon:Icon(e.$2))]))),
      Positioned(left:8,top:60,bottom:65,child:_hud(SingleChildScrollView(child:Column(children:[for(final e in [('События','10_festival.png'),('Задания','11_quests.png'),('Достижения','13_achievements.png'),('Аналитика','14_analytics.png')]) IconAsset(e.$2,()=>open(context,e.$1),width: min(85.0,box.maxWidth*.12))])))),
      Positioned(right:8,top:60,width:min(170.0,box.maxWidth*.23),child:_hud(Column(children:[IconAsset('16_event_banner.png',()=>open(context,'Призыв'),width:170),Card(child:Padding(padding:const EdgeInsets.all(8),child:Text('ТВОЙ ПРОГРЕСС\n${s.gamesPlayed} игр · ${s.gamesPlayed==0?'—':'${s.lastAccuracy}%'} точность',textAlign:TextAlign.center)))]))),
      Positioned(left:box.maxWidth*.26,right:box.maxWidth*.26,top:55,bottom:55,child:Column(children:[Expanded(child:LayoutBuilder(builder:(context, constraints) => Center(child: GestureDetector(key:const ValueKey('pet'), onTap:_petInteraction, onPanEnd:(_) => _petInteraction(), child:SizedBox.square(dimension:min(constraints.maxWidth, constraints.maxHeight), child:Stack(alignment:Alignment.center,children:[Positioned(bottom:10,left:35,right:35,child:Container(height:18,decoration:BoxDecoration(borderRadius:BorderRadius.circular(50),gradient:RadialGradient(colors:[Colors.black.withValues(alpha:.42),Colors.transparent])))),AnimatedBuilder(animation:_petPulse,builder:(context,child)=>Transform.scale(scale:1+sin(_petPulse.value*pi)*.07,child:child),child:Image.asset(s.pet.image(s.stage),fit:BoxFit.contain)),if(s.particles) SparkleBurst(animation:_petPulse,color:const Color(0xffffd5ea))])))))),_hud(Column(children:[Text(s.pet.name,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:Colors.amberAccent,shadows:[Shadow(blurRadius:8)])),Text('${rarityNames[s.pet.rarity]} дух · Ур. ${s.petData(s.activePet)['level']} · Форма ${s.stage+1}/3',style:const TextStyle(shadows:[Shadow(blurRadius:8)]))]))])),
      Positioned(bottom:0,left:8,right:min(128.0,box.maxWidth*.19)+12,child:_hud(Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(final e in [('Коллекция','19_collection.png'),('Магазин','20_shop.png'),('Игры','21_games.png'),('Инвентарь','22_inventory.png'),('Эволюция','23_evolution.png')]) Flexible(child:IconAsset(e.$2,()=>open(context,e.$1),width:100))]))),
      Positioned(right:8,bottom:4,child:_hud(IconAsset('24_play.png',()=>open(context,'Игры'),width:min(120.0,box.maxWidth*.17)))),
    ]))) ])));
  });
  void _profile(BuildContext context) { play('soft_ui'); showDialog<void>(context:context,builder:(_)=>ProfileDialog(state:s)); }
}
class IconAsset extends StatelessWidget {const IconAsset(this.asset,this.onTap,{super.key,this.width=75}); final String asset;final VoidCallback onTap;final double width; @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:Image.asset('assets/ui/$asset',width:width,fit:BoxFit.contain));}
