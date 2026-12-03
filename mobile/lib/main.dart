import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'model.dart';
import 'games.dart';
import 'effects.dart';
import 'app_theme.dart';
import 'ornate_ui.dart';
import 'profile_dialog.dart';
import 'journey_screen.dart';
import 'registration_screen.dart';
import 'feature_scenes.dart';
import 'loading_screen.dart';
import 'music_controller.dart';
import 'training_music_scope.dart';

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
  late final MusicController music;
  final AudioPlayer effect=AudioPlayer();
  StreamSubscription<void>? _effectDone;
  Timer? _duckFallback;
  int _effectRequest=0;
  Future<void> _effectQueue=Future.value();
  ValleyState get s=>widget.state;
  bool loading=true, foreground=true, disposed=false;
  static const _streakChannel=MethodChannel('lunar_valley/streak_icon');
  int? lastIconDeadline;
  void syncStreakIcon() {
    if(defaultTargetPlatform!=TargetPlatform.android) return;
    final deadline=s.streakDeadline?.millisecondsSinceEpoch ?? 0;
    if(deadline==lastIconDeadline) return;
    lastIconDeadline=deadline;
    _streakChannel.invokeMethod<void>('setDeadline',{'deadline':deadline}).catchError((Object _) {lastIconDeadline=null;});
  }
  @override void initState(){
    super.initState();
    music=MusicController(PlayerMusicOutput(),chooseBackgroundTrack(Random()));
    _effectDone=effect.onPlayerComplete.listen((_) { _duckFallback?.cancel(); music.setDucked(false); });
    WidgetsBinding.instance.addObserver(this); s.addListener(syncMusic); s.addListener(syncStreakIcon); s.recordDailyLogin(DateTime.now()); syncStreakIcon(); syncMusic();
  }
  void syncMusic() { music.synchronize(loading:loading,enabled:s.music,foreground:foreground); }
  void setTrainingMusic(bool playing) { music.setTraining(playing); }
  void finishLoading() {
    if(!mounted || !loading) return;
    setState(()=>loading=false);
    syncMusic();
  }
  void play(String name) {
    if (!s.sound || !foreground || disposed) return;
    final request=++_effectRequest;
    _duckFallback?.cancel();
    music.setDucked(true);
    // Game effects must not steal Android audio focus from our music player.
    _effectQueue=_effectQueue.then((_) async {
      await effect.stop();
      if(disposed || !s.sound || !foreground || request!=_effectRequest) return;
      await effect.play(AssetSource('audio/$name.wav'), volume: .65,
        ctx: AudioContext(android:const AudioContextAndroid(audioFocus:AndroidAudioFocus.none)));
      if(request==_effectRequest && !disposed) {
        _duckFallback=Timer(const Duration(seconds:4),(){ if(!disposed && request==_effectRequest) music.setDucked(false); });
      }
    }).catchError((Object _) { if(request==_effectRequest && !disposed) music.setDucked(false); });
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) { _effectRequest++; _duckFallback?.cancel(); effect.stop(); music.setDucked(false); } else { s.recordDailyLogin(DateTime.now()); lastIconDeadline=null; syncStreakIcon(); }
    syncMusic();
  }
  @override void dispose(){disposed=true; _duckFallback?.cancel(); _effectDone?.cancel(); WidgetsBinding.instance.removeObserver(this); s.removeListener(syncMusic); s.removeListener(syncStreakIcon); music.dispose(); effect.dispose(); super.dispose();}
  @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false, title:'Лунная долина', theme:valleyTheme(), navigatorObservers: [homeRouteObserver], builder:(context,child)=>TrainingMusicScope(onTrainingChanged:setTrainingMusic,onShopChanged:music.setShop,child:child!), home: AnimatedBuilder(animation:s,builder:(context,_)=>loading ? LoadingScreen(onReady:finishLoading,particles:s.particles) : (s.profileRegistered ? Home(s:s, play:play) : RegistrationScreen(state:s))));
}

