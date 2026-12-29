import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'model.dart';
import 'reminders.dart';
import 'games.dart';
import 'training_design.dart';
import 'effects.dart';
import 'pet_blink_face.dart';
import 'pet_sounds.dart';
import 'parallax_background.dart';
import 'pet_device_tilt.dart';
import 'background_motion_scope.dart';
import 'app_theme.dart';
import 'ornate_ui.dart';
import 'profile_dialog.dart';
import 'journey_screen.dart';
import 'evolution_screen.dart';
import 'collection_view.dart';
import 'shop_screen.dart';
import 'mail_screen.dart';
import 'ranking.dart';
import 'nova_chat.dart';
import 'section_screen.dart';
import 'quest_cards.dart';
import 'registration_screen.dart';
import 'prologue_screen.dart';
import 'feature_scenes.dart';
import 'loading_screen.dart';
import 'music_controller.dart';
import 'training_music_scope.dart';

final RouteObserver<ModalRoute<dynamic>> homeRouteObserver = RouteObserver<ModalRoute<dynamic>>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  final state=ValleyState(await SharedPreferences.getInstance())..load();
  state.ensureEventBannerDeadline(DateTime.now());
  if(!state.prologueComplete && !state.legacyRegistration) state.startPrologue();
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
  final AudioPlayer hatchEffect=AudioPlayer();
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
    WidgetsBinding.instance.addObserver(this); s.addListener(syncMusic); s.addListener(syncStreakIcon); s.addListener(syncReminders); s.recordDailyLogin(DateTime.now()); syncStreakIcon(); syncReminders(); syncMusic();
  }
  void syncReminders() { unawaited(ReminderService.sync(s)); }
  void syncMusic() { music.synchronize(loading:loading,enabled:s.music,foreground:foreground,underwater:s.pet.world=='underwater'); }
  void setTrainingMusic(bool playing) { music.setTraining(playing); }
  void finishLoading() {
    if(!mounted || !loading) return;
    setState(()=>loading=false);
    syncMusic();
    unawaited(_promptForNotifications());
  }
  Future<void> _promptForNotifications() async {
    if(!ReminderService.supported || s.notificationPrompted) return;
    s.notificationPrompted=true;s.update();
    final allowed=await ReminderService.requestInitialPermission();
    if(!disposed && allowed==true) {s.remindersEnabled=true;s.update();}
  }
  void play(String name) {
    if (!s.sound || !foreground || disposed) return;
    if(name=='egg_hatch') {
      hatchEffect.play(AssetSource('audio/egg_hatch.wav'),volume:.65,ctx:AudioContext(android:const AudioContextAndroid(audioFocus:AndroidAudioFocus.none))).catchError((Object _) {});
      return;
    }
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
    if (!foreground) { _effectRequest++; _duckFallback?.cancel(); effect.stop(); hatchEffect.stop(); music.setDucked(false); } else { s.recordDailyLogin(DateTime.now()); lastIconDeadline=null; syncStreakIcon(); syncReminders(); }
    syncMusic();
  }
  @override void dispose(){disposed=true; _duckFallback?.cancel(); _effectDone?.cancel(); WidgetsBinding.instance.removeObserver(this); s.removeListener(syncMusic); s.removeListener(syncStreakIcon); s.removeListener(syncReminders); music.dispose(); effect.dispose(); hatchEffect.dispose(); super.dispose();}
  @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false, title:'Детектор внимания', theme:valleyTheme(), scrollBehavior:const MaterialScrollBehavior().copyWith(physics:const ClampingScrollPhysics()), navigatorObservers: [homeRouteObserver], builder:(context,child)=>BackgroundMotionScope(state:s,child:TrainingMusicScope(onTrainingChanged:setTrainingMusic,onShopChanged:music.setShop,onPianoChanged:music.setPiano,child:child!)), home: AnimatedBuilder(animation:s,builder:(context,_)=>loading ? LoadingScreen(onReady:finishLoading,particles:s.particles,backgroundMotion:s.backgroundMotion) : (s.legacyRegistration && !s.profileRegistered ? RegistrationScreen(state:s) : (s.prologueComplete || s.legacyRegistration ? Home(s:s, play:play) : PrologueScreen(state:s,play:play)))));
}

