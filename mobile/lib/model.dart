import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Pet {
  const Pet(this.id, this.name, this.title, this.rarity, {this.formCount=3, this.summonable=true});
  final String id, name, title, rarity;
  final int formCount;
  final bool summonable;
  String image([int stage = 0]) => 'assets/pets/${id}_form${stage.clamp(0, formCount-1).toInt() + 1}.png';
}
const pets = [
  Pet('shadow_cat', 'Сумрак', 'Кот сумеречных троп', 'common'),
  Pet('moss_turtle', 'Терри', 'Хранитель мшистого сада', 'common'),
  Pet('tide_axolotl', 'Акви', 'Дух лазурного прилива', 'rare'),
  Pet('moon_rabbit', 'Луми', 'Кролик лунных кристаллов', 'rare', formCount:1, summonable:false),
  Pet('rain_deer', 'Рин', 'Оленёнок дождевых озёр', 'rare', formCount:1, summonable:false),
  Pet('cloud_fox', 'Небби', 'Лисица небесных островов', 'epic'),
  Pet('starlight_cat', 'Астра', 'Кошка звёздного сада', 'epic'),
  Pet('aurora_stag', 'Аурия', 'Олень сияющей короны', 'legendary'),
  Pet('sun_lion', 'Сол', 'Лев солнечного зала', 'legendary'),
  Pet('dusk_moth', 'Селена', 'Мотылёк сумеречных созвездий', 'epic'),
  Pet('kitsune', 'Кицунэ', 'Девятихвостая хранительница', 'mythic'),
  Pet('fenrir', 'Фенрир', 'Волк древних рун', 'mythic'),
  Pet('velvet_cat', 'Бархат', 'Кот лунных кристаллов', 'common'),
  Pet('wood_mouse', 'Мия', 'Мышка лесных троп', 'common'),
  Pet('forest_raccoon', 'Енни', 'Енот лесных троп', 'common'),
  Pet('river_otter', 'Отти', 'Выдра речных заводей', 'rare'),
  Pet('water_drop', 'Капля', 'Дух чистой воды', 'rare'),
  Pet('tide_wisp', 'Прилив', 'Дух водных брызг', 'rare'),
  Pet('moss_wisp', 'Росток', 'Дух мшистого камня', 'rare'),
  Pet('ember_wisp', 'Уголёк', 'Дух тёплого огня', 'rare'),
  Pet('star_wisp', 'Искорка', 'Дух звёздного неба', 'epic'),
  Pet('crystal_golem', 'Кристалл', 'Страж сияющих камней', 'epic'),
  Pet('leaf_spirit', 'Листик', 'Дух цветущей рощи', 'epic'),
  Pet('shadow_bat', 'Нокси', 'Дух ночных крыльев', 'epic'),
  Pet('moon_jelly', 'Медуза', 'Дух лунного моря', 'legendary'),
  Pet('phoenix', 'Феникс', 'Дух пламенного рассвета', 'legendary'),
];
const rarityNames = {'common':'Обычный', 'rare':'Редкий', 'epic':'Эпический', 'legendary':'Легендарный', 'mythic':'Мифический'};
const duplicateGems = {'common':2, 'rare':8, 'epic':20, 'legendary':60, 'mythic':250};
// Explicit real training sequence; no generated placeholder levels.
const journeyGames = ['orbit','echo','wind','schulte','stroop','gono','shade','crystal'];
const eggSkins = ['silver', 'blue', 'purple', 'gold', 'red'];
const eggRarities = ['common', 'rare', 'epic', 'legendary', 'mythic'];
const eggActions = [6, 9, 13, 18, 24];
const eggChances = [55, 42, 30, 18, 0];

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

class HatchResult {
  HatchResult(this.pet, this.isNew, this.gems);
  final Pet pet;
  final bool isNew;
  final int gems;
}

