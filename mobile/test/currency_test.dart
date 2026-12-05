import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lunar_valley/model.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('test grants and conversion persist, reject invalid or unaffordable exchanges',() async {
    final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs);
    s.grantTestCurrency(gemsAmount:100,coinsAmount:1000);expect(s.gems,160);expect(s.coins,1120);
    expect(s.exchangeGemsForCoins(),true);expect(s.gems,159);expect(s.coins,1220);
    expect(s.exchangeGemsForCoins(gemsCost:0),false);
    expect(s.exchangeGemsForCoins(gemsCost:1000),false);expect(s.gems,159);expect(s.coins,1220);
    await Future<void>.delayed(Duration.zero);final restored=ValleyState(prefs)..load();
    expect(restored.gems,159);expect(restored.coins,1220);
  });
  test('developer evolution affects only owned selected spirit and preserves level',() async {
    final s=ValleyState(await SharedPreferences.getInstance());
    final level=s.petData(s.activePet)['level'];
    expect(s.unlockNextEvolutionForTesting(),true);expect(s.stage,1);
    expect(s.unlockNextEvolutionForTesting(),true);expect(s.stage,2);
    expect(s.unlockNextEvolutionForTesting(),false);expect(s.petData(s.activePet)['level'],level);
  });
}