class Home extends StatefulWidget {
  const Home({super.key, required this.s, required this.play, this.idleDelay = const Duration(seconds: 15)});
  final ValleyState s;
  final void Function(String) play;
  final Duration idleDelay;
  @override State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with RouteAware, WidgetsBindingObserver, TickerProviderStateMixin {
  ValleyState get s => widget.s;
  void Function(String) get play => widget.play;
  Timer? _idleTimer;
  Timer? _worldClock;
  late final AnimationController _petPulse;
  late final AnimationController _petIdle;
  bool _hidden = false, _routeActive = true, _foreground = true;
  ModalRoute<dynamic>? _route;

  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _petPulse = AnimationController(vsync:this,duration:const Duration(milliseconds:600));
    _petIdle = AnimationController(vsync:this,duration:const Duration(seconds:4))..repeat();
    _worldClock = Timer.periodic(const Duration(minutes:1), (_) { if (mounted && _foreground) setState(() {}); });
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
    _worldClock?.cancel();
    _petPulse.dispose();
    _petIdle.dispose();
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
  void page(BuildContext context, String title, Widget child) { play('soft_ui'); final shop=title=='Магазин'?TrainingMusicScope.maybeOf(context)?.onShopChanged:null;shop?.call(true);showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:title,child:child)).whenComplete(()=>shop?.call(false)); }
  void message(BuildContext c,String text) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    content:Text(text,style:const TextStyle(color:ValleyColors.text)),duration:const Duration(seconds:2),
    behavior:SnackBarBehavior.floating,backgroundColor:ValleyColors.panelTop,
    shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:const BorderSide(color:ValleyColors.border)),
  ));
  void open(BuildContext context,String section) {
    if(section=='Призыв') {
      play('soft_ui');
      Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>SummonScreen(state:s,play:play)));
      return;
    }
    if(section=='События') {
      play('soft_ui');
      Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>FestivalScreen(state:s,play:play,onGames:(){
        Navigator.pop(context);
        open(context,'Игры');
      })));
      return;
    }
    Widget content() => AnimatedBuilder(animation:s,builder:(context,_) {
      Widget row(String icon,String title,String subtitle,Widget action)=>Card(child:ListTile(leading:Text(icon,style:const TextStyle(fontSize:28)),title:Text(title),subtitle:Text(subtitle),trailing:action));
      Widget button(String text,VoidCallback fn)=>FilledButton(onPressed:fn,child:Text(text));
      switch(section) {
        case 'Игры': return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          const Padding(padding:EdgeInsets.only(bottom:8),child:Text('Выбери тренировку. Правила появятся перед началом.',style:TextStyle(color:ValleyColors.muted))),
          ...games.map((g)=>_GameChoiceCard(game:g,particles:s.particles,onTap:(){Navigator.pop(context);Navigator.push(context,MaterialPageRoute(builder:(_)=>GameScreen(state:s,game:g,play:play)));})),
        ]);
        case 'Коллекция': return Wrap(spacing:8,runSpacing:8,children:pets.where((p)=>p.summonable || s.owned.contains(p.id)).map((p){final owned=s.owned.contains(p.id); final data=s.petData(p.id); return SizedBox(width:150,child:Card(child:InkWell(onTap:(){if(!owned){message(context,'Этот дух пока скрыт в яйце');return;} s.activePet=p.id;s.update();Navigator.pop(context);},child:Column(children:[Image.asset(p.image(owned?(data['stage'] as int? ?? 0):0),height:100),Text(p.name),Text(rarityNames[p.rarity]!),Text(owned?'Ур. ${data['level']} · форма ${(data['stage'] as int)+1}/${p.formCount}':'Пока не найден',style:const TextStyle(fontSize:11)),if(p.id==s.activePet) const Text('Выбран',style:TextStyle(color:Colors.amberAccent))]))));}).toList());

        case 'Магазин': return Column(children:[
          row('💎','Донат и обмен','Тестовые начисления · реальных платежей нет',button('Открыть',()=>open(context,'Донат'))),

          row('🥚','Серебряное яйцо','Может улучшиться до мифического',button('60 ♦',(){if(!s.buyEgg()) message(context,'Нужно 60 кристаллов');})),
          row('❄','Заморозка серии','Автоматически защищает один пропущенный день',button('40 ♦',(){if(!s.buyItem('streakFreeze',40))message(context,'Нужно 40 кристаллов');})),
          for(final item in [('xp15','Ускоритель ×1,5',40),('xp2','Ускоритель ×2',70),('xp3','Ускоритель ×3',120)]) row('⚡',item.$2,'Опыт игрока и питомца · 1 час',button('${item.$3} ♦',(){if(!s.buyItem(item.$1,item.$3))message(context,'Не хватает кристаллов');})),
        ]);
        case 'Донат': return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          const Text('Тестовый раздел: настоящих платежей нет. Начисления бесплатны и хранятся только на этом устройстве.',style:TextStyle(color:ValleyColors.muted)),
          row('💎','Тестовые кристаллы','Без оплаты',button('+100 ♦',(){s.grantTestCurrency(gemsAmount:100);message(context,'Получено 100 кристаллов');})),
          row('🪙','Тестовые монеты','Без оплаты',button('+1000 ◉',(){s.grantTestCurrency(coinsAmount:1000);message(context,'Получено 1000 монет');})),
          row('⇄','Обмен кристаллов','10 кристаллов → 100 монет',button('Обменять',(){if(!s.exchangeGemsForCoins())message(context,'Нужно 10 кристаллов');})),
        ]);
        case 'Инвентарь': return Column(children:[
          Text('Яиц: ${s.eggs}'),
          if(s.currentBoost(DateTime.now())>1) Text('Активен опыт ×${s.currentBoost(DateTime.now())} до ${s.boostExpires.replaceFirst('T',' ').substring(0,16)}'),
          ...['streakFreeze','xp15','xp2','xp3','evolutionStone'].where((k)=>(s.inventory[k] as int? ?? 0)>0).map((k)=>row('✨',{'streakFreeze':'Заморозка серии','xp15':'Ускоритель ×1,5','xp2':'Ускоритель ×2','xp3':'Ускоритель ×3','trail':'Пыль сияния','lantern':'Лунный фонарь','evolutionStone':'Камень эволюции'}[k]!, 'Количество: ${s.inventory[k]}',
            k=='streakFreeze'||k=='evolutionStone'?const SizedBox.shrink():button('Активировать',(){
              final ok=s.useBoost(k,DateTime.now());
              message(context,ok?'Предмет применён':'Дождись окончания активного ускорителя');
            }))),
          if(s.inventory.isEmpty) const Text('Купленные предметы будут храниться здесь.'),
        ]);

        case 'Эволюция': if(s.pet.formCount==1) return Column(children:[Image.asset(s.pet.image(),height:130),Text(s.pet.name),const Text('Для этого духа пока доступна только первая форма.')]); final data=s.petData(s.activePet); final stage=data['stage'] as int; final level=data['level'] as int; final next=stage==0?33:66; return Column(children:[Image.asset(s.pet.image(stage),height:130),Text('${s.pet.name} · уровень $level · форма ${stage+1}/3'),Text(stage==2?'Достигнута последняя форма':'Следующая форма: уровень $next и камень эволюции'),if(stage<2) button('Эволюция',(){if(level<next || (s.inventory['evolutionStone']??0)<1){message(context,'Нужны уровень $next и камень эволюции');return;} data['stage']=stage+1;s.progress[s.activePet]=data;s.inventory['evolutionStone']--;s.update();})]);
        case 'Задания': final tasks=[('games','Заверши 3 тренировки',s.gamesPlayed,3,'20 ♦'),('accuracy','Точность от 80%',s.lastAccuracy,80,'100 ◉'),('pet','Погладь духа 5 раз',s.affection,5,'10 ♦')]; return Column(children:[row('☀','Задание дня','Пройди тренировку · 5 ♦',s.dailyQuestClaimed==s.dayKey(DateTime.now())?const Text('Получено'):FilledButton(onPressed:s.dailyQuestReady(DateTime.now())?(){s.claimDailyQuest(DateTime.now());}:null,child:const Text('Забрать'))),...tasks.map((t)=>row('✦',t.$2,'${min(t.$3,t.$4)} / ${t.$4} · ${t.$5}',s.claimedQuests.contains(t.$1)?const Text('Получено'):FilledButton(onPressed:t.$3<t.$4?null:(){s.claimedQuests.add(t.$1);if(t.$1=='games')s.gems+=20; if(t.$1=='accuracy')s.coins+=100; if(t.$1=='pet')s.gems+=10;s.update();},child:const Text('Забрать'))))]);
        case 'Достижения': final list=[('Первый шаг',s.gamesPlayed>=1),('Следопыт',s.gamesPlayed>=10),('Точный ответ',s.lastAccuracy>=90),('Собиратель',s.owned.length>=5),('Мифический след',s.owned.any((id)=>id=='kitsune'||id=='fenrir'))]; return Column(children:list.map((x)=>row(x.$2?'🏆':'🔒',x.$1,x.$2?'Получено':'Ещё впереди',const SizedBox.shrink())).toList());
        case 'Аналитика': final avg=s.history.isEmpty?0:(s.history.map((h)=>h['accuracy'] as int).reduce((a,b)=>a+b)/s.history.length).round(); return Column(children:[Text('Игр: ${s.gamesPlayed}    Средняя точность: ${s.history.isEmpty?'—':'$avg%'}    Лучшая реакция: ${s.bestReaction==0?'—':'${s.bestReaction} мс'}'),if(s.history.isEmpty) const Text('История появится после первой тренировки.'),...s.history.take(8).map((h)=>row('✦',h['title'],'Ошибок: ${h['errors']} · ${h['avg']} мс',Text('${h['accuracy']}%')))]);
        case 'Настройки': return Column(children:[
          if(const bool.fromEnvironment('VALLEY_ADMIN',defaultValue:false)) row('🛠','Локальный режим разработчика','Не защита аккаунта и не настоящий донат',button('Открыть',()=>open(context,'Админ'))),SwitchListTile(title:const Text('Музыка долины'),value:s.music,onChanged:(v){s.music=v;s.update();}),SwitchListTile(title:const Text('Звуковые эффекты'),value:s.sound,onChanged:(v){s.sound=v;s.update();}),SwitchListTile(title:const Text('Частицы и лепестки'),value:s.particles,onChanged:(v){s.particles=v;s.update();}),const Text('Прогресс хранится на этом устройстве.'),TextButton(onPressed:() async {final yes=await showDialog<bool>(context:context,builder:(c)=>ValleyDialog(title:'Удалить прогресс?',child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('Это действие нельзя отменить.',style:TextStyle(color:ValleyColors.muted)),const SizedBox(height:16),Wrap(alignment:WrapAlignment.end,spacing:12,runSpacing:8,children:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Удалить'))])])));if(yes==true){s.reset(); if(context.mounted){Navigator.pop(context); message(context,'Прогресс сброшен');}}},child:const Text('Сбросить локальный прогресс'))]);
        case 'Админ': if(!const bool.fromEnvironment('VALLEY_ADMIN',defaultValue:false)) return const SizedBox.shrink(); return Column(children:[
          const Text('Локальные инструменты разработчика. Доступны только в сборке с флагом VALLEY_ADMIN.',style:TextStyle(color:ValleyColors.muted)),
          row('💎','Кристаллы','Локальное тестовое начисление',button('+1000 ♦',(){s.grantTestCurrency(gemsAmount:1000);message(context,'Добавлено 1000 кристаллов');})),
          row('🌟','Открыть следующую форму','Для выбранного питомца, без изменения его уровня',button('Открыть',(){message(context,s.unlockNextEvolutionForTesting()?'Форма открыта':'У этого духа нет следующей формы');})),
        ]);
        case 'Почта': return row('🎁','Подарок долины','10 кристаллов',s.mailClaimed?const Text('Получено'):button('Забрать',(){s.mailClaimed=true;s.gems+=10;s.update();}));
        case 'Календарь': return Column(children:[
          row('🔥','Серия входов','${s.loginStreak} дн. · заморозок: ${s.inventory['streakFreeze']??0}',const SizedBox.shrink()),
          if(s.streakDeadline!=null) Text('Сохранить серию до ${s.streakDeadline!.day.toString().padLeft(2,'0')}.${s.streakDeadline!.month.toString().padLeft(2,'0')}.${s.streakDeadline!.year} в 00:00',style:const TextStyle(color:ValleyColors.muted)),
          row('🎁','Семь подарков','День ${s.nextCheckinDay(DateTime.now())} · 5 ♦, 100 ◉, 10 ♦, 150 ◉, 15 ♦, 250 ◉, эпический дух',s.canClaimCheckin(DateTime.now())?button('Забрать',(){s.claimCheckin(DateTime.now());}):const Text('Завтра')),
          row('🌱','Приветственный бонус','50 монет',s.dailyClaimed?const Text('Получено'):button('Забрать',(){s.dailyClaimed=true;s.coins+=50;s.update();})),
        ]);

        default: return const SizedBox.shrink();
      }
    });
    page(context,section,content());
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:s,builder:(context,_) {
    final hour=DateTime.now().hour; final day=hour>=5&&hour<17;
    return Scaffold(body:Listener(onPointerDown: (_) { if (!_hidden) _scheduleIdle(); }, child:Stack(fit:StackFit.expand,children:[Image.asset('assets/backgrounds/${day?'sunlit_valley.png':'sakura_valley.jpg'}',fit:BoxFit.cover),Container(decoration:BoxDecoration(gradient:RadialGradient(radius:1.1,colors:[Colors.transparent,Colors.black.withValues(alpha:.52)]))),if(s.particles) SparkleField(count:18, night:!day),if(s.particles) const WindStreaks(),Positioned.fill(child: GestureDetector(key: const ValueKey('background'), behavior: HitTestBehavior.opaque, onTap: _showInterface)),SafeArea(child:LayoutBuilder(builder:(context,box)=>Stack(children:[
      Positioned(top:4,left:8,right:8,child:_hud(Row(children:[Tooltip(message:'Профиль',child:GestureDetector(key:const ValueKey('profile-avatar'),onTap:()=>_profile(context),child:ProfileAvatarFrame(avatar:s.avatar,size:52))),
        Expanded(child:GestureDetector(onTap:()=>_profile(context),child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.name,overflow:TextOverflow.ellipsis,maxLines:1,style:const TextStyle(fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:5)])),Text('${s.playerXp} / ${100+s.playerLevel*25} XP',overflow:TextOverflow.ellipsis,maxLines:1,style:const TextStyle(fontSize:10,shadows:[Shadow(color:Colors.black,blurRadius:5)]))])))),
        LevelBadge(key:const ValueKey('player-level'),level:s.playerLevel,width:min(115.0,box.maxWidth*.16)),
        ResourceCapsule(icon:'coin_icon.png',value:s.coins,onTap:()=>open(context,'Магазин')),const SizedBox(width:4),ResourceCapsule(icon:'gem_icon.png',value:s.gems,onTap:()=>open(context,'Магазин')),for(final e in [('Почта',Icons.mail),('Календарь',Icons.calendar_month),('Настройки',Icons.settings)]) Stack(clipBehavior:Clip.none,children:[IconButton(tooltip:e.$1,onPressed:()=>open(context,e.$1),icon:Icon(e.$2)),if(e.$1=='Календарь' && s.canClaimCheckin(DateTime.now())) const Positioned(right:4,top:3,child:CircleAvatar(key:ValueKey('checkin-badge'),radius:7,backgroundColor:Colors.red,child:Text('!',style:TextStyle(color:Colors.white,fontSize:9))))])]))),
      Positioned(left:8,top:60,bottom:65,child:_hud(SingleChildScrollView(child:Column(children:[PathButton(onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>JourneyScreen(state:s,play:play)))),for(final e in [('События',Icons.auto_awesome),('Задания',Icons.assignment),('Достижения',Icons.emoji_events),('Аналитика',Icons.bar_chart)]) SidebarButton(label:e.$1,icon:e.$2,showBadge:e.$1=='Задания'?(s.dailyQuestReady(DateTime.now())||(s.gamesPlayed>=3 && !s.claimedQuests.contains('games'))||(s.lastAccuracy>=80 && !s.claimedQuests.contains('accuracy'))||(s.affection>=5 && !s.claimedQuests.contains('pet'))):e.$1=='События'?((s.festivalGames(DateTime.now())>=3 && s.festivalClaimed!=FestivalWindow(DateTime.now()).key)||s.weeklyRewardReady(DateTime.now())):false,onTap:()=>open(context,e.$1),width:min(118.0,box.maxWidth*.18))])))),
      Positioned(right:8,top:60,width:min(170.0,box.maxWidth*.23),child:_hud(Column(children:[IconAsset('16_event_banner.png',()=>open(context,'Призыв'),width:170),Card(child:Padding(padding:const EdgeInsets.all(8),child:Text('ТВОЙ ПРОГРЕСС\n${s.gamesPlayed} игр · ${s.gamesPlayed==0?'—':'${s.lastAccuracy}%'} точность',textAlign:TextAlign.center)))]))),
      Positioned(left:box.maxWidth*.26,right:box.maxWidth*.26,top:55,bottom:55,child:Column(children:[Expanded(child:LayoutBuilder(builder:(context, constraints) => Center(child: SlashEffectOverlay(enabled:s.particles, child:StrokeInteraction(key:const ValueKey('pet'), onStroke:_petInteraction, child:SizedBox.square(dimension:min(constraints.maxWidth, constraints.maxHeight), child:Stack(alignment:Alignment.center,children:[Positioned(bottom:0,left:20,right:20,child:Container(height:16,decoration:BoxDecoration(borderRadius:BorderRadius.circular(50),gradient:RadialGradient(colors:[Colors.black.withValues(alpha:.48),Colors.transparent])))),
        if(s.particles) Positioned.fill(child:IgnorePointer(child:Container(decoration:BoxDecoration(gradient:RadialGradient(radius:.65,colors:[Color(0xffc2a4ff).withValues(alpha:.05+s.stage*.045),Colors.transparent]))))),
        if(s.particles && s.stage>0) Positioned.fill(child:EvolutionHalo(stage:s.stage)),
        Positioned.fill(child:Align(alignment:Alignment.bottomCenter,child:AnimatedBuilder(animation:Listenable.merge([_petPulse,_petIdle]),builder:(context,child)=>Transform.rotate(alignment:Alignment.bottomCenter,angle:sin(_petIdle.value*2*pi)*.018,child:Transform.scale(alignment:Alignment.bottomCenter,scale:1+sin(_petPulse.value*pi)*.05+sin(_petIdle.value*2*pi)*.008,child:child)),child:Image.asset(s.pet.image(s.stage),fit:BoxFit.contain,alignment:Alignment.bottomCenter)))),
        if(s.particles) Positioned.fill(child:SparkleField(key:ValueKey('pet-aura-${s.stage}'),count:7+s.stage*4,color:const Color(0xffffe3ae),night:true,bright:true)),
        if(s.particles) SparkleBurst(animation:_petPulse,color:const Color(0xffffd5ea))]))))))),_hud(Column(children:[Text(s.pet.name,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:Colors.amberAccent,shadows:[Shadow(blurRadius:8)])),Text('${rarityNames[s.pet.rarity]} дух · Ур. ${s.petData(s.activePet)['level']} · Форма ${s.stage+1}/${s.pet.formCount}',style:const TextStyle(shadows:[Shadow(blurRadius:8)]))]))])),
      Positioned(bottom:0,left:8,right:min(128.0,box.maxWidth*.19)+12,child:_hud(Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(final e in [('Коллекция','19_collection.png'),('Магазин','20_shop.png'),('Игры','21_games.png'),('Инвентарь','22_inventory.png'),('Эволюция','23_evolution.png')]) Flexible(child:IconAsset(e.$2,()=>open(context,e.$1),width:100))]))),
      Positioned(right:8,bottom:4,child:_hud(IconAsset('24_play.png',()=>open(context,'Игры'),width:min(120.0,box.maxWidth*.17)))),
    ]))) ])));
  });
  void _profile(BuildContext context) { play('soft_ui'); showDialog<void>(context:context,builder:(_)=>ProfileDialog(state:s)); }
}
class PathButton extends StatelessWidget {
  const PathButton({super.key,required this.onTap});
  final VoidCallback onTap;
  @override Widget build(BuildContext context)=>Material(color:Colors.transparent,child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(18),child:Ink(
    padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),
    decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff55277e),Color(0xff28113f)]),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xffe4be77),width:1.4),boxShadow:const [BoxShadow(color:Color(0x99551464),blurRadius:9)]),
    child:const Row(mainAxisSize:MainAxisSize.min,children:[Text('✦',style:TextStyle(color:Color(0xffffd68b))),SizedBox(width:5),Text('Путь',style:TextStyle(color:Colors.white,fontWeight:FontWeight.bold))]),
  )));
}