class ValleyState extends ChangeNotifier {
  ValleyState(this.prefs);
  final SharedPreferences prefs;
  static const key = 'lunar_valley_mobile_v1';
  int coins = 120, gems = 60, eggs = 0, tier = 0, hits = 0;
  int playerLevel = 1, playerXp = 0, gamesPlayed = 0, lastAccuracy = 0, bestReaction = 0, affection = 0;
  String name = 'Артур', activePet = 'shadow_cat', avatar = 'assets/ui/01_avatar.png';
  bool sound = true, music = true, particles = true, dailyClaimed = false, mailClaimed = false;
  List<String> owned = ['shadow_cat'], claimedQuests = [];
  String festivalClaimed = '';
  bool profileRegistered = false;
  int journeyCompleted = 0;
  bool journeyChestClaimed = false;
  int loginStreak = 0;
  String lastLoginDay = '';
  double boostMultiplier = 1;
  String boostExpires = '';
  DateTime? get lastLogin => DateTime.tryParse(lastLoginDay);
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
    if(coinsCurrency ? coins<price : gems<price) return false;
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
  bool placeDecoration(String id) {
    if(id!='lantern' && id!='trail') return false;
    final available=inventory[id] as int? ?? 0;if(available<1) return false;
    final key='placed_$id';final current=inventory[key] as int? ?? 0;if(current>=12) return false;
    inventory[id]=available-1;inventory[key]=current+1;update();return true;
  }

  Map<String, dynamic> progress = {'shadow_cat': {'level':1, 'xp':0, 'stage':0}};
  Map<String, dynamic> inventory = {};
  List<dynamic> history = [];
  Pet get pet => pets.firstWhere((p) => p.id == activePet, orElse: () => pets.first);
  Map<String, dynamic> petData(String id) => Map<String, dynamic>.from(progress[id] as Map? ?? {'level':1, 'xp':0, 'stage':0});
  int get stage => (petData(activePet)['stage'] as int? ?? 0).clamp(0, 2).toInt();
  // Divide each rarity's hit threshold into three consecutive crack stages.
  int get eggStage => ((hits * 3) ~/ eggActions[tier]).clamp(0, 2).toInt() + 1;
  String get eggImage => 'assets/pets/egg_${eggSkins[tier]}_stage$eggStage.png';