class Home extends StatefulWidget {
  const Home({super.key, required this.s, required this.play, this.idleDelay = const Duration(seconds: 15), this.motionSamples});
  final ValleyState s;
  final void Function(String) play;
  final Duration idleDelay;
  /// Optional deterministic gravity input for widget tests.
  final Stream<Offset>? motionSamples;
  @override State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with RouteAware, WidgetsBindingObserver, TickerProviderStateMixin {
  ValleyState get s => widget.s;
  void Function(String) get play => widget.play;
  Timer? _idleTimer;
  Timer? _worldClock;
  late final AnimationController _petPulse;
  late final AnimationController _petIdle;
  late final AnimationController _strokeStretch;
  final _strokeDirection = ValueNotifier<Offset>(Offset.zero);
  bool _hidden = false, _routeActive = true, _foreground = true;
  ModalRoute<dynamic>? _route;
  bool _petting = false;
  Offset? _tapPosition;
  DateTime? _lastPetSound;

  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    s.ensureEventBannerDeadline(DateTime.now());
    _petPulse = AnimationController(vsync:this,duration:const Duration(milliseconds:600));
    _strokeStretch = AnimationController(vsync:this,duration:const Duration(milliseconds:140),reverseDuration:const Duration(milliseconds:220));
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
  @override void didPushNext() { setState(() => _routeActive = false); _idleTimer?.cancel(); _endPetStretch(); }
  @override void didPopNext() { setState(() => _routeActive = true); _showInterface(); }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _foreground = state == AppLifecycleState.resumed);
    if (_foreground) { if (_routeActive) _showInterface(); } else { _idleTimer?.cancel(); _endPetStretch(); }
  }
  @override void dispose() {
    _idleTimer?.cancel();
    _worldClock?.cancel();
    _petPulse.dispose();
    _petIdle.dispose();
    _strokeStretch.dispose();
    _strokeDirection.dispose();
    homeRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  Widget _hud(Widget child) => IgnorePointer(
    ignoring: _hidden,
    child: ExcludeSemantics(excluding: _hidden, child: AnimatedOpacity(
      opacity: _hidden ? 0 : 1, duration: const Duration(milliseconds: 450), child: child)),
  );
  void _movePetStretch(Offset direction) {
    if (!_routeActive || !_foreground) return;
    _strokeDirection.value = direction;
    _strokeStretch.forward();
  }
  void _endPetStretch() { _strokeStretch.reverse(); }
  void _petInteraction({required bool stroking}) {
    setState(() { _petting = stroking; });
    s.affection++; s.update();
    _petPulse.forward(from:0);
    final now = DateTime.now();
    if (s.sound && _routeActive && _foreground && (_lastPetSound == null || now.difference(_lastPetSound!) >= const Duration(milliseconds: 800))) {
      _lastPetSound = now;
      play(petInteractionSound(s.pet.id));
    }
    if (!_hidden) _scheduleIdle();
  }
  void page(BuildContext context, String title, Widget child) {
    play('soft_ui');
    const sections={'Задания','Достижения','Рейтинг','Аналитика','Календарь','Почта','Настройки'};
    if(sections.contains(title)) {
      Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>AnimatedBuilder(animation:s,builder:(context,_)=>SectionScreen(title:title,child:child,backgroundMotion:s.backgroundMotion,onSwitch:(next){Navigator.pop(context);open(context,next);}))));return;
    }
    showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:title,child:child));
  }
  // Success is reflected immediately in balances and inventory, not a toast.
  void message(BuildContext c,String text) {
    if(!text.startsWith('Нужно') && !text.startsWith('Не хватает') && !text.startsWith('Дождись')) return;
    showDialog<void>(context:c,builder:(_)=>ValleyDialog(title:'Не удалось выполнить',child:Text(text)));
  }
  void open(BuildContext context,String section) {
    if(section=='Магазин' || section=='Донат') {
      play('soft_ui');final shop=TrainingMusicScope.maybeOf(context)?.onShopChanged;shop?.call(true);
      Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>ShopScreen(state:s))).whenComplete(()=>shop?.call(false));return;
    }
    if(section=='Почта') {
      play('soft_ui');Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>MailScreen(state:s)));return;
    }
    if(section=='Эволюция') {
      play('soft_ui');
      Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>EvolutionScreen(state:s,play:play)));
      return;
    }
    if(section=='Призыв') {
      play('soft_ui');
      Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>SummonScreen(state:s,play:play)));
      return;
    }
    if(section=='События') {
      play('soft_ui');
      Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>FestivalScreen(state:s,play:play,onGames:(){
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
          ...games.map((g)=>_GameChoiceCard(game:g,particles:s.particles,onTap:(){Navigator.pop(context);Navigator.push(context,ValleyPageRoute(builder:(_)=>GameScreen(state:s,game:g,play:play)));})),
        ]);
        case 'Коллекция': return CollectionView(state:s,onChoose:(p){s.activePet=p.id;s.update();Navigator.pop(context);});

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

        case 'Задания':
          final now=DateTime.now();
          final dailyClaimed=s.dailyQuestClaimed==s.dayKey(now);
          final dailyReady=s.dailyQuestReady(now);
          final tasks=[
            ('games','Заверши 3 тренировки',s.gamesPlayed,3,'20 ♦',Icons.diamond),
            ('accuracy','Точность от 80%',s.lastAccuracy,80,'100 монет',Icons.star),
            ('pet','Погладь духа 5 раз',s.affection,5,'10 ♦',Icons.favorite),
          ];
          return Column(children:[
            QuestCard(key:const ValueKey('quest-daily'),icon:Icons.wb_sunny,title:'Задание дня',detail:'Пройди тренировку · 5 ♦',
              progress:dailyClaimed||dailyReady?1:0,progressLabel:dailyClaimed||dailyReady?'1 / 1':'0 / 1',
              status:'Получено',claimable:dailyReady,onClaim:dailyClaimed?null:(){s.claimDailyQuest(now);}),
            for(final t in tasks) QuestCard(key:ValueKey('quest-${t.$1}'),icon:t.$6,title:t.$2,
              detail:'Награда · ${t.$5}',progress:(t.$3/t.$4).clamp(0.0,1.0).toDouble(),
              progressLabel:'${min(t.$3,t.$4)} / ${t.$4}',status:'Получено',claimable:t.$3>=t.$4,
              onClaim:s.claimedQuests.contains(t.$1)?null:(){
                if(s.claimedQuests.contains(t.$1))return;
                s.claimedQuests.add(t.$1);if(t.$1=='games')s.gems+=20;
                if(t.$1=='accuracy')s.coins+=100;if(t.$1=='pet')s.gems+=10;s.update();
              }),
          ]);
        case 'Достижения':
          final mythic=s.owned.any((id)=>id=='kitsune'||id=='fenrir');
          final list=[
            ('first','Первый шаг','Пройди свою первую тренировку',s.gamesPlayed,1,Icons.auto_awesome),
            ('trail','Следопыт','Пройди 10 тренировок',s.gamesPlayed,10,Icons.pets),
            ('accuracy','Точный ответ','Достигни точности 90%',s.lastAccuracy,90,Icons.workspace_premium),
            ('collector','Собиратель','Собери 5 питомцев',s.owned.length,5,Icons.collections),
            ('mythic','Мифический след','Получи Кицунэ или Фенрира',mythic?1:0,1,Icons.diamond),
          ];
          return Column(children:[for(final x in list) QuestCard(key:ValueKey('achievement-${x.$1}'),icon:x.$6,
            title:x.$2,detail:x.$3,progress:(x.$4/x.$5).clamp(0.0,1.0).toDouble(),
            progressLabel:'${min(x.$4,x.$5)} / ${x.$5}',status:x.$4>=x.$5?'Открыто':'В процессе',claimable:x.$4>=x.$5)]);
        case 'Рейтинг': return RankingBoard(state:s);
        case 'Аналитика': final avg=s.history.isEmpty?0:(s.history.map((h)=>h['accuracy'] as int).reduce((a,b)=>a+b)/s.history.length).round(); return Column(children:[Text('Игр: ${s.gamesPlayed}    Средняя точность: ${s.history.isEmpty?'—':'$avg%'}    Лучшая реакция: ${s.bestReaction==0?'—':'${s.bestReaction} мс'}'),if(s.history.isEmpty) const Text('История появится после первой тренировки.'),...s.history.take(8).map((h)=>row('✦',h['title'],'Ошибок: ${h['errors']} · ${h['avg']} мс',Text('${h['accuracy']}%')))]);
        case 'Настройки': return Column(children:[
          if(const bool.fromEnvironment('VALLEY_ADMIN',defaultValue:false)) row('🛠','Локальный режим разработчика','Не защита аккаунта и не настоящий донат',button('Открыть',()=>open(context,'Админ'))),SwitchListTile(title:const Text('Музыка долины'),value:s.music,onChanged:(v){s.music=v;s.update();}),SwitchListTile(title:const Text('Звуковые эффекты'),value:s.sound,onChanged:(v){s.sound=v;s.update();}),SwitchListTile(title:const Text('Частицы и лепестки'),value:s.particles,onChanged:(v){s.particles=v;s.update();}),SwitchListTile(title:const Text('Движение фона'),subtitle:const Text('Фон и питомец реагируют на наклон телефона'),value:s.backgroundMotion,onChanged:(v){s.backgroundMotion=v;s.update();}),SwitchListTile(key:const ValueKey('settings-reminders'),title:const Text('Напоминания'),subtitle:const Text('Ежедневный подарок, серия входов и письма · Android'),value:s.remindersEnabled,onChanged:ReminderService.supported ? (v) async {
            if(v && !await ReminderService.requestPermission()) {
              if(context.mounted) message(context,'Разреши уведомления в настройках Android');
              return;
            }
            s.remindersEnabled=v;s.update();
          } : null),
          if(ReminderService.supported) Wrap(spacing:8,runSpacing:4,children:[
            OutlinedButton(key:const ValueKey('test-notification'),onPressed:() async {
              if(!s.remindersEnabled) {if(context.mounted) message(context,'Сначала включи напоминания');return;}
              final sent=await ReminderService.testNotification();
              if(context.mounted) message(context,sent?'Проверочное уведомление отправлено':'Разреши уведомления в настройках Android');
            },child:const Text('Проверить уведомление')),
            TextButton(onPressed:ReminderService.openSettings,child:const Text('Настройки Android')),
          ]),row('📊','Аналитика','История и результаты тренировок',OutlinedButton(key:const ValueKey('settings-analytics'),onPressed:()=>open(this.context,'Аналитика'),child:const Text('Открыть'))),
          row('💬','Диалог с Новой','Сюжет, тренировки и рейтинг',OutlinedButton(key:const ValueKey('settings-nova-chat'),onPressed:(){play('soft_ui');Navigator.push(this.context,ValleyPageRoute<void>(builder:(_)=>NovaChatScreen(state:s)));},child:const Text('Поговорить'))),
          const Text('Прогресс хранится на этом устройстве.'),TextButton(onPressed:() async {final yes=await showDialog<bool>(context:context,builder:(c)=>ValleyDialog(title:'Удалить прогресс?',child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('Это действие нельзя отменить.',style:TextStyle(color:ValleyColors.muted)),const SizedBox(height:16),Wrap(alignment:WrapAlignment.end,spacing:12,runSpacing:8,children:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Удалить'))])])));if(yes==true){s.reset(); if(context.mounted){Navigator.pop(context); message(context,'Прогресс сброшен');}}},child:const Text('Сбросить локальный прогресс'))]);
        case 'Админ': if(!const bool.fromEnvironment('VALLEY_ADMIN',defaultValue:false)) return const SizedBox.shrink(); return Column(children:[
          const Text('Локальные инструменты разработчика. Доступны только в сборке с флагом VALLEY_ADMIN.',style:TextStyle(color:ValleyColors.muted)),
          row('✦','Кристаллы','Локальное тестовое начисление',button('+1000 ♦',(){s.grantTestCurrency(gemsAmount:1000);message(context,'Добавлено 1000 кристаллов');})),
          row('🌟','Открыть следующую форму','Для выбранного питомца, без изменения его уровня',button('Открыть',(){message(context,s.unlockNextEvolutionForTesting()?'Форма открыта':'У этого духа нет следующей формы');})),
        ]);
        case 'Календарь': return Column(children:[
          row('🔥','Серия входов','${s.loginStreak} дн. · заморозок: ${s.inventory['streakFreeze']??0}',const SizedBox.shrink()),
          if(s.streakDeadline!=null) Text('Сохранить серию до ${s.streakDeadline!.day.toString().padLeft(2,'0')}.${s.streakDeadline!.month.toString().padLeft(2,'0')}.${s.streakDeadline!.year} в 00:00',style:const TextStyle(color:ValleyColors.muted)),
          row('🌱','Приветственный бонус','50 монет',s.dailyClaimed?const Text('Получено'):button('Забрать',(){s.dailyClaimed=true;s.coins+=50;s.update();})),
        ]);

        default: return const SizedBox.shrink();
      }
    });
    page(context,section,content());
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:s,builder:(context,_) {
    final hour=DateTime.now().hour; final day=hour>=5&&hour<17; final underwater=s.pet.world=='underwater';
    return Scaffold(body:Listener(onPointerDown: (_) { if (!_hidden) _scheduleIdle(); }, child:Stack(fit:StackFit.expand,children:[ParallaxBackground(asset:underwater?'assets/backgrounds/underwater.png':'assets/backgrounds/${day?'sunlit_valley.png':'sakura_valley.jpg'}',enabled:s.backgroundMotion && _routeActive && _foreground),Container(decoration:BoxDecoration(gradient:RadialGradient(radius:1.1,colors:[Colors.transparent,Colors.black.withValues(alpha:.52)]))),if(s.particles && underwater) const BubbleField(),if(s.particles && !underwater) SparkleField(count:18, night:!day),if(s.particles && !underwater) const WindStreaks(),Positioned.fill(child: GestureDetector(key: const ValueKey('background'), behavior: HitTestBehavior.opaque, onTap: _showInterface)),SafeArea(child:LayoutBuilder(builder:(context,box)=>Stack(children:[
      Positioned(top:4,left:8,right:8,child:_hud(Row(children:[Tooltip(message:'Профиль',child:GestureDetector(key:const ValueKey('profile-avatar'),onTap:()=>_profile(context),child:ProfileAvatarFrame(avatar:s.avatar,size:52))),
        Expanded(child:GestureDetector(onTap:()=>_profile(context),child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.name,overflow:TextOverflow.ellipsis,maxLines:1,style:const TextStyle(fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:5)])),Text('${s.playerXp} / ${100+s.playerLevel*25} XP',overflow:TextOverflow.ellipsis,maxLines:1,style:const TextStyle(fontSize:10,shadows:[Shadow(color:Colors.black,blurRadius:5)]))])))),
        ResourceCapsule(icon:'coin_icon.png',value:s.coins,onTap:()=>open(context,'Магазин')),const SizedBox(width:4),ResourceCapsule(icon:'summon/diamond.png',value:s.gems,onTap:()=>open(context,'Магазин')),for(final e in [('Почта',Icons.mail),('Календарь',Icons.calendar_month),('Настройки',Icons.settings)]) Stack(clipBehavior:Clip.none,children:[IconButton(tooltip:e.$1,onPressed:()=>open(context,e.$1),icon:Icon(e.$2,color:e.$1=='Календарь' && s.streakSavedToday(DateTime.now())?const Color(0xffffd77b):null,
          shadows:e.$1=='Календарь' && s.streakSavedToday(DateTime.now())?const [Shadow(color:Color(0xffffa329),blurRadius:14),Shadow(color:Color(0xffffd673),blurRadius:6)]:null)),
          if(e.$1=='Календарь' && s.streakSavedToday(DateTime.now())) Positioned(left:2,bottom:1,child:IgnorePointer(child:Container(key:const ValueKey('streak-saved-glow'),padding:const EdgeInsets.symmetric(horizontal:3,vertical:1),decoration:BoxDecoration(color:const Color(0xffb45225),borderRadius:BorderRadius.circular(7),boxShadow:const [BoxShadow(color:Color(0x99ffac3b),blurRadius:8)]),child:Text('🔥${s.loginStreak}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:8))))),
          if((e.$1=='Календарь' && !s.dailyClaimed) || (e.$1=='Почта' && s.hasMailReward)) Positioned(right:4,top:3,child:CircleAvatar(key:ValueKey(e.$1=='Почта'?'mail-badge':'checkin-badge'),radius:7,backgroundColor:Colors.red,child:const Text('!',style:TextStyle(color:Colors.white,fontSize:9))))])]))),
      Positioned(left:8,top:60,bottom:65,child:_hud(SingleChildScrollView(child:Column(children:[for(final e in [('События',Icons.auto_awesome),('Задания',Icons.assignment),('Достижения',Icons.emoji_events),('Рейтинг',Icons.leaderboard)]) SidebarButton(label:e.$1,icon:e.$2,showBadge:e.$1=='Задания'?(s.dailyQuestReady(DateTime.now())||(s.gamesPlayed>=3 && !s.claimedQuests.contains('games'))||(s.lastAccuracy>=80 && !s.claimedQuests.contains('accuracy'))||(s.affection>=5 && !s.claimedQuests.contains('pet'))):e.$1=='События'?(s.canClaimCheckin(DateTime.now())||(FestivalWindow(DateTime.now()).active && s.festivalGames(DateTime.now())>=3 && s.festivalClaimed!=FestivalWindow(DateTime.now()).key)||s.weeklyRewardReady(DateTime.now())):false,onTap:()=>open(context,e.$1),width:min(118.0,box.maxWidth*.18))])))),
      Positioned(right:8,top:60,width:min(205.0,box.maxWidth*.25),child:_hud(KeyedSubtree(key:const ValueKey('home-event-entry'),child:HomeSummonEventButton(
        hero:s.eventAvailable(DateTime.now()) ? s.eventHero(DateTime.now()) : null,
        onTap:()=>open(context,'Призыв'))))),
      Positioned(left:box.maxWidth*.26,right:box.maxWidth*.26,top:55,bottom:55,child:Column(children:[Expanded(child:LayoutBuilder(builder:(context, constraints) => Center(child: SlashEffectOverlay(enabled:s.particles,glowColor:underwater?const Color(0xffffc38a):const Color(0xffbdabff), child:StrokeInteraction(key:const ValueKey('pet'), onStroke:()=>_petInteraction(stroking:true), onTapPosition:(position)=>_tapPosition=position, onTap:()=>_petInteraction(stroking:false), onStrokeMove:_movePetStretch, onStrokeEnd:_endPetStretch, child:SizedBox.square(dimension:min(constraints.maxWidth, constraints.maxHeight), child:Stack(alignment:Alignment.center,children:[Positioned(bottom:0,left:20,right:20,child:Container(height:16,decoration:BoxDecoration(borderRadius:BorderRadius.circular(50),gradient:RadialGradient(colors:[Colors.black.withValues(alpha:.48),Colors.transparent])))),
        if(s.particles) Positioned.fill(child:IgnorePointer(child:Container(decoration:BoxDecoration(gradient:RadialGradient(radius:.65,colors:[Color(0xffc2a4ff).withValues(alpha:.05+s.stage*.045),Colors.transparent]))))),
        if(s.particles && s.stage>0) Positioned.fill(child:EvolutionHalo(stage:s.stage)),
        if(s.particles && !underwater) Positioned.fill(child:PetWindAura(stage:s.stage)),
        Positioned.fill(child:Align(alignment:Alignment.bottomCenter,child:AnimatedBuilder(animation:Listenable.merge([_petPulse,_petIdle]),builder:(context,child)=>Transform.rotate(alignment:Alignment.bottomCenter,angle:sin(_petIdle.value*2*pi)*.018 + sin(_petPulse.value*pi)*(_petting ? 0 : -.025),child:Transform.scale(alignment:Alignment.bottomCenter,scale:1+sin(_petPulse.value*pi)*.05+sin(_petIdle.value*2*pi)*.008,child:child)),child:PetDeviceTilt(enabled:s.backgroundMotion && _routeActive && _foreground,samples:widget.motionSamples,child:PetStrokeStretch(strength:_strokeStretch,direction:_strokeDirection,child:Stack(fit:StackFit.expand,children:[if(s.pet.id=='daffnia') FloatingJelly(asset:s.pet.image(s.stage),enabled:s.particles) else PetBlinkFace(pet:s.pet,stage:s.stage,enabled:_routeActive && _foreground),if(s.particles && !blinkingPets.contains(s.pet.id)) PetEyeSparkle(petId:s.pet.id,stage:s.stage)])))))),
        if(s.particles) Positioned.fill(child:SparkleField(key:ValueKey('pet-aura-${s.stage}'),count:7+s.stage*4,color:const Color(0xffffe3ae),night:true,bright:true)),
        if(s.particles && _petting) Positioned.fill(child:PetHearts(animation:_petPulse)),
        if(s.particles && !_petting) SparkleBurst(animation:_petPulse,color:const Color(0xffffd5ea),center:_tapPosition)])))))))])),
      Positioned(bottom:0,left:8,right:min(128.0,box.maxWidth*.19)+12,child:_hud(Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(final e in [('Коллекция','19_collection.png'),('Магазин','20_shop.png'),('Игры','21_games.png'),('Инвентарь','22_inventory.png'),('Эволюция','23_evolution.png')]) Flexible(child:IconAsset(e.$2,()=>open(context,e.$1),width:100))]))),
      Positioned(right:8,bottom:4,child:_hud(GoldenBreath(enabled:s.particles,child:IconAsset('24_play.png',()=>Navigator.push(context,ValleyPageRoute<void>(builder:(_)=>JourneyScreen(state:s,play:play))),key:const ValueKey('home-start'),width:min(120.0,box.maxWidth*.17))))),
    ]))) ])));
  });
  void _profile(BuildContext context) { play('soft_ui'); showDialog<void>(context:context,builder:(_)=>ProfileDialog(state:s)); }
}
/// One consistent event button; only the artwork inside changes with the hero.
class HomeSummonEventButton extends StatelessWidget {
  const HomeSummonEventButton({super.key, required this.hero, required this.onTap});
  final String? hero;
  final VoidCallback onTap;
  @override Widget build(BuildContext context) => Semantics(
    button: true, label: 'Открыть событие призыва',
    child: GestureDetector(
      key: const ValueKey('summon-event-button'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AspectRatio(aspectRatio: 2.18, child: Container(
        decoration: BoxDecoration(borderRadius:BorderRadius.circular(14),boxShadow:const [BoxShadow(color:Colors.black54,blurRadius:7,offset:Offset(0,3))]),
        child: ClipRRect(borderRadius:BorderRadius.circular(14),child: Stack(fit:StackFit.expand,children:[
          const ColoredBox(color:Color(0xff281438)),
          if(hero != null) Image.asset('assets/backgrounds/${hero}_banner.png',key:const ValueKey('summon-event-art'),fit:BoxFit.cover),
          const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.bottomCenter,end:Alignment.topCenter,colors:[Color(0xee1b0b31),Colors.transparent]))),
          Positioned(left:8,right:8,bottom:6,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(hero == null ? 'СОБЫТИЕ СКОРО' : 'СОБЫТИЕ · ПРИЗЫВ',style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w900,shadows:[Shadow(color:Colors.black,blurRadius:4)])))),
          IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xffdbb9f2),width:2)))),
        ])),
      )),
    ),
  );
}
class IconAsset extends StatelessWidget {const IconAsset(this.asset,this.onTap,{super.key,this.width=75}); final String asset;final VoidCallback onTap;final double width; @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:SizedBox(width:width,height:width*.66,child:Image.asset('assets/ui/$asset',fit:BoxFit.contain)));}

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
    final accent=trainingAccent(g.id);
    return Container(margin:const EdgeInsets.only(bottom:8),decoration:BoxDecoration(borderRadius:BorderRadius.circular(15),gradient:const LinearGradient(colors:[Color(0xee33264c),Color(0xee201c3a)]),border:Border.all(color:accent.withValues(alpha:.42)),boxShadow:const [BoxShadow(color:Color(0x330a071b),blurRadius:8,offset:Offset(0,3))]),child:Material(color:Colors.transparent,child:InkWell(borderRadius:BorderRadius.circular(14),onTap:widget.onTap,onHighlightChanged:(value)=>setState(()=>pressed=value),child:Stack(children:[
      Padding(padding:const EdgeInsets.all(12),child:Row(children:[
        Container(width:48,height:48,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[accent.withValues(alpha:.4),const Color(0xff302543)]),border:Border.all(color:accent.withValues(alpha:.8))),child:Text(g.icon,style:TextStyle(fontSize:25,color:accent))),
        const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(g.title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),Text(g.description,style:const TextStyle(color:ValleyColors.muted,fontSize:13)),Text(g.tag,style:TextStyle(color:accent,fontSize:12,fontWeight:FontWeight.bold))])),const Icon(Icons.chevron_right,color:ValleyColors.gold),
      ])),
      if(widget.particles && pressed) const Positioned.fill(child:SparkleField(color:Color(0xffffedc2),count:5)),
    ]))));
  }
}

class SidebarButton extends StatelessWidget {
  const SidebarButton({super.key,required this.label,required this.icon,required this.showBadge,required this.onTap,required this.width});
  final String label; final IconData icon; final bool showBadge; final VoidCallback onTap; final double width;
  @override Widget build(BuildContext context)=>SizedBox(width:width,child:Stack(children:[Card(color:const Color(0x8834204e),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:const BorderSide(color:Color(0x99e8c76b))),child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(12),child:Padding(padding:const EdgeInsets.all(5),child:Row(children:[Icon(icon,color:ValleyColors.gold,size:19),const SizedBox(width:4),Expanded(child:Text(label,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10,color:Colors.white)))])))),if(showBadge) const Positioned(right:3,top:0,child:CircleAvatar(radius:8,backgroundColor:Colors.red,child:Text('!',style:TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold))))]));
}
