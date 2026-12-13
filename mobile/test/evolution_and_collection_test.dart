import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/collection_view.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('evolution levels increase by rarity and require a stone',() async {
    final s=ValleyState(await SharedPreferences.getInstance());
    for(final p in pets.where((p)=>p.formCount==3)){
      s.activePet=p.id;final thresholds=evolutionLevels[p.rarity]!;
      s.progress[p.id]={'level':thresholds[0]-1,'xp':0,'stage':0};s.inventory['evolutionStone']=2;
      expect(s.evolveActivePet(),false);expect(s.inventory['evolutionStone'],2);
      s.progress[p.id]={'level':thresholds[0],'xp':0,'stage':0};
      expect(s.evolveActivePet(),true);expect(s.stage,1);expect(s.nextEvolutionLevel,thresholds[1]);
      s.progress[p.id]={'level':thresholds[1],'xp':0,'stage':1};
      expect(s.evolveActivePet(),true);expect(s.stage,2);expect(s.nextEvolutionLevel,isNull);
      expect(s.evolveActivePet(),false);
    }
    expect(evolutionLevels['mythic'],[25,50]);
  });
  testWidgets('collection filters and grays missing pets', (tester) async {
    final s=ValleyState(await SharedPreferences.getInstance());
    tester.view.physicalSize=const Size(1000,600);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:CollectionView(state:s,onChoose:(_){})))));
    expect(find.byType(ColorFiltered),findsWidgets);
    expect(find.textContaining('День рождения'),findsNothing);
    expect(find.textContaining('17.01'),findsNothing);
    await tester.tap(find.text('Получены'));await tester.pump();
    expect(find.text('Сумрак'),findsOneWidget);expect(find.text('Кицунэ'),findsNothing);
    await tester.tap(find.text('Не получены'));await tester.pump();
    expect(find.text('Сумрак'),findsNothing);expect(find.text('Кицунэ'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
