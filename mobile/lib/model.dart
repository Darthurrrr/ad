import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Pet {
  const Pet(this.id, this.name, this.title, this.rarity, {this.formCount=3, this.summonable=true, this.eventOnly=false, this.world='valley'});
  final String id, name, title, rarity;
  final int formCount;
  final bool summonable, eventOnly;
  final String world;
  String image([int stage = 0]) => 'assets/pets/${id}_form${stage.clamp(0, formCount-1).toInt() + 1}.png';
}
const pets = [
  Pet('shadow_cat', 'Сумрак', 'Кот сумеречных троп', 'common'),
  Pet('moss_turtle', 'Терри', 'Хранитель мшистого сада', 'common'),
  Pet('tide_axolotl', 'Акви', 'Дух лазурного прилива', 'rare'),
  Pet('moon_rabbit', 'Луми', 'Кролик лунных кристаллов', 'rare', formCount:1, summonable:false),
  Pet('rain_deer', 'Рин', 'Оленёнок дождевых озёр', 'rare', formCount:1, summonable:false),
  Pet('cloud_fox', 'Небби', 'Лисица небесных островов', 'epic'),
  Pet('aurora_stag', 'Аурия', 'Олень сияющей короны', 'legendary'),
  Pet('sun_lion', 'Сол', 'Лев солнечного зала', 'rare'),
  Pet('dusk_moth', 'Селена', 'Мотылёк сумеречных созвездий', 'epic'),
  Pet('kitsune', 'Кицунэ', 'Девятихвостая хранительница', 'mythic'),
  Pet('stella', 'Стелла', 'Небесный голубь', 'mythic'),
  Pet('daffnia', 'Даффния', 'Божественная медуза', 'mythic', eventOnly:true, world:'underwater'),
  Pet('flamme', 'Фламме', 'Дух подводного мира', 'legendary', world:'underwater'),
  Pet('fosmerin', 'Фосмерин', 'Морской лисокот', 'epic', world:'underwater'),
  Pet('neri', 'Нери', 'Дух морских течений', 'epic', world:'underwater'),
  Pet('paf', 'Паф', 'Морской тюлень', 'rare', world:'underwater'),
  Pet('marta', 'Марта', 'Маленькая медуза', 'common', world:'underwater'),
  Pet('noctarrius', 'Ноктарриус', 'Осьминог глубоких вод', 'legendary', world:'underwater'),
  Pet('leviathan', 'Левиафан', 'Владыка морских глубин', 'mythic', eventOnly:true, world:'underwater'),
  Pet('sakura_stag', 'Сакура', 'Дух цветущего леса', 'legendary'),
  Pet('lunar_stag', 'Лунария', 'Дух лунного леса', 'legendary'),
  Pet('fenrir', 'Фенрир', 'Волк древних рун', 'mythic'),
  Pet('velvet_cat', 'Бархат', 'Кот лунных кристаллов', 'common'),
  Pet('wood_mouse', 'Мия', 'Мышка лесных троп', 'common'),
  Pet('forest_raccoon', 'Енни', 'Енот лесных троп', 'common'),
  Pet('river_otter', 'Отти', 'Выдра речных заводей', 'rare'),
  Pet('water_drop', 'Капля', 'Дух чистой воды', 'rare'),
  Pet('tide_wisp', 'Прилив', 'Дух водных брызг', 'rare'),
  Pet('moss_wisp', 'Росток', 'Дух мшистого камня', 'rare'),
  Pet('ember_wisp', 'Уголёк', 'Дух тёплого огня', 'rare'),
  Pet('aurora_owl', 'Астер', 'Сова лунных созвездий', 'legendary'),
];
// Fixed calendar dates make birthdays stable across reinstalls and years.
// The two unavailable pets also have dates for older saves that own them.
const petBirthdays = <String, (int, int)>{
  'shadow_cat': (1, 17), 'moss_turtle': (2, 8), 'tide_axolotl': (3, 12),
  'moon_rabbit': (4, 3), 'rain_deer': (5, 14), 'cloud_fox': (6, 7),
  'aurora_stag': (7, 21), 'sun_lion': (8, 10), 'dusk_moth': (9, 18),
  'kitsune': (10, 9), 'stella': (11, 23), 'daffnia': (12, 5),
  'flamme': (1, 28), 'fosmerin': (2, 19), 'neri': (3, 25),
  'paf': (4, 20), 'marta': (5, 29), 'noctarrius': (6, 23),
  'leviathan': (7, 5), 'sakura_stag': (4, 12), 'lunar_stag': (9, 30),
  'fenrir': (12, 21), 'velvet_cat': (10, 25), 'wood_mouse': (11, 7),
  'forest_raccoon': (8, 24), 'river_otter': (6, 14), 'water_drop': (3, 5),
  'tide_wisp': (7, 13), 'moss_wisp': (5, 4), 'ember_wisp': (1, 6), 'aurora_owl': (2, 3),
};
String birthdayLabel(String id) {
  final date=petBirthdays[id];
  return date==null ? '—' : '${date.$2.toString().padLeft(2,'0')}.${date.$1.toString().padLeft(2,'0')}';
}

const rarityNames = {'common':'Обычный', 'rare':'Редкий', 'epic':'Эпический', 'legendary':'Легендарный', 'mythic':'Мифический'};
// Two transitions for the three existing forms, increasing by rarity.
const evolutionLevels = <String, List<int>>{
  'common':[5,10], 'rare':[10,20], 'epic':[15,25],
  'legendary':[20,30], 'mythic':[25,50],
};
const duplicateGems = {'common':2, 'rare':8, 'epic':20, 'legendary':60, 'mythic':250};
// Explicit real training sequence; no generated placeholder levels.
const journeyGames = ['orbit','echo','wind','schulte','stroop','gono','shade','crystal','fireflies','constellations'];
const eggSkins = ['silver', 'blue', 'purple', 'gold', 'red'];
const eggRarities = ['common', 'rare', 'epic', 'legendary', 'mythic'];
const eggPrice = 60;
const eggActions = [5, 7, 10, 14, 19];
// Conditional chance to improve the shell at each completed tier, not the
// unconditional chance of receiving a particular pet.
const eggChances = [57, 44, 32, 20, 0];
/// Fixed periodic guarantees; rare drops do not reset these counters.
int hatchesUntilGuarantee(int completed, int period) => period - completed % period;