class IconAsset extends StatelessWidget {const IconAsset(this.asset,this.onTap,{super.key,this.width=75}); final String asset;final VoidCallback onTap;final double width; @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:Image.asset('assets/ui/$asset',width:width,fit:BoxFit.contain));}

// Sparkles are only active while a game card is being pressed, not on every card.
class _GameChoiceCard extends StatefulWidget {
  const _GameChoiceCard({required this.game,required this.particles,required this.onTap});
  final GameInfo game; final bool particles; final VoidCallback onTap;
  @override State<_GameChoiceCard> createState()=>_GameChoiceCardState();
}
class _GameChoiceCardState extends State<_GameChoiceCard> {
  bool pressed=false;
  @override Widget build(BuildContext context) {
    final g=widget.game;
    return Card(margin:const EdgeInsets.only(bottom:8),child:InkWell(borderRadius:BorderRadius.circular(14),onTap:widget.onTap,onHighlightChanged:(value)=>setState(()=>pressed=value),child:Stack(children:[
      Padding(padding:const EdgeInsets.all(12),child:Row(children:[
        Container(width:48,height:48,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,color:const Color(0xff4c3668),border:Border.all(color:ValleyColors.gold)),child:Text(g.icon,style:const TextStyle(fontSize:25,color:ValleyColors.gold))),
        const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(g.title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),Text(g.description,style:const TextStyle(color:ValleyColors.muted,fontSize:13)),Text(g.tag,style:const TextStyle(color:Color(0xffb6e7df),fontSize:12,fontWeight:FontWeight.bold))])),const Icon(Icons.chevron_right,color:ValleyColors.gold),
      ])),
      if(widget.particles && pressed) const Positioned.fill(child:SparkleField(color:Color(0xffffedc2),count:5)),
    ])));
  }
}

class SidebarButton extends StatelessWidget {
  const SidebarButton({super.key,required this.label,required this.icon,required this.showBadge,required this.onTap,required this.width});
  final String label; final IconData icon; final bool showBadge; final VoidCallback onTap; final double width;
  @override Widget build(BuildContext context)=>SizedBox(width:width,child:Stack(children:[Card(color:const Color(0xcc34204e),child:InkWell(onTap:onTap,child:Padding(padding:const EdgeInsets.all(5),child:Row(children:[Icon(icon,color:ValleyColors.gold,size:19),const SizedBox(width:4),Expanded(child:Text(label,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10,color:Colors.white)))])))),if(showBadge) const Positioned(right:3,top:0,child:CircleAvatar(radius:8,backgroundColor:Colors.red,child:Text('!',style:TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold))))]));
}
