import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AlwaysFirst implements Random {
  @override int nextInt(int max)=>0;
  @override bool nextBool()=>false;
  @override double nextDouble()=>0;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('promo codes save once; existing Daffnia keeps unlocked forms',() async {
    final prefs=await SharedPreferences.getInstance();var s=ValleyState(prefs);
    expect(s.redeemPromo('1000'),'Получено 1000 алмазов');expect(s.gems,1060);
    expect(s.redeemPromo('1001'),'Даффния получила 99 уровень');
    expect(s.owned,contains('daffnia'));expect(s.petData('daffnia')['level'],99);
    s.activePet='daffnia';s.progress['daffnia']={'level':99,'xp':0,'stage':2};
    expect(s.selectAppearance(0),true);expect(s.stage,0);expect(s.unlockedStage,2);
    expect(s.selectAppearance(3),false);expect(s.nextEvolutionLevel,isNull);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();
    expect(s.redeemPromo('1000'),'Промокод уже использован');expect(s.gems,1060);
    expect(s.redeemPromo('1001'),'Промокод уже использован');
    expect(s.stage,0);expect(s.unlockedStage,2);
    expect(s.selectAppearance(2),true);expect(s.stage,2);
  });
  test('Daffnia is restricted to her featured banner and queues persist',() async {
    final prefs=await SharedPreferences.getInstance();var s=ValleyState(prefs)..eggs=5;
    expect(s.startSummonBatch(5,featured:'daffnia'),true);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();
    expect(s.summonFeatured,'daffnia');s.tier=4;s.hits=eggActions[4]-1;
    expect(s.hitEgg(AlwaysFirst())!.pet.id,'daffnia');expect(s.summonRemaining,4);
    expect(pets.firstWhere((p)=>p.id=='daffnia').eventOnly,true);
    expect(pets.firstWhere((p)=>p.id=='daffnia').world,'underwater');
  });
  test('promo does not relock previously evolved forms',() async {
    final s=ValleyState(await SharedPreferences.getInstance())..owned.add('daffnia')..activePet='daffnia';
    s.progress['daffnia']={'level':50,'xp':20,'stage':2,'appearance':1};
    s.redeemPromo('1001');expect(s.unlockedStage,2);expect(s.stage,1);expect(s.petData('daffnia')['level'],99);
  });
}
