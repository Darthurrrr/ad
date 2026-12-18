import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/mail_screen.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Pick implements Random {
  Pick(this.value);final int value;int calls=0;
  @override int nextInt(int max)=>(calls++==0?99:value)%max;
  @override bool nextBool()=>false;
  @override double nextDouble()=>.99;
}
final activeTestMail = systemMail.map((m) => m.isUpdate
    ? SystemMail.update(m.id,m.title,m.body,m.gems,releaseDate:(2027,11,29)) : m).toList();
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('update compensation is once per save, old welcome flag is respected',() async {
    final prefs=await SharedPreferences.getInstance();var s=ValleyState(prefs,clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail)..mailClaimed=true;
    s.update();expect(s.hasMailReward,true);expect(s.claimMail('marine_update'),true);
    expect(s.gems,120);expect(s.claimMail('marine_update'),false);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs,clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail)..load();
    expect(s.gems,120);expect(s.updateMailClaimed,true);expect(s.mailClaimed,true);
    expect(s.hasMailReward,true);expect(s.claimMail('pet_reactions_update'),true);
    expect(s.gems,220);expect(s.claimMail('pet_reactions_update'),false);
    expect(s.hasMailReward,true);expect(s.claimMail('layered_valley_update'),true);expect(s.gems,280);expect(s.claimMail('layered_valley_update'),false);
    expect(s.hasMailReward,true);expect(s.claimMail('underwater_depth_update'),true);expect(s.gems,340);expect(s.claimMail('underwater_depth_update'),false);
    expect(s.hasMailReward,true);expect(s.claimMail('sunlit_refinement_update'),true);expect(s.gems,400);expect(s.claimMail('sunlit_refinement_update'),false);
    expect(s.hasMailReward,true);expect(s.claimMail('journey_depth_update'),true);expect(s.gems,460);expect(s.claimMail('journey_depth_update'),false);
    expect(s.hasMailReward,false);s.deleteReadMail();
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs,clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail)..load();
    expect(s.reactionsUpdateMailClaimed,true);expect(s.layeredValleyMailClaimed,true);expect(s.underwaterDepthMailClaimed,true);expect(s.sunlitRefinementMailClaimed,true);expect(s.journeyDepthMailClaimed,true);
    expect(s.deletedMail,containsAll(['marine_update','pet_reactions_update']));
    expect(s.claimMail('marine_update'),false);expect(s.claimMail('pet_reactions_update'),false);expect(s.claimMail('sunlit_refinement_update'),false);
  });
  test('unclaimed read mail is not deleted; claim all is idempotent',() async {
    final s=ValleyState(await SharedPreferences.getInstance(),clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail);
    s.markMailRead('marine_update');s.deleteReadMail();
    expect(s.deletedMail,isNot(contains('marine_update')));
    s.claimAllMail();expect(s.gems,470);s.claimAllMail();expect(s.gems,470);
    expect(s.hasMailReward,false);s.deleteReadMail();expect(s.deletedMail,containsAll(['welcome','marine_update','pet_reactions_update']));
  });
  test('old saves receive the new update once without reviving old rewards',() async {
    final prefs=await SharedPreferences.getInstance();
    var s=ValleyState(prefs,clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail)..mailClaimed=true..updateMailClaimed=true;
    s.deletedMail=['welcome','marine_update'];s.update();
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs,clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail)..load();
    expect(s.hasMailReward,true);
    s.markMailRead('pet_reactions_update');s.deleteReadMail();
    expect(s.deletedMail,isNot(contains('pet_reactions_update')));
    expect(s.claimMail('pet_reactions_update'),true);expect(s.gems,160);
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs,clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail)..load();
    expect(s.claimMail('pet_reactions_update'),false);expect(s.hasMailReward,true);
    expect(s.claimMail('layered_valley_update'),true);expect(s.claimMail('layered_valley_update'),false);expect(s.hasMailReward,true);
    expect(s.claimMail('underwater_depth_update'),true);expect(s.claimMail('underwater_depth_update'),false);expect(s.hasMailReward,true);
    expect(s.claimMail('sunlit_refinement_update'),true);expect(s.claimMail('sunlit_refinement_update'),false);expect(s.hasMailReward,true);
    expect(s.claimMail('journey_depth_update'),true);expect(s.claimMail('journey_depth_update'),false);expect(s.hasMailReward,false);
  });
  test('all new sea pets belong to the right summon pool',() async {
    final s=ValleyState(await SharedPreferences.getInstance(),clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail);
    for(final e in {'fosmerin':'epic','neri':'epic','paf':'rare','marta':'common','noctarrius':'legendary'}.entries){
      final pool=pets.where((p)=>p.rarity==e.value&&p.summonable&&!p.eventOnly).toList();
      final i=pool.indexWhere((p)=>p.id==e.key);expect(i,greaterThanOrEqualTo(0));
      final tier=eggRarities.indexOf(e.value);s.eggs=1;s.tier=tier;s.hits=eggActions[tier]-1;
      expect(s.hitEgg(Pick(i))!.pet.id,e.key);expect(pets.firstWhere((p)=>p.id==e.key).world,'underwater');
    }
    final leviathan=pets.firstWhere((p)=>p.id=='leviathan');expect(leviathan.eventOnly,true);expect(leviathan.rarity,'mythic');
    s.eggs=1;expect(s.startSummonBatch(1,featured:'leviathan'),true);s.tier=4;s.hits=eggActions[4]-1;
    final result=s.hitEgg(Pick(0)..calls=1)!;expect(result.pet.id,'leviathan');
  });
  testWidgets('mail shows detail and claims one or all without losing rewards', (tester) async {
    final s=ValleyState(await SharedPreferences.getInstance(),clock:()=>DateTime(2027,11,29,12),systemMessages:activeTestMail);
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:MailScreen(state:s)));await tester.pump();
    expect(find.text('Обновление: Путь'),findsWidgets);expect(find.textContaining('60 алмазов'),findsWidgets);
    await tester.tap(find.byKey(const ValueKey('mail-claim')));await tester.pump();expect(s.gems,120);
    await tester.tap(find.byKey(const ValueKey('mail-claim-all')));await tester.pump();expect(s.gems,470);
    await tester.tap(find.byKey(const ValueKey('mail-delete-read')));await tester.pump();
    expect(s.deletedMail,containsAll(['welcome','marine_update','pet_reactions_update']));expect(find.text('Писем нет'),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
}
