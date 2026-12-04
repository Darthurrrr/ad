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
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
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
  test('event deadline is persisted and expires at 06 Moscow',() async {
    final prefs=await SharedPreferences.getInstance();var s=ValleyState(prefs);
    s.ensureEventBannerDeadline(DateTime.utc(2026,12,3,12));
    expect(s.eventDeadline,DateTime.utc(2026,12,6,3));
    expect(s.eventAvailable(DateTime.utc(2026,12,6,2,59)),true);
    expect(s.eventHero(DateTime.utc(2026,12,6,3)),'daffnia');
    expect(s.eventDeadlineAt(DateTime.utc(2026,12,6,3)),DateTime.utc(2026,12,13,3));
    expect(s.eventAvailable(DateTime.utc(2026,12,13,3)),false);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();
    s.ensureEventBannerDeadline(DateTime.utc(2026,12,8));expect(s.eventHero(DateTime.utc(2026,12,8)),'daffnia');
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