const removedPetCompensation = {'starlight_cat':20,'star_wisp':20,'crystal_golem':20,'leaf_spirit':20,'shadow_bat':20,'moon_jelly':60,'phoenix':60};
const featuredPets = ['stella','kitsune','fenrir','daffnia','leviathan'];
// A fixed shuffled order and global UTC anchor keep the offline cycle identical.
const eventCycle = ['daffnia','leviathan','stella'];
final eventCycleAnchor = DateTime.utc(2026,12,6,3);
DateTime bannerWeek(DateTime now) => DateTime(now.year,now.month,now.day - now.weekday + 1);
// Moscow is UTC+3, independent of the device's local time zone.
DateTime nextMoscowBannerChange(DateTime now) {
  final utc=now.toUtc();final moscow=utc.add(const Duration(hours:3));
  final days=(DateTime.sunday-moscow.weekday)%7;
  var change=DateTime.utc(moscow.year,moscow.month,moscow.day+days,3);
  if(!change.isAfter(utc)) change=change.add(const Duration(days:7));
  return change;
}


class FestivalWindow {
  FestivalWindow(DateTime now)
      : start=DateTime(now.year, now.month, 1),
        end=DateTime(now.year, now.month, 8),
        next=DateTime(now.year, now.month+1, 1),
        active=now.day<8;
  final DateTime start, end, next;
  final bool active;
  String get key => '${start.year}-${start.month.toString().padLeft(2,'0')}';
  DateTime get deadline => active ? end : next;
}
String festivalCountdown(Duration remaining) {
  final minutes = max(1, (remaining.inSeconds / 60).ceil());
  final days=minutes ~/ 1440, hours=(minutes%1440)~/60, mins=minutes%60;
  if(days>0) return '$days дн. $hours ч.';
  if(hours>0) return '$hours ч. $mins мин.';
  return '$mins мин.';
}

class SystemMail {
  const SystemMail(this.id,this.title,this.body,this.gems,{this.deadline,this.sender='команда Лунной долины'}) : releaseDate=null, expiredUpdate=false;
  // New update letters require a release calendar date (year, month, day).
  const SystemMail.update(this.id,this.title,this.body,this.gems,{required (int, int, int) releaseDate,this.sender='команда Лунной долины'}) : releaseDate=releaseDate, deadline=null, expiredUpdate=false;
  const SystemMail.expiredUpdate(this.id,this.title,this.body,this.gems,{this.sender='команда Лунной долины'}) : deadline=null, releaseDate=null, expiredUpdate=true;
  final String id,title,body,sender;final int gems;
  final DateTime? deadline;
  final (int, int, int)? releaseDate;
  final bool expiredUpdate;
  bool get isUpdate => releaseDate!=null || expiredUpdate;
  bool get hasValidReleaseDate {
    final date=releaseDate;
    if(date==null || date.$1<1 || date.$1>9999) return false;
    final start=DateTime(date.$1,date.$2,date.$3);
    return start.year==date.$1 && start.month==date.$2 && start.day==date.$3;
  }
  DateTime get releaseStart { final date=releaseDate!; return DateTime(date.$1,date.$2,date.$3); }
  // Construct the next local midnight by calendar fields, not 72 hours (DST).
  DateTime get updateDeadline { final date=releaseDate!; return DateTime(date.$1,date.$2,date.$3+3); }
}
const systemMail = [
  SystemMail.expiredUpdate('journey_depth_update','Обновление: Путь',
    'Дорогой путешественник! У сцены Пути уточнены контуры цветов, арок и островов, а закрытые участки облаков восстановлены приблизительно. Луна осталась частью дальнего плана. Исправлены области касания яйца и кнопок на главном экране при загрузке изображений, а также остановка таймера экрана загрузки.\n\nПрими 60 алмазов в подарок!',60),
  SystemMail.expiredUpdate('sunlit_refinement_update','Обновление: дневная долина',
    'Дорогой путешественник! Мы уточнили контуры дерева, фонариков, домика и замка в дневной долине, а скрытое за ними небо и пейзаж восстановили приблизительно.\n\nПрими 60 алмазов в подарок!',60),
  SystemMail.expiredUpdate('underwater_depth_update','Обновление: глубины долины',
    'Дорогой путешественник! У подводной сцены уточнены контуры кораллов и арок, в долине сакуры — деревьев и ворот, в лунной долине — скал, замка и кристаллов, а в магазине — дерева и прилавка с фонариками. Скрытые участки восстановлены приблизительно, чтобы фоны глубже реагировали на наклон.\n\nПрими 60 алмазов в подарок!',60),
  SystemMail.expiredUpdate('layered_valley_update','Обновление: свет и глубина',
    'Дорогой путешественник! В дневной долине уточнены контуры переднего и среднего планов и восстановлены скрытые участки. При эволюции мягкая аура появляется за питомцем, а искры — перед ним; частицы фона получили разную глубину.\n\nПрими 60 алмазов в подарок!',60),
  SystemMail.expiredUpdate('pet_reactions_update','Обновление: питомцы и долина',
    'Дорогой путешественник! Мы обновили Лунную долину:\n\n• Питомцы моргают и реагируют на прикосновения: поглаживание сопровождается сердечками, наклоном и лёгким растяжением по направлению жеста; тап вызывает отдельную реакцию. Даффния не моргает.\n• Добавлены звуковые реакции питомцев.\n• Эволюция получила разные звуки для стадий, свечение по редкости и новые подписи форм. В коллекции появились цвета редкости и история новых эволюций.\n• Добавлена музыкальная игра «Звёздное пианино» со звёздами и цветными кометами.\n• Двенадцать фонов разделены на более крупные планы; картинка питомца получает перспективный эффект при наклоне телефона. Общие элементы вкладок приведены к единому стилю.\n• Закрытые острова на Пути стали чёрно-белыми, а баннер призыва заполняет рамку без пустых краёв.\n\nВ качестве компенсации прими 100 алмазов!',100),
  SystemMail.expiredUpdate('marine_update','Обновление: подводный мир',
    'Дорогой путешественник! В долине появились подводные питомцы: Фламме, Фосмерин, Нери, Паф, Марта, Ноктарриус и Левиафан. Даффния получила новый облик, а Сол стал редким.\n\nСобытийные мифические герои сменяются каждое воскресенье в 06:00 МСК. Обновлены баннеры, кнопки и почта; открытые формы питомцев можно выбирать. В благодарность за ожидание прими 60 алмазов!',60),
  SystemMail('welcome','Подарок долины','Спасибо, что путешествуешь по Лунной долине! Прими небольшой подарок.',10),
];

