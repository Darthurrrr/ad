import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SelectIndex implements Random {
  SelectIndex(this.index);final int index;int calls=0;
  @override int nextInt(int max)=>((calls++==0?99:index)%max);
  @override bool nextBool()=>false;
  @override double nextDouble()=>.99;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('Sol is rare and old forms and progress remain available',() async {
    final prefs=await SharedPreferences.getInstance();
    var s=ValleyState(prefs)..owned.add('sun_lion')..activePet='sun_lion';
    s.progress['sun_lion']={'level':28,'xp':12,'stage':2,'appearance':1};s.update();
    await Future<void>.delayed(Duration.zero);s=ValleyState(prefs)..load();
    expect(s.pet.rarity,'rare');expect(s.petData('sun_lion')['level'],28);
    expect(s.stage,1);expect(s.unlockedStage,2);expect(s.selectAppearance(2),true);
    expect(s.nextEvolutionLevel,isNull);
    final rare=pets.where((p)=>p.rarity=='rare'&&p.summonable&&!p.eventOnly).toList();
    final index=rare.indexWhere((p)=>p.id=='sun_lion');expect(index,greaterThanOrEqualTo(0));
    s.eggs=1;s.tier=1;s.hits=eggActions[1]-1;
    expect(s.hitEgg(SelectIndex(index))!.pet.id,'sun_lion');
  });
  test('Flamme is a summonable legendary underwater spirit',() async {
    final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs);
    final legendary=pets.where((p)=>p.rarity=='legendary'&&p.summonable&&!p.eventOnly).toList();
    final index=legendary.indexWhere((p)=>p.id=='flamme');expect(index,greaterThanOrEqualTo(0));
    s.eggs=1;s.tier=3;s.hits=eggActions[3]-1;
    expect(s.hitEgg(SelectIndex(index))!.pet.id,'flamme');
    s.activePet='flamme';expect(s.pet.world,'underwater');expect(s.pet.formCount,3);
    for(var i=0;i<3;i++) expect(s.pet.image(i),'assets/pets/flamme_form${i+1}.png');
  });
}