  void load() {
    try {
      final raw = prefs.getString(key);
      if (raw == null) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      // Existing saves predate registration and keep their profile unchanged.
      profileRegistered=m['profileRegistered']??true;
      journeyCompleted=((m['journeyCompleted'] as int?)??0).clamp(0,1000000).toInt();
      journeyChestClaimed=m['journeyChestClaimed']??false;
      loginStreak=m['loginStreak']??0;lastLoginDay=m['lastLoginDay']??'';boostMultiplier=(m['boostMultiplier'] as num?)?.toDouble()??1;boostExpires=m['boostExpires']??'';
      coins=m['coins']??coins; gems=m['gems']??gems; eggs=m['eggs']??eggs;
      tier=((m['tier'] as int?)??0).clamp(0,4).toInt(); hits=((m['hits'] as int?)??0).clamp(0,eggActions[tier]-1).toInt();
      playerLevel=m['playerLevel']??1; playerXp=m['playerXp']??0; gamesPlayed=m['gamesPlayed']??0;
      lastAccuracy=m['lastAccuracy']??0; bestReaction=m['bestReaction']??0; affection=m['affection']??0;
      name=m['name']??name; activePet=m['activePet']??activePet; avatar=m['avatar']??avatar;
      sound=m['sound']??true; music=m['music']??true; particles=m['particles']??true;
      dailyClaimed=m['dailyClaimed']??false; mailClaimed=m['mailClaimed']??false;
      owned=List<String>.from(m['owned']??owned).where((id)=>pets.any((p)=>p.id==id)).toList();
      if (owned.isEmpty) owned=['shadow_cat'];
      if (!owned.contains(activePet)) activePet=owned.first;
      progress=Map<String,dynamic>.from(m['progress']??progress); inventory=Map<String,dynamic>.from(m['inventory']??{});
      for(final id in ['lantern','trail']) { if(inventory['active_$id']==true && inventory['placed_$id']==null) inventory['placed_$id']=1; }
      claimedQuests=List<String>.from(m['claimedQuests']??[]); history=List<dynamic>.from(m['history']??[]); festivalClaimed=m['festivalClaimed']??'';
    } catch (_) { // A corrupt local save should not prevent the app from opening.
      prefs.remove(key);
    }
  }
  void update() {
    prefs.setString(key, jsonEncode({'coins':coins,'gems':gems,'eggs':eggs,'tier':tier,'hits':hits,
      'playerLevel':playerLevel,'playerXp':playerXp,'gamesPlayed':gamesPlayed,'lastAccuracy':lastAccuracy,
      'bestReaction':bestReaction,'affection':affection,'name':name,'activePet':activePet,'avatar':avatar,
      'sound':sound,'music':music,'particles':particles,'dailyClaimed':dailyClaimed,'mailClaimed':mailClaimed,
      'owned':owned,'progress':progress,'inventory':inventory,'claimedQuests':claimedQuests,'history':history,'festivalClaimed':festivalClaimed,'profileRegistered':profileRegistered,'journeyCompleted':journeyCompleted,'journeyChestClaimed':journeyChestClaimed,'loginStreak':loginStreak,'lastLoginDay':lastLoginDay,'boostMultiplier':boostMultiplier,'boostExpires':boostExpires}));
    notifyListeners();
  }
  void reset() {
    coins=120; gems=60; eggs=0; tier=0; hits=0; playerLevel=1; playerXp=0;
    gamesPlayed=0; lastAccuracy=0; bestReaction=0; affection=0;
    name='Артур'; activePet='shadow_cat'; avatar='assets/ui/01_avatar.png';
    sound=true; music=true; particles=true; dailyClaimed=false; mailClaimed=false;
    owned=['shadow_cat']; claimedQuests=[]; progress={'shadow_cat': {'level':1,'xp':0,'stage':0}};
    inventory={}; history=[]; festivalClaimed=''; profileRegistered=false; journeyCompleted=0; journeyChestClaimed=false; loginStreak=0;lastLoginDay='';boostMultiplier=1;boostExpires=''; update();
  }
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
  bool exchangeGemsForCoins({int gemsCost=10,int coinAmount=100}) {
    if(gemsCost<=0 || coinAmount<=0 || gems<gemsCost) return false;
    gems-=gemsCost;coins+=coinAmount;update();return true;
  }
  // Local test grants are not real purchases and are not server-secured.
  void grantTestCurrency({int gemsAmount=0,int coinsAmount=0}) {
    if(gemsAmount<0 || coinsAmount<0) return;
    gems+=gemsAmount;coins+=coinsAmount;update();
  }
  bool unlockNextEvolutionForTesting() {
    final data=petData(activePet);final current=data['stage'] as int? ?? 0;
    if(current>=pet.formCount-1) return false;
    data['stage']=current+1;progress[activePet]=data;update();return true;
  }
  bool buyEgg() { if (gems < 60) return false; gems-=60; if (eggs==0) { tier=0; hits=0; } eggs++; update(); return true; }
  // Returns a reward only when the current egg hatches; one invocation is one gesture.
  HatchResult? hitEgg(Random random) {
    if (eggs <= 0) return null;
    hits++;
    if (hits < eggActions[tier]) { update(); return null; }
    if (tier < 4 && random.nextInt(100) < eggChances[tier]) { tier++; hits=0; update(); return null; }
    final rarity=eggRarities[tier];
    final candidates=pets.where((p)=>p.rarity==rarity && p.summonable).toList();
    final reward=candidates[random.nextInt(candidates.length)];
    final isNew=!owned.contains(reward.id);
    final bonus=isNew ? 0 : duplicateGems[rarity]!;
    if (isNew) { owned.add(reward.id); progress[reward.id]={'level':1,'xp':0,'stage':0}; } else { gems+=bonus; }
    eggs--; tier=0; hits=0; update();
    return HatchResult(reward,isNew,bonus);
  }
  bool claimJourneyChest({Random? random}) {
    if(journeyCompleted<5 || journeyChestClaimed) return false;
    journeyChestClaimed=true; eggs++; final extras=['streakFreeze','xp15','xp2','xp3']; final item=extras[(random ?? Random()).nextInt(extras.length)]; inventory[item]=(inventory[item] as int? ?? 0)+1; inventory['lastChestReward']=item; update(); return true;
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
