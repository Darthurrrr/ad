import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';
class HighRandom implements Random {
  @override int nextInt(int max)=>max-1;
  @override bool nextBool()=>false;
  @override double nextDouble()=>.99;
}
class ConstantRandom implements Random {
  ConstantRandom(this.value);final int value;
  @override int nextInt(int max)=>value%max;
  @override bool nextBool()=>value.isOdd;
  @override double nextDouble()=>value/100;
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('small increase applies at each upgrade boundary',() async {
    expect(eggChances,[57,44,32,20,0]);
    final prefs=await SharedPreferences.getInstance();
    for(var tier=0;tier<4;tier++) {
      final upgrade=ValleyState(prefs)..eggs=1..tier=tier..hits=eggActions[tier]-1;
      expect(upgrade.hitEgg(ConstantRandom(eggChances[tier]-1)),isNull);
      expect(upgrade.tier,tier+1);expect(upgrade.classicHatches,0);
      final hatch=ValleyState(prefs)..eggs=1..tier=tier..hits=eggActions[tier]-1;
      expect(hatch.hitEgg(ConstantRandom(eggChances[tier])),isNotNull);
      expect(hatch.classicHatches,1);
    }
  });
  test('remaining guarantees count the next fixed multiples, not rare drops',(){
    for(final row in [(0,10,50),(1,9,49),(9,1,41),(10,10,40),(49,1,1),(50,10,50)]) {
      expect(hatchesUntilGuarantee(row.$1,10),row.$2);
      expect(hatchesUntilGuarantee(row.$1,50),row.$3);
    }
  });
  test('two counters and minimum rarity persist; 50 overrides 10',() async {
    final prefs=await SharedPreferences.getInstance();var s=ValleyState(prefs);
    HatchResult hatch({bool event=false,int tier=0}){
      s.eggs=1;s.tier=tier;s.hits=eggActions[tier]-1;s.summonRemaining=event?1:0;s.summonFeatured=event?'stella':'';
      return s.hitEgg(HighRandom())!;
    }
    s.classicHatches=9;expect(hatch().pet.rarity,'epic');expect(s.classicHatches,10);expect(s.eventHatches,0);
    s.eventHatches=9;expect(hatch(event:true).pet.rarity,'epic');expect(s.eventHatches,10);expect(s.classicHatches,10);
    s.classicHatches=49;expect(hatch().pet.rarity,'legendary');expect(s.classicHatches,50);
    s.eventHatches=49;expect(hatch(event:true,tier:4).pet.rarity,'mythic');expect(s.eventHatches,50);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();
    expect(s.classicHatches,50);expect(s.eventHatches,50);
  });
  test('weekly event cycle is shared and changes at Sunday 06 Moscow',() async {
    final prefs=await SharedPreferences.getInstance();
    final first=ValleyState(prefs);final second=ValleyState(prefs)..eventBannerUntil='2025-01-01T03:00:00Z';
    final dates=[DateTime.utc(2026,12,6,2,59),DateTime.utc(2026,12,6,3),DateTime.utc(2026,12,13,3),DateTime.utc(2026,12,20,3),DateTime.utc(2026,12,27,3)];
    expect(dates.map(first.eventHero).toList(),['stella','daffnia','leviathan','stella','daffnia']);
    expect(dates.map(second.eventHero).toList(),dates.map(first.eventHero).toList());
    expect(first.eventDeadlineAt(dates[1]),DateTime.utc(2026,12,13,3));
    expect(first.eventHero(DateTime.parse('2026-12-06T06:00:00+03:00')),'daffnia');
    first.eggs=5;expect(first.startSummonBatch(5,featured:'stella'),true);
    expect(first.eventHero(dates[2]),'leviathan');expect(first.summonFeatured,'stella');expect(first.summonRemaining,5);
  });
  test('old route progress is not rewarded retroactively; new milestone is once only',() async {
    final prefs=await SharedPreferences.getInstance();
    await prefs.setString(ValleyState.key,jsonEncode({'journeyCompleted':12,'journeyChestClaimed':true,'owned':['shadow_cat']}));
    var s=ValleyState(prefs)..load();
    expect(s.canClaimJourneyMilestone(10),false);expect(s.canClaimJourneyMilestone(15),false);
    s.journeyCompleted=15;expect(s.claimJourneyMilestone(15),true);
    expect(s.eggs,1);expect(s.coins,270);expect(s.inventory['evolutionStone'],1);expect(s.claimJourneyMilestone(15),false);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();
    expect(s.claimJourneyMilestone(15),false);expect(s.journeyRewardBaseline,10);
  });
}
