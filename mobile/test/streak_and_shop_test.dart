import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ZeroRandom implements Random {
  @override bool nextBool()=>false;
  @override double nextDouble()=>0;
  @override int nextInt(int max)=>0;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState s;
  setUp(() async {SharedPreferences.setMockInitialValues({});s=ValleyState(await SharedPreferences.getInstance());});
  test('one entry per calendar day, freeze consumption and expiry',() async {
    s.recordDailyLogin(DateTime(2026,12,1,12));s.recordDailyLogin(DateTime(2026,12,1,23));expect(s.loginStreak,1);
    expect(s.streakDeadline,DateTime(2026,12,3));
    s.recordDailyLogin(DateTime(2026,12,2));expect(s.loginStreak,2);
    s.inventory['streakFreeze']=1;s.update();expect(s.streakDeadline,DateTime(2026,12,5));
    s.recordDailyLogin(DateTime(2026,12,4,23));expect(s.loginStreak,3);expect(s.inventory['streakFreeze'],0);
    s.recordDailyLogin(DateTime(2026,12,6));expect(s.loginStreak,1);
    await Future<void>.delayed(Duration.zero);final loaded=ValleyState(await SharedPreferences.getInstance())..load();
    expect(loaded.loginStreak,1);expect(loaded.lastLoginDay,s.lastLoginDay);
  });
  test('streak icon changes exactly at the six boundaries',(){
    s.recordDailyLogin(DateTime(2026,12,1));final d=s.streakDeadline!;
    expect(s.streakIconStage(d.subtract(const Duration(hours:25))),-1);
    expect(s.streakIconStage(d.subtract(const Duration(hours:24))),0);
    expect(s.streakIconStage(d.subtract(const Duration(hours:12))),1);
    expect(s.streakIconStage(d.subtract(const Duration(hours:6))),2);
    expect(s.streakIconStage(d.subtract(const Duration(hours:3))),3);
    expect(s.streakIconStage(d.subtract(const Duration(hours:1))),4);
    expect(s.streakIconStage(d),5);
  });
  test('boost only consumes item if no boost active and grants experience',(){
    final now=DateTime.now();s.inventory['xp2']=2;
    expect(s.useBoost('xp2',now),true);expect(s.useBoost('xp2',now),false);expect(s.inventory['xp2'],1);
    s.recordGame('test',10,0,[],1000);expect(s.playerXp,41);expect(s.petData(s.activePet)['xp'],40);
    expect(s.currentBoost(now.add(const Duration(hours:1))),1);
  });
  test('chest gives the egg plus item once; route continues using real games',(){
    for(var i=0;i<8;i++) s.recordGame('test',1,0,[],1,journeyIndex:i,gameId:journeyGames[i]);
    expect(s.claimJourneyChest(random:ZeroRandom()),true);expect(s.eggs,1);expect(s.inventory['streakFreeze'],1);
    expect(s.claimJourneyChest(random:ZeroRandom()),false);
    s.recordGame('test',1,0,[],1,journeyIndex:8,gameId:journeyGames[0]);
    expect(s.journeyCompleted,9);expect(s.gems,69);
  });
  test('multiple decorations are retained separately',(){
    s.inventory['lantern']=3;expect(s.placeDecoration('lantern'),true);expect(s.placeDecoration('lantern'),true);
    expect(s.inventory['lantern'],1);expect(s.inventory['placed_lantern'],2);
  });
}
