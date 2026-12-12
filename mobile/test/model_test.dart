import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lunar_valley/model.dart';

class FixedRandom implements Random {
  FixedRandom(this.value);
  final int value;
  @override int nextInt(int max) => value % max;
  @override bool nextBool() => value.isOdd;
  @override double nextDouble() => value / 100;
}
class DuplicateShadowRandom implements Random {
  int calls=0;
  @override int nextInt(int max) {
    if (calls++==0) return 99; // Do not upgrade the egg.
    final pool=pets.where((p)=>p.rarity=='common' && p.summonable && !p.eventOnly).toList();
    final index=pool.indexWhere((p)=>p.id=='shadow_cat');
    if (index<0 || index>=max) throw StateError('Сумрак is absent from the common pool');
    return index;
  }
  @override bool nextBool()=>false;
  @override double nextDouble()=>0;
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState state;
  setUp(() async { SharedPreferences.setMockInitialValues({}); state=ValleyState(await SharedPreferences.getInstance()); });
  test('egg costs gems and one gesture gives one hit', () {
    expect(state.buyEgg(), isTrue); expect(state.gems, 0);
    state.hitEgg(FixedRandom(99)); expect(state.hits, 1); expect(state.eggs, 1);
    expect(state.buyEgg(), isFalse);
  });
  test('egg upgrades at threshold and duplicate gives rarity gems', () {
    state.buyEgg();
    for(var i=0;i<eggActions[0];i++) { state.hitEgg(FixedRandom(0)); }
    expect(state.tier,1); expect(state.hits,0);
    HatchResult? result;
    for(var i=0;i<eggActions[1];i++) { result=state.hitEgg(FixedRandom(99)); }
    expect(result!.pet.rarity,'rare'); expect(state.eggs,0); expect(state.tier,0);
  });
  test('duplicates are converted once', () {
    state.buyEgg(); HatchResult? result;
    final random=DuplicateShadowRandom();
    for(var i=0;i<eggActions[0];i++) { result=state.hitEgg(random); }
    expect(result!.pet.id,'shadow_cat'); expect(result.isNew,isFalse); expect(state.gems,2);
  });
  test('cracks progress monotonically for every rarity and reset only on upgrade', () async {
    state.eggs=1;
    for (var tier=0; tier<eggActions.length; tier++) {
      state.tier=tier;
      var previous=1;
      final seen=<int>{};
      for (var hits=0; hits<eggActions[tier]; hits++) {
        state.hits=hits;
        expect(state.eggStage, greaterThanOrEqualTo(previous));
        previous=state.eggStage;
        seen.add(previous);
      }
      expect(seen,{1,2,3});
    }
    state.tier=0; state.hits=eggActions[0]-1;
    expect(state.eggImage, contains('silver_stage3'));
    state.hitEgg(FixedRandom(0));
    expect(state.eggImage, contains('blue_stage1'));
    state.hits=4; state.update();
    await Future<void>.delayed(Duration.zero);
    final restored=ValleyState(await SharedPreferences.getInstance())..load();
    expect(restored.eggImage, contains('blue_stage2'));
  });
  test('records games and preserves state', () async {
    state.recordGame('Тест', 8, 2, [100,200], 1000);
    expect(state.lastAccuracy,80); expect(state.bestReaction,150); expect(state.history.length,1);
    await Future<void>.delayed(Duration.zero);
    final loaded=ValleyState(await SharedPreferences.getInstance())..load();
    expect(loaded.gamesPlayed,1); expect(loaded.lastAccuracy,80);
  });
}
