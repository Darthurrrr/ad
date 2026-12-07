import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/collection_view.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/pet_rarity.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('evolution dates survive save/load and old saves are not fabricated',() async {
    final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs);
    s.progress['shadow_cat']={'level':10,'xp':0,'stage':0};s.inventory['evolutionStone']=2;
    expect(s.evolveActivePet(now:DateTime(2026,1,2)),isTrue);
    expect(s.evolveActivePet(now:DateTime(2026,2,3)),isTrue);
    final restored=ValleyState(prefs)..load();
    expect(restored.petData('shadow_cat')['evolutionDates'],{'1':DateTime(2026,1,2).toIso8601String(),'2':DateTime(2026,2,3).toIso8601String()});
    restored.progress['shadow_cat']={'level':10,'xp':0,'stage':1};
    expect(restored.petData('shadow_cat')['evolutionDates'],isNull);
  });
  testWidgets('collection shows rarity colours and optional old-form history without choosing pet',(tester) async {
    final s=ValleyState(await SharedPreferences.getInstance());
    s.progress['shadow_cat']={'level':10,'xp':0,'stage':2,'evolutionDates':{'2':DateTime(2026,2,3).toIso8601String()}};
    var chosen=false;
    tester.view.physicalSize=const Size(1000,600);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:CollectionView(state:s,onChoose:(_)=>chosen=true)))));
    await tester.tap(find.text('Получены'));await tester.pump();
    final rarity=tester.widget<Text>(find.text('Обычный').last);
    expect(rarity.style?.color,petRarityColor('common'));
    await tester.tap(find.byKey(const ValueKey('collection-history-shadow_cat')));await tester.pump();
    expect(find.textContaining('Форма 2: дата не сохранена'),findsOneWidget);
    expect(find.textContaining('Форма 3: 03.02.2026'),findsOneWidget);
    expect(chosen,isFalse);await tester.pumpWidget(const SizedBox.shrink());
  });
}