class HatchResult {
  HatchResult(this.pet, this.isNew, this.gems);
  final Pet pet;
  final bool isNew;
  final int gems;
}

class ValleyState extends ChangeNotifier {
  ValleyState(this.prefs, {DateTime Function()? clock, this.systemMessages=systemMail}) : _clock=clock ?? DateTime.now { _ensureSystemMailDates(); }
  final SharedPreferences prefs;
  final DateTime Function() _clock;
  final List<SystemMail> systemMessages;
  static const key = 'lunar_valley_mobile_v1';
  int coins = 120, gems = 60, eggs = 0, tier = 0, hits = 0;
  int playerLevel = 1, playerXp = 0, gamesPlayed = 0, lastAccuracy = 0, bestReaction = 0, affection = 0;
  String name = 'Артур', activePet = 'shadow_cat', avatar = 'assets/streak/main_avatar.png';
  bool sound = true, music = true, particles = true, backgroundMotion = true, remindersEnabled = false, notificationPrompted = false, dailyClaimed = false, mailClaimed = false;
  List<String> owned = ['shadow_cat'], claimedQuests = [];
  String festivalClaimed = '';
  int checkinDay=0; String checkinLast='', weeklyClaimed='', dailyQuestClaimed='';
  int summonRemaining=0;
  String summonFeatured='';
  List<dynamic> summonHistory=[];
  int classicHatches=0, eventHatches=0;
  String eventBannerUntil='';
  int journeyRewardBaseline=0;
  List<int> journeyRewardsClaimed=[];
  // Retained as a compatibility no-op: all profiles now share the calendar.
  void ensureEventBannerDeadline(DateTime now) {}
  String? eventHero(DateTime now) {
    final weeks=(now.toUtc().difference(eventCycleAnchor).inMilliseconds / const Duration(days:7).inMilliseconds).floor();
    return eventCycle[weeks % eventCycle.length];
  }
  bool eventAvailable(DateTime now) => true;
  DateTime? get eventDeadline=>DateTime.tryParse(eventBannerUntil)?.toUtc();
  DateTime? eventDeadlineAt(DateTime now) => nextMoscowBannerChange(now);
  List<String> redeemedPromos=[];
  List<String> readMail=[], deletedMail=[];
  bool updateMailClaimed=false, reactionsUpdateMailClaimed=false, layeredValleyMailClaimed=false, underwaterDepthMailClaimed=false, sunlitRefinementMailClaimed=false, journeyDepthMailClaimed=false;
  // Non-update letters retain their original first-launch arrival times.
  // Keep expired dates as tombstones so a restart never grants a fresh window.
  Map<String,String> mailReceivedAt={};
  List<String> birthdayMailClaimed=[], claimedUpdateMail=[];
  bool _ensureSystemMailDates() {
    var changed=false;
    final now=_clock().toUtc().toIso8601String();
    for(final mail in systemMessages) {
      if(mail.isUpdate) continue;
      if(DateTime.tryParse(mailReceivedAt[mail.id] ?? '')==null) {
        mailReceivedAt[mail.id]=now;changed=true;
      }
    }
    return changed;
  }
  DateTime get mailNow => _clock();
  DateTime mailDeadline(SystemMail mail) => mail.deadline ?? (mail.releaseDate!=null ? mail.updateDeadline :
      mail.expiredUpdate ? DateTime(1970) : DateTime.parse(mailReceivedAt[mail.id]!).add(const Duration(days:3)));
  List<SystemMail> get availableMail {
    final now=_clock();final local=now.toLocal();
    final birthdays=<SystemMail>[];
    for(final pet in pets) {
      final date=petBirthdays[pet.id];
      if(!owned.contains(pet.id) || date==null || date.$1!=local.month || date.$2!=local.day) continue;
      birthdays.add(SystemMail('birthday_${pet.id}_${local.year}', 'День рождения: ${pet.name}',
        'Сегодня день рождения питомца ${pet.name}! Спасибо, что путешествуешь вместе с нами. Прими праздничный подарок!', 20,
        sender:pet.name, deadline:DateTime(local.year,local.month,local.day+1)));
    }
    return [...birthdays,...systemMessages].where((m)=>!m.expiredUpdate && (m.releaseDate==null || (m.hasValidReleaseDate && !now.isBefore(m.releaseStart))) && !deletedMail.contains(m.id) && now.isBefore(mailDeadline(m))).toList();
  }
  bool mailRewardClaimed(String id)=>id.startsWith('birthday_') ? birthdayMailClaimed.contains(id) : id=='welcome' ? mailClaimed : id=='marine_update' ? updateMailClaimed : id=='pet_reactions_update' ? reactionsUpdateMailClaimed : id=='layered_valley_update' ? layeredValleyMailClaimed : id=='underwater_depth_update' ? underwaterDepthMailClaimed : id=='sunlit_refinement_update' ? sunlitRefinementMailClaimed : id=='journey_depth_update' ? journeyDepthMailClaimed : claimedUpdateMail.contains(id);
  void _setMailRewardClaimed(String id) {
    if(id.startsWith('birthday_')) {birthdayMailClaimed.add(id);}
    else if(id=='welcome') {mailClaimed=true;}
    else if(id=='marine_update') {updateMailClaimed=true;}
    else if(id=='pet_reactions_update') {reactionsUpdateMailClaimed=true;}
    else if(id=='layered_valley_update') {layeredValleyMailClaimed=true;}
    else if(id=='underwater_depth_update') {underwaterDepthMailClaimed=true;}
    else if(id=='sunlit_refinement_update') {sunlitRefinementMailClaimed=true;}
    else if(id=='journey_depth_update') {journeyDepthMailClaimed=true;}
    else {claimedUpdateMail.add(id);}
  }
  bool get hasMailReward => availableMail.any((m)=>!mailRewardClaimed(m.id));
  void markMailRead(String id) {
    if(!availableMail.any((m)=>m.id==id) || readMail.contains(id)) return;
    readMail.add(id);update();
  }
  bool claimMail(String id) {
    final matches=availableMail.where((m)=>m.id==id);
    if(matches.isEmpty || mailRewardClaimed(id)) return false;
    final mail=matches.first;
    _setMailRewardClaimed(id);
    gems+=mail.gems;if(!readMail.contains(id)) readMail.add(id);update();return true;
  }
  void claimAllMail() {
    var changed=false;
    for(final m in availableMail) {
      if(mailRewardClaimed(m.id)) continue;
      _setMailRewardClaimed(m.id);
      gems+=m.gems;if(!readMail.contains(m.id)) readMail.add(m.id);changed=true;
    }
    if(changed) update();
  }
  void deleteReadMail() {
    var changed=false;
    for(final m in availableMail) {
      if(readMail.contains(m.id) && mailRewardClaimed(m.id)) {deletedMail.add(m.id);changed=true;}
    }
    if(changed) update();
  }
  String redeemPromo(String value) {
    final code=value.trim();
    if(code!='1000' && code!='1001' && code!='1002') return 'Неизвестный промокод';
    if(redeemedPromos.contains(code)) return 'Промокод уже использован';
    if(code=='1002' && prologueStarted && !prologueComplete && !owned.contains('shadow_cat')) {
      return 'Сначала открой стартовое яйцо';
    }
    if(code=='1000') { gems+=1000; }
    else if(code=='1001') {
      if(!owned.contains('daffnia')) owned.add('daffnia');
      final data=petData('daffnia');
      data['level']=99;data['xp']=0;progress['daffnia']=data;
    } else {
      // Legacy pets are not available to summon and must not be restored.
      // Preserve existing levels, experience, selected appearance and metadata.
      for(final pet in pets.where((pet)=>pet.summonable)) {
        if(!owned.contains(pet.id)) owned.add(pet.id);
        final data=petData(pet.id);
        data['stage']=pet.formCount-1;
        progress[pet.id]=data;
      }
      gems+=99999;
    }
    redeemedPromos.add(code);update();
    return code=='1000' ? 'Получено 1000 алмазов' : code=='1001' ? 'Даффния получила 99 уровень' : 'Открыты все доступные питомцы и их формы, получено 99999 алмазов';
  }
  bool profileRegistered = false;
  bool prologueStarted=false, prologueComplete=false, legacyRegistration=false;
  int prologueStep=0;
  void startPrologue() {
    if(prologueComplete || prologueStarted || legacyRegistration) return;
    prologueStarted=true;
    // Only brand-new or explicitly reset profiles enter this flow.
    owned.remove('shadow_cat');progress.remove('shadow_cat');
    update();
  }
  void finishWake() {if(!prologueComplete && prologueStep==0){prologueStep=1;update();}}
  bool enterPrologueName(String value) {
    final trimmed=value.trim();if(prologueStep!=5 || trimmed.isEmpty) return false;
    name=trimmed;profileRegistered=true;prologueStep=6;update();return true;
  }
  void advancePrologue() {
    if(prologueComplete) return;
    if((prologueStep>=1 && prologueStep<5) || prologueStep==6 || (prologueStep>=11 && prologueStep<14)) {prologueStep++;update();return;}
    if(prologueStep==7) {eggs++;tier=0;hits=0;prologueStep=10;update();return;}
    if(prologueStep==14) {prologueComplete=true;profileRegistered=true;update();}
  }
  HatchResult? hitStarterEgg() {
    if(prologueComplete || prologueStep!=10 || eggs<1) return null;
    hits++;
    if(hits<eggActions[0]) {update();return null;}
    final first=!owned.contains('shadow_cat');
    if(first) {owned.add('shadow_cat');progress['shadow_cat']={'level':1,'xp':0,'stage':0};}
    activePet='shadow_cat';eggs--;tier=0;hits=0;prologueStep=11;update();
    return HatchResult(pets.firstWhere((p)=>p.id=='shadow_cat'),first,0);
  }
  int journeyCompleted = 0;
  bool journeyChestClaimed = false;
  int loginStreak = 0;
  String lastLoginDay = '';
  double boostMultiplier = 1;
  String boostExpires = '';
  DateTime? get lastLogin => DateTime.tryParse(lastLoginDay);
  bool streakSavedToday(DateTime now) {
    final last=lastLogin;
    return loginStreak>0 && last!=null && last.year==now.year && last.month==now.month && last.day==now.day;
  }
  DateTime? get streakDeadline {
    final day=lastLogin;
    if(day==null || loginStreak==0) return null;
    final freezes=(inventory['streakFreeze'] as int? ?? 0).clamp(0,999).toInt();
    return DateTime(day.year,day.month,day.day+2+freezes);
  }
  void recordDailyLogin(DateTime now) {
    final today=DateTime(now.year,now.month,now.day);
    final previous=lastLogin;
    if(previous!=null) {
      final diff=DateTime.utc(today.year,today.month,today.day).difference(DateTime.utc(previous.year,previous.month,previous.day)).inDays;
      if(diff<=0) return; // A repeated entry or a clock moving backwards.
      final missed=diff-1;
      final freezes=inventory['streakFreeze'] as int? ?? 0;
      if(missed>freezes) {inventory['streakFreeze']=0;loginStreak=1;}
      else { inventory['streakFreeze']=freezes-missed; loginStreak++; }
    } else {loginStreak=1;}
    lastLoginDay=today.toIso8601String();update();
  }
  int streakIconStage(DateTime now) {
    final deadline=streakDeadline;if(deadline==null) return -1;
    final remaining=deadline.difference(now);
    if(remaining>const Duration(hours:24)) return -1;
    if(remaining<=Duration.zero) return 5;
    if(remaining<=const Duration(hours:1)) return 4;
    if(remaining<=const Duration(hours:3)) return 3;
    if(remaining<=const Duration(hours:6)) return 2;
    if(remaining<=const Duration(hours:12)) return 1;
    return 0;
  }
  bool buyItem(String id,int price,{bool coinsCurrency=false}) {
    if(price<=0 || id=='lantern' || id=='trail' || (coinsCurrency ? coins<price : gems<price)) return false;
    if(coinsCurrency) {coins-=price;} else {gems-=price;}
    inventory[id]=(inventory[id] as int? ?? 0)+1;update();return true;
  }
  bool useBoost(String id,DateTime now) {
    const multipliers={'xp15':1.5,'xp2':2.0,'xp3':3.0};
    final value=multipliers[id];if(value==null || (inventory[id] as int? ?? 0)<1) return false;
    // Do not silently replace an active boost.
    if(currentBoost(now)>1) return false;
    inventory[id]--;boostMultiplier=value;boostExpires=now.add(const Duration(hours:1)).toIso8601String();update();return true;
  }
  double currentBoost(DateTime now) {
    final expiry=DateTime.tryParse(boostExpires);
    return expiry!=null && now.isBefore(expiry) ? boostMultiplier : 1;
  }

