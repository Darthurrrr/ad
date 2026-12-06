import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('collection promo opens available forms once and preserves progress', () async {
    final prefs = await SharedPreferences.getInstance();
    var state = ValleyState(prefs)..prologueComplete = true;
    state.owned.add('daffnia');
    state.activePet = 'daffnia';
    state.progress['daffnia'] = {'level': 47, 'xp': 23, 'stage': 1, 'appearance': 0, 'extra': 'keep'};
    state.progress['shadow_cat'] = {'level': 15, 'xp': 11, 'stage': 1, 'appearance': 1};
    state.inventory['evolutionStone'] = 4;
    final result = state.redeemPromo(' 1002 ');
    expect(result, contains('99999'));
    expect(state.gems, 100059);
    expect(state.activePet, 'daffnia');
    expect(state.inventory['evolutionStone'], 4);
    expect(state.owned.toSet(), pets.where((p) => p.summonable).map((p) => p.id).toSet());
    expect(state.owned.length, state.owned.toSet().length);
    expect(state.owned, isNot(contains('moon_rabbit')));
    expect(state.owned, isNot(contains('rain_deer')));
    for (final pet in pets.where((p) => p.summonable)) {
      expect(state.petData(pet.id)['stage'], pet.formCount - 1);
    }
    expect(state.petData('daffnia'), {'level': 47, 'xp': 23, 'stage': 2, 'appearance': 0, 'extra': 'keep'});
    expect(state.petData('shadow_cat'), {'level': 15, 'xp': 11, 'stage': 2, 'appearance': 1});
    expect(state.stage, 0);expect(state.unlockedStage, 2);
    expect(state.selectAppearance(2), true);
    await Future<void>.delayed(Duration.zero);
    state = ValleyState(prefs)..load();
    expect(state.gems, 100059);
    expect(state.redeemPromo('1002'), 'Промокод уже использован');
    expect(state.gems, 100059);
    expect(state.petData('daffnia')['level'], 47);
    expect(state.stage, 2);
    for (final pet in pets.where((p) => p.summonable)) {
      expect(state.owned, contains(pet.id));
      expect(state.petData(pet.id)['stage'], pet.formCount - 1);
    }
  });

  test('starter egg must hatch before the collection code is consumed', () async {
    final state = ValleyState(await SharedPreferences.getInstance());
    state.startPrologue();
    expect(state.owned, isNot(contains('shadow_cat')));
    expect(state.redeemPromo('1002'), 'Сначала открой стартовое яйцо');
    expect(state.redeemedPromos, isNot(contains('1002')));
    expect(state.gems, 60);
    expect(state.owned, isNot(contains('shadow_cat')));
    state.prologueStep = 10;state.eggs = 1;
    for (var i = 0; i < eggActions[0]; i++) { state.hitStarterEgg(); }
    expect(state.owned, contains('shadow_cat'));
    expect(state.redeemPromo('1002'), contains('99999'));
  });

  test('legacy pets already owned stay unchanged but are not added by the promo', () async {
    final state = ValleyState(await SharedPreferences.getInstance())..prologueComplete = true;
    state.owned.add('moon_rabbit');
    state.progress['moon_rabbit'] = {'level': 7, 'xp': 4, 'stage': 0};
    state.redeemPromo('1002');
    expect(state.owned, contains('moon_rabbit'));
    expect(state.owned, isNot(contains('rain_deer')));
    expect(state.petData('moon_rabbit'), {'level': 7, 'xp': 4, 'stage': 0});
  });

}
