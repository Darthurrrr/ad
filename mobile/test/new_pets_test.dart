import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';
class Pick implements Random { Pick(this.index); final int index; int calls=0; @override int nextInt(int max)=>(calls++==0?99:index)%max; @override bool nextBool()=>false; @override double nextDouble()=>0; }
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('new rare pets can hatch without missing form assets',() async {
  SharedPreferences.setMockInitialValues({});
  for(final entry in [('moon_rabbit',1),('rain_deer',2)]){
    final s=ValleyState(await SharedPreferences.getInstance())..eggs=1..tier=1..hits=8;
    final reward=s.hitEgg(Pick(entry.$2));expect(reward!.pet.id,entry.$1);expect(reward.pet.rarity,'rare');expect(s.owned,contains(entry.$1));
    expect(reward.pet.image(2),reward.pet.image(0));expect(reward.pet.formCount,1);
  }
 });
}
