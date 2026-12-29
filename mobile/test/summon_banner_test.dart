import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';
class Zero implements Random {
  @override int nextInt(int max)=>0;
  @override bool nextBool()=>false;
  @override double nextDouble()=>0;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('removed owl is compensated once and replaced safely', () async {
    final prefs=await SharedPreferences.getInstance();
    await prefs.setString(ValleyState.key,jsonEncode({'owned':['aurora_owl','shadow_cat'],'activePet':'aurora_owl','avatar':'assets/pets/aurora_owl_form1.png','progress':{'aurora_owl':{'level':5,'xp':0,'stage':1}},'gems':5}));
    var state=ValleyState(prefs)..load();
    expect(state.gems,65);expect(state.owned,['shadow_cat']);expect(state.activePet,'shadow_cat');
    expect(state.avatar,'assets/streak/main_avatar.png');expect(state.progress.containsKey('aurora_owl'),isFalse);
    await Future<void>.delayed(Duration.zero);
    state=ValleyState(prefs)..load();expect(state.gems,65);
  });
  test('removed companions and decorations migrate once',() async {
    final prefs=await SharedPreferences.getInstance();
    await prefs.setString(ValleyState.key,jsonEncode({'owned':['leaf_spirit','phoenix','shadow_cat'],'activePet':'leaf_spirit','avatar':'assets/pets/leaf_spirit_form1.png','progress':{'leaf_spirit':{'level':30,'xp':0,'stage':1}},'gems':5,'inventory':{'trail':1,'placed_lantern':1}}));
    var s=ValleyState(prefs)..load();expect(s.owned,['shadow_cat']);expect(s.activePet,'shadow_cat');expect(s.gems,115);expect(s.coins,300);expect(s.progress.containsKey('leaf_spirit'),false);expect(s.avatar,'assets/streak/main_avatar.png');
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();expect(s.gems,115);expect(s.coins,300);
  });
  test('banner changes Sunday 06:00 Moscow independent of device zone',(){
    expect(nextMoscowBannerChange(DateTime.utc(2026,12,3,12)),DateTime.utc(2026,12,6,3));
    expect(nextMoscowBannerChange(DateTime.utc(2026,12,6,2,59)),DateTime.utc(2026,12,6,3));
    expect(nextMoscowBannerChange(DateTime.utc(2026,12,6,3)),DateTime.utc(2026,12,13,3));
  });
  test('five separate eggs persist with the originally selected banner',() async {
    final prefs=await SharedPreferences.getInstance();var s=ValleyState(prefs)..eggs=5;
    expect(s.startSummonBatch(5,featured:'stella'),true);s.tier=4;s.hits=eggActions[4]-1;
    final h=s.hitEgg(Zero());expect(h!.pet.id,'stella');expect(s.summonRemaining,4);expect(s.eggs,4);expect(s.startSummonBatch(1,featured:'fenrir'),false);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();expect(s.summonFeatured,'stella');expect(s.summonRemaining,4);expect(s.summonHistory.length,1);
    for(var i=0;i<4;i++){s.tier=4;s.hits=eggActions[4]-1;s.hitEgg(Zero());}
    expect(s.eggs,0);expect(s.summonRemaining,0);expect(s.summonFeatured,'');expect(s.summonHistory.length,5);
  });
  test('an old partially opened egg must use the classic banner',() async {
    final s=ValleyState(await SharedPreferences.getInstance())..eggs=1..hits=1;
    expect(s.startSummonBatch(1,featured:'stella'),false);expect(s.startSummonBatch(1),true);
  });
  test('daily gifts reset after missing a day and weekly award is once per week',() async {
    final s=ValleyState(await SharedPreferences.getInstance());
    expect(s.claimCheckin(DateTime(2026,1,5)),true);expect(s.claimCheckin(DateTime(2026,1,5,20)),false);
    expect(s.claimCheckin(DateTime(2026,1,6)),true);expect(s.checkinDay,2);
    expect(s.claimCheckin(DateTime(2026,1,8)),true);expect(s.checkinDay,1);
    s.history=List.generate(5,(i)=>{'time':DateTime(2026,1,5,12+i).toIso8601String()});
    expect(s.claimWeekly(DateTime(2026,1,9)),true);expect(s.claimWeekly(DateTime(2026,1,9)),false);expect(s.inventory['evolutionStone'],1);
  });
  test('seventh gift gives an unowned epic spirit',() async {
    final s=ValleyState(await SharedPreferences.getInstance());
    for(var d=1;d<=7;d++) expect(s.claimCheckin(DateTime(2026,2,d)),true);
    expect(s.owned.any((id)=>pets.any((p)=>p.id==id && p.rarity=='epic')),true);
  });
}
