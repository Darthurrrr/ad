import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lunar_valley/model.dart';

class Pick implements Random {
  Pick(this.index);final int index;int calls=0;
  @override int nextInt(int max)=>(calls++==0?99:index)%max;
  @override bool nextBool()=>false;@override double nextDouble()=>0;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('retired spirits remain in old saves but are not in egg pool',() async {
    final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs);
    s.owned.addAll(['moon_rabbit','rain_deer']);s.activePet='moon_rabbit';s.update();
    await Future<void>.delayed(Duration.zero);final loaded=ValleyState(prefs)..load();
    expect(loaded.activePet,'moon_rabbit');expect(loaded.owned,containsAll(['moon_rabbit','rain_deer']));
    expect(pets.where((p)=>['moon_rabbit','rain_deer'].contains(p.id)).every((p)=>!p.summonable),true);
    final rare=pets.where((p)=>p.rarity=='rare'&&p.summonable).toList();
    for(var i=0;i<rare.length;i++){
      final state=ValleyState(prefs)..eggs=1..tier=1..hits=8;
      final reward=state.hitEgg(Pick(i));expect(reward!.pet.summonable,true);
      expect(['moon_rabbit','rain_deer'],isNot(contains(reward.pet.id)));
    }
  });
  test('all provided creature families have three forms and an egg pool',(){
    for(final id in ['velvet_cat','wood_mouse','forest_raccoon','river_otter','water_drop','tide_wisp','moss_wisp','ember_wisp','star_wisp','crystal_golem','leaf_spirit','shadow_bat','moon_jelly','phoenix']){
      final pet=pets.firstWhere((p)=>p.id==id);expect(pet.formCount,3);expect(pet.summonable,true);
      for(var i=0;i<3;i++) expect(pet.image(i),'assets/pets/${id}_form${i+1}.png');
    }
  });
}