  Map<String, dynamic> progress = {'shadow_cat': {'level':1, 'xp':0, 'stage':0}};
  Map<String, dynamic> inventory = {};
  List<dynamic> history = [];
  Pet get pet => pets.firstWhere((p) => p.id == activePet, orElse: () => pets.first);
  Map<String, dynamic> petData(String id) => Map<String, dynamic>.from(progress[id] as Map? ?? {'level':1, 'xp':0, 'stage':0});
  int get unlockedStage => (petData(activePet)['stage'] as int? ?? 0).clamp(0, pet.formCount-1).toInt();
  int get stage => (petData(activePet)['appearance'] as int? ?? unlockedStage).clamp(0, unlockedStage).toInt();
  bool selectAppearance(int value) {
    if(value<0 || value>unlockedStage) return false;
    final data=petData(activePet);data['appearance']=value;progress[activePet]=data;update();return true;
  }
  // Divide each rarity's hit threshold into three consecutive crack stages.
  int get eggStage => ((hits * 3) ~/ eggActions[tier]).clamp(0, 2).toInt() + 1;
  String get eggImage => 'assets/pets/egg_${eggSkins[tier]}_stage$eggStage.png';

  void load() {
    try {
      final raw = prefs.getString(key);
      if (raw == null) { update(); return; }
      final m = jsonDecode(raw) as Map<String, dynamic>;
      // Existing saves predate registration and keep their profile unchanged.
      profileRegistered=m['profileRegistered']??true;
      legacyRegistration=m['legacyRegistration'] as bool? ?? (!m.containsKey('prologueStarted') && !profileRegistered);
      prologueStarted=m['prologueStarted'] as bool? ?? false;prologueComplete=m['prologueComplete'] as bool? ?? profileRegistered;
      prologueStep=((m['prologueStep'] as int?)??0).clamp(0,14).toInt();
      // Older unfinished scripts had two extra dialogue pages before the egg.
      // Rewind only those pages; never reset the egg, pet, or completed profiles.
      if((m['prologueVersion'] as int? ?? 1)<2 && !prologueComplete && (prologueStep==8 || prologueStep==9)) prologueStep=7;
      journeyCompleted=((m['journeyCompleted'] as int?)??0).clamp(0,1000000).toInt();
      journeyChestClaimed=m['journeyChestClaimed']??false;
      journeyRewardBaseline=((m['journeyRewardBaseline'] as int?) ?? (journeyCompleted~/5)*5).clamp(0,1000000).toInt();
      journeyRewardsClaimed=List<int>.from(m['journeyRewardsClaimed']??[]);
      classicHatches=((m['classicHatches'] as int?)??0).clamp(0,1000000000).toInt();
      eventHatches=((m['eventHatches'] as int?)??0).clamp(0,1000000000).toInt();
      eventBannerUntil=m['eventBannerUntil'] as String? ?? '';
      redeemedPromos=List<String>.from(m['redeemedPromos']??[]);
      final storedMailDates=m['mailReceivedAt'];
      mailReceivedAt = storedMailDates is Map
          ? {for(final entry in storedMailDates.entries) if(entry.key is String && entry.value is String) entry.key as String:entry.value as String}
          : {};
      claimedUpdateMail = m['claimedUpdateMail'] is List ? (m['claimedUpdateMail'] as List).whereType<String>().toList() : [];
      birthdayMailClaimed = m['birthdayMailClaimed'] is List
          ? (m['birthdayMailClaimed'] as List).whereType<String>().toList() : [];
      readMail=List<String>.from(m['readMail']??[]);deletedMail=List<String>.from(m['deletedMail']??[]);updateMailClaimed=m['updateMailClaimed'] as bool? ?? false;reactionsUpdateMailClaimed=m['reactionsUpdateMailClaimed'] as bool? ?? false;layeredValleyMailClaimed=m['layeredValleyMailClaimed'] as bool? ?? false;underwaterDepthMailClaimed=m['underwaterDepthMailClaimed'] as bool? ?? false;sunlitRefinementMailClaimed=m['sunlitRefinementMailClaimed'] as bool? ?? false;journeyDepthMailClaimed=m['journeyDepthMailClaimed'] as bool? ?? false;
      loginStreak=m['loginStreak']??0;lastLoginDay=m['lastLoginDay']??'';boostMultiplier=(m['boostMultiplier'] as num?)?.toDouble()??1;boostExpires=m['boostExpires']??'';
      coins=m['coins']??coins; gems=m['gems']??gems; eggs=m['eggs']??eggs;
      tier=((m['tier'] as int?)??0).clamp(0,4).toInt(); hits=((m['hits'] as int?)??0).clamp(0,eggActions[tier]-1).toInt();
      playerLevel=m['playerLevel']??1; playerXp=m['playerXp']??0; gamesPlayed=m['gamesPlayed']??0;
      lastAccuracy=m['lastAccuracy']??0; bestReaction=m['bestReaction']??0; affection=m['affection']??0;
      name=m['name']??name; activePet=m['activePet']??activePet; avatar=m['avatar']??avatar;
      sound=m['sound']??true; music=m['music']??true; particles=m['particles']??true; backgroundMotion=m['backgroundMotion'] as bool? ?? true; remindersEnabled=m['remindersEnabled'] as bool? ?? false; notificationPrompted=m['notificationPrompted'] as bool? ?? false;
      dailyClaimed=m['dailyClaimed']??false; mailClaimed=m['mailClaimed']??false;
      checkinDay=((m['checkinDay'] as int?)??0).clamp(0,7).toInt();checkinLast=m['checkinLast']??'';weeklyClaimed=m['weeklyClaimed']??'';dailyQuestClaimed=m['dailyQuestClaimed']??'';
      final oldOwned=List<String>.from(m['owned']??owned);
      for(final id in oldOwned.toSet()) { gems+=removedPetCompensation[id] ?? 0; }
      owned=oldOwned.where((id)=>pets.any((p)=>p.id==id)).toList();
      if(avatar=='assets/ui/01_avatar.png' || removedPetCompensation.keys.any((id)=>avatar.startsWith('assets/pets/${id}_'))) avatar='assets/streak/main_avatar.png';
      if (owned.isEmpty && (!prologueStarted || prologueComplete)) owned=['shadow_cat'];
      if (owned.isNotEmpty && !owned.contains(activePet)) activePet=owned.first;
      progress=Map<String,dynamic>.from(m['progress']??progress); for(final id in removedPetCompensation.keys) {progress.remove(id);}
      summonRemaining=((m['summonRemaining'] as int?)??0).clamp(0,eggs.clamp(0,5)).toInt();
      summonFeatured=featuredPets.contains(m['summonFeatured']) ? m['summonFeatured'] as String : '';
      if(summonRemaining==0) summonFeatured='';
      summonHistory=List<dynamic>.from(m['summonHistory']??[]).take(30).toList();
      inventory=Map<String,dynamic>.from(m['inventory']??{});
      var decorationRefund=false;
      for(final id in ['lantern','trail']) {
        final held=inventory.remove(id) as int? ?? 0;
        final placed=inventory.remove('placed_$id') as int? ?? (inventory['active_$id']==true?1:0);
        inventory.remove('active_$id');
        if(held+placed>0) { if(id=='lantern') {coins+=(held+placed)*180;} else {gems+=(held+placed)*30;} decorationRefund=true; }
      }
      claimedQuests=List<String>.from(m['claimedQuests']??[]); history=List<dynamic>.from(m['history']??[]); festivalClaimed=m['festivalClaimed']??'';
      final newMailDates=_ensureSystemMailDates();
      if(oldOwned.any(removedPetCompensation.containsKey) || decorationRefund || !m.containsKey('journeyRewardBaseline') || newMailDates) update();
    } catch (_) { // A corrupt local save should not prevent the app from opening.
      prefs.remove(key);
    }
  }
  void update() {
    _ensureSystemMailDates();
    prefs.setString(key, jsonEncode({'coins':coins,'gems':gems,'eggs':eggs,'tier':tier,'hits':hits,
      'playerLevel':playerLevel,'playerXp':playerXp,'gamesPlayed':gamesPlayed,'lastAccuracy':lastAccuracy,
      'bestReaction':bestReaction,'affection':affection,'name':name,'activePet':activePet,'avatar':avatar,
      'sound':sound,'music':music,'particles':particles,'backgroundMotion':backgroundMotion,'remindersEnabled':remindersEnabled,'notificationPrompted':notificationPrompted,'dailyClaimed':dailyClaimed,'mailClaimed':mailClaimed,
      'checkinDay':checkinDay,'checkinLast':checkinLast,'weeklyClaimed':weeklyClaimed,'dailyQuestClaimed':dailyQuestClaimed,
      'summonRemaining':summonRemaining,'summonFeatured':summonFeatured,'summonHistory':summonHistory,'classicHatches':classicHatches,'eventHatches':eventHatches,'eventBannerUntil':eventBannerUntil,'journeyRewardBaseline':journeyRewardBaseline,'journeyRewardsClaimed':journeyRewardsClaimed,
      'mailReceivedAt':mailReceivedAt,'claimedUpdateMail':claimedUpdateMail,'birthdayMailClaimed':birthdayMailClaimed,'redeemedPromos':redeemedPromos,'readMail':readMail,'deletedMail':deletedMail,'updateMailClaimed':updateMailClaimed,'reactionsUpdateMailClaimed':reactionsUpdateMailClaimed,'layeredValleyMailClaimed':layeredValleyMailClaimed,'underwaterDepthMailClaimed':underwaterDepthMailClaimed,'sunlitRefinementMailClaimed':sunlitRefinementMailClaimed,'journeyDepthMailClaimed':journeyDepthMailClaimed,'owned':owned,'progress':progress,'inventory':inventory,'claimedQuests':claimedQuests,'history':history,'festivalClaimed':festivalClaimed,'profileRegistered':profileRegistered,'prologueStarted':prologueStarted,'prologueComplete':prologueComplete,'legacyRegistration':legacyRegistration,'prologueStep':prologueStep,'prologueVersion':2,'journeyCompleted':journeyCompleted,'journeyChestClaimed':journeyChestClaimed,'loginStreak':loginStreak,'lastLoginDay':lastLoginDay,'boostMultiplier':boostMultiplier,'boostExpires':boostExpires}));
    notifyListeners();
  }
  void reset() {
    coins=120; gems=60; eggs=0; tier=0; hits=0; playerLevel=1; playerXp=0;
    gamesPlayed=0; lastAccuracy=0; bestReaction=0; affection=0;
    name='Артур'; activePet='shadow_cat'; avatar='assets/streak/main_avatar.png';
    sound=true; music=true; particles=true; backgroundMotion=true; remindersEnabled=false; dailyClaimed=false; mailClaimed=false;
    owned=['shadow_cat']; claimedQuests=[]; progress={'shadow_cat': {'level':1,'xp':0,'stage':0}};
    mailReceivedAt={};birthdayMailClaimed=[];claimedUpdateMail=[];redeemedPromos=[];readMail=[];deletedMail=[];updateMailClaimed=false;reactionsUpdateMailClaimed=false;layeredValleyMailClaimed=false;underwaterDepthMailClaimed=false;sunlitRefinementMailClaimed=false;journeyDepthMailClaimed=false; inventory={}; history=[]; summonRemaining=0;summonFeatured='';summonHistory=[];classicHatches=0;eventHatches=0;journeyRewardBaseline=0;journeyRewardsClaimed=[];checkinDay=0;checkinLast='';weeklyClaimed='';dailyQuestClaimed=''; festivalClaimed=''; profileRegistered=false;prologueStarted=false;prologueComplete=false;legacyRegistration=false;prologueStep=0; journeyCompleted=0; journeyChestClaimed=false; loginStreak=0;lastLoginDay='';boostMultiplier=1;boostExpires=''; update();
  }
  int _calendarDiff(DateTime a,DateTime b)=>DateTime.utc(a.year,a.month,a.day).difference(DateTime.utc(b.year,b.month,b.day)).inDays;
  bool canClaimCheckin(DateTime now) {final last=DateTime.tryParse(checkinLast);return last==null || _calendarDiff(now,last)>0;}
  int nextCheckinDay(DateTime now) {
    final last=DateTime.tryParse(checkinLast);
    if(last==null || _calendarDiff(now,last)>1 || checkinDay>=7) return 1;
    return checkinDay+1;
  }
  bool claimCheckin(DateTime now) {
    if(!canClaimCheckin(now)) return false;
    checkinDay=nextCheckinDay(now);checkinLast=DateTime(now.year,now.month,now.day).toIso8601String();
    switch(checkinDay) {
      case 1: gems+=5;
      case 2: coins+=100;
      case 3: gems+=10;
      case 4: coins+=150;
      case 5: gems+=15;
      case 6: coins+=250;
      case 7:
        final remaining=pets.where((p)=>p.rarity=='epic' && p.summonable && !owned.contains(p.id));
        if(remaining.isEmpty) {gems+=20;} else {final reward=remaining.first;owned.add(reward.id);progress[reward.id]={'level':1,'xp':0,'stage':0};}
    }
    update();return true;
  }
  String dayKey(DateTime now)=>DateTime(now.year,now.month,now.day).toIso8601String();
  bool dailyQuestReady(DateTime now)=>dailyQuestClaimed!=dayKey(now) && history.any((h){final d=DateTime.tryParse(h['time'] as String? ?? '');return d!=null && _calendarDiff(now,d)==0 && !d.isAfter(now);});
  bool claimDailyQuest(DateTime now){if(!dailyQuestReady(now))return false;dailyQuestClaimed=dayKey(now);gems+=5;update();return true;}
  int weeklyGames(DateTime now) {
    final start=bannerWeek(now);final end=DateTime(start.year,start.month,start.day+7);
    return history.where((h){final d=DateTime.tryParse(h['time'] as String? ?? '');return d!=null && !d.isBefore(start) && d.isBefore(end) && !d.isAfter(now);}).length;
  }
  bool weeklyRewardReady(DateTime now)=>weeklyClaimed!=bannerWeek(now).toIso8601String() && weeklyGames(now)>=5;
  bool claimWeekly(DateTime now) {if(!weeklyRewardReady(now))return false;weeklyClaimed=bannerWeek(now).toIso8601String();gems+=25;inventory['evolutionStone']=(inventory['evolutionStone'] as int? ?? 0)+1;update();return true;}
  int festivalGames(DateTime now) {
    final f=FestivalWindow(now);
    if(!f.active) return 0;
    return history.where((item) {
      final date=DateTime.tryParse(item['time'] as String? ?? '');
      return date!=null && !date.isBefore(f.start) && date.isBefore(f.end) && !date.isAfter(now);
    }).length;
  }
  bool claimFestival(DateTime now) {
    final f=FestivalWindow(now);
    if(!f.active || festivalGames(now)<3 || festivalClaimed==f.key) return false;
    festivalClaimed=f.key; gems+=20; update(); return true;
  }
  bool exchangeGemsForCoins({int gemsCost=1,int coinAmount=100}) {
    if(gemsCost<=0 || coinAmount<=0 || gems<gemsCost) return false;
    gems-=gemsCost;coins+=coinAmount;update();return true;
  }
  // Local test grants are not real purchases and are not server-secured.
  void grantTestCurrency({int gemsAmount=0,int coinsAmount=0}) {
    if(gemsAmount<0 || coinsAmount<0) return;
    gems+=gemsAmount;coins+=coinsAmount;update();
  }
  int? get nextEvolutionLevel {
    final stage=petData(activePet)['stage'] as int? ?? 0;
    if(stage>=pet.formCount-1) return null;
    return evolutionLevels[pet.rarity]![stage];
  }
  bool evolveActivePet({DateTime? now}) {
    final next=nextEvolutionLevel;
    final data=petData(activePet);
    if(next==null || (data['level'] as int? ?? 1)<next || (inventory['evolutionStone'] ?? 0)<1) return false;
    data['stage']=(data['stage'] as int? ?? 0)+1;data['appearance']=data['stage'];
    final dates=Map<String,dynamic>.from(data['evolutionDates'] as Map? ?? {});
    dates['${data['stage']}']=(now ?? DateTime.now()).toIso8601String();
    data['evolutionDates']=dates;
    progress[activePet]=data; inventory['evolutionStone']--; update();return true;
  }
  bool unlockNextEvolutionForTesting() {
    final data=petData(activePet);final current=data['stage'] as int? ?? 0;
    if(current>=pet.formCount-1) return false;
    data['stage']=current+1;data['appearance']=data['stage'];progress[activePet]=data;update();return true;
  }
  bool buyEgg() { if (gems < eggPrice) return false; gems-=eggPrice; if (eggs==0) { tier=0; hits=0; } eggs++; update(); return true; }
  bool canSelectSummonBatch(int count,{String featured=''}) =>
      summonRemaining==0 && (count==1 || count==5) &&
      (featured.isEmpty || featuredPets.contains(featured)) &&
      !(featured.isNotEmpty && (hits>0 || tier>0));
  bool startSummonBatch(int count,{String featured=''}) {
    if(!canSelectSummonBatch(count,featured:featured) || eggs<count) return false;
    summonRemaining=count; summonFeatured=featured; update(); return true;
  }
  /// One atomic update after confirmation. Never charges on an invalid or
  /// already-active batch, or when the player's balance has changed.
  bool purchaseMissingAndStartSummon(int count,{String featured='',int? expectedMissing}) {
    if(!canSelectSummonBatch(count,featured:featured)) return false;
    final missing=max(0,count-eggs);final cost=missing*eggPrice;
    if(missing==0 || (expectedMissing!=null && missing!=expectedMissing) || gems<cost) return false;
    gems-=cost;eggs+=missing;summonRemaining=count;summonFeatured=featured;
    update();return true;
  }
  // Returns a reward only when the current egg hatches; one invocation is one gesture.
  HatchResult? hitEgg(Random random) {
    if (eggs <= 0) return null;
    hits++;
    if (hits < eggActions[tier]) { update(); return null; }
    if (tier < 4 && random.nextInt(100) < eggChances[tier]) { tier++; hits=0; update(); return null; }
    final isEvent=summonRemaining>0 && summonFeatured.isNotEmpty;
    final count=(isEvent?eventHatches:classicHatches)+1;
    final minimumTier=count%50==0?3:count%10==0?2:0;
    final rarity=eggRarities[max(tier,minimumTier)];
    if(isEvent){eventHatches=count;}else{classicHatches=count;}
    final candidates=pets.where((p)=>p.rarity==rarity && p.summonable && (!p.eventOnly || (isEvent && p.id==summonFeatured))).toList();
    Pet reward;
    if(rarity=='mythic' && summonRemaining>0 && summonFeatured.isNotEmpty) {
      final others=candidates.where((p)=>p.id!=summonFeatured).toList();
      reward=random.nextInt(2)==0 ? candidates.firstWhere((p)=>p.id==summonFeatured) : others[random.nextInt(others.length)];
    } else {reward=candidates[random.nextInt(candidates.length)];}
    final isNew=!owned.contains(reward.id);
    final bonus=isNew ? 0 : duplicateGems[rarity]!;
    if (isNew) { owned.add(reward.id); progress[reward.id]={'level':1,'xp':0,'stage':0}; } else { gems+=bonus; }
    summonHistory.insert(0,{'pet':reward.id,'isNew':isNew,'gems':bonus,'banner':summonFeatured,'time':DateTime.now().toIso8601String()});
    if(summonHistory.length>30) summonHistory=summonHistory.sublist(0,30);
    eggs--; tier=0; hits=0;
    if(summonRemaining>0) {summonRemaining--;if(summonRemaining==0) summonFeatured='';}
    update();
    return HatchResult(reward,isNew,bonus);
  }
  bool claimJourneyChest({Random? random}) {
    if(journeyCompleted<5 || journeyChestClaimed) return false;
    journeyChestClaimed=true; eggs++; final extras=['streakFreeze','xp15','xp2','xp3']; final item=extras[(random ?? Random()).nextInt(extras.length)]; inventory[item]=(inventory[item] as int? ?? 0)+1; inventory['lastChestReward']=item; update(); return true;
  }
  bool canClaimJourneyMilestone(int milestone) => milestone>5 && milestone%5==0 &&
      milestone<=journeyCompleted && milestone>journeyRewardBaseline && !journeyRewardsClaimed.contains(milestone);
  bool claimJourneyMilestone(int milestone) {
    if(!canClaimJourneyMilestone(milestone)) return false;
    journeyRewardsClaimed.add(milestone);eggs++;coins+=150;
    inventory['evolutionStone']=(inventory['evolutionStone'] as int? ?? 0)+1;
    update();return true;
  }
  // Only the currently available journey node can award its crystal.
  bool _completeJourneyLevel(int index, String gameId) {
    if(index!=journeyCompleted || index<0 || journeyGames[index%journeyGames.length]!=gameId) return false;
    journeyCompleted++; gems++; return true;
  }
  void recordGame(String title, int correct, int errors, List<int> times, int duration, {int? journeyIndex, String? gameId}) {
    if(journeyIndex!=null && gameId!=null) _completeJourneyLevel(journeyIndex,gameId);
    final accuracy=(100*correct/max(1,correct+errors)).round();
    final avg=times.isEmpty ? 0 : (times.reduce((a,b)=>a+b)/times.length).round();
    gamesPlayed++; lastAccuracy=accuracy;
    if (avg>0 && (bestReaction==0 || avg<bestReaction)) bestReaction=avg;
    final data=petData(activePet); var level=data['level'] as int; var xp=(data['xp'] as int)+(min(20,8+accuracy~/8)*currentBoost(DateTime.now())).round();
    while(level<99 && xp>=100+level*8) { xp-=100+level*8; level++; }
    data['level']=level; data['xp']=level>=99?0:xp; progress[activePet]=data;
    playerXp+=((8+accuracy/8)*currentBoost(DateTime.now())).round();
    while(playerLevel<99 && playerXp>=100+playerLevel*25) { playerXp-=100+playerLevel*25; playerLevel++; }
    if(playerLevel>=99) playerXp=0;
    history.insert(0,{'title':title,'accuracy':accuracy,'avg':avg,'errors':errors,'duration':duration,'time':DateTime.now().toIso8601String()});
    if(history.length>30) history=history.sublist(0,30);
    update();
  }
}
