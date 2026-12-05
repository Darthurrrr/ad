import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/shop_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));

  testWidgets('items cost coins, eggs cost diamonds, and insufficient coins do not spend diamonds', (tester) async {
    final prefs=await SharedPreferences.getInstance();
    final state=ValleyState(prefs)..coins=20000..gems=120;
    tester.view.physicalSize=const Size(1000,500);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:ShopScreen(state:state)));
    await tester.pump();
    await tester.tap(find.text('60 ♦'));await tester.pump();
    expect(state.eggs,1);expect(state.gems,60);expect(state.coins,20000);
    await tester.tap(find.text('4000 монет').first);await tester.pump();
    expect(state.inventory['streakFreeze'],1);expect(state.coins,16000);expect(state.gems,60);
    await tester.tap(find.text('4000 монет').last);await tester.pump();
    expect(state.inventory['xp15'],1);expect(state.coins,12000);expect(state.gems,60);
    await tester.ensureVisible(find.text('7000 монет'));await tester.pump();
    await tester.tap(find.text('7000 монет'));await tester.pump();
    expect(state.inventory['xp2'],1);expect(state.coins,5000);expect(state.gems,60);
    await tester.ensureVisible(find.text('12000 монет'));await tester.pump();
    await tester.tap(find.text('12000 монет'));await tester.pump();
    expect(find.text('Недостаточно монет.'),findsOneWidget);
    expect(state.inventory['xp3'],isNull);expect(state.coins,5000);expect(state.gems,60);
    state.coins=12000;state.update();await tester.pump();
    await tester.ensureVisible(find.text('12000 монет'));await tester.pump();
    await tester.tap(find.text('12000 монет'));await tester.pump();
    expect(state.inventory['xp3'],1);expect(state.coins,0);expect(state.gems,60);
    await Future<void>.delayed(Duration.zero);
    final restored=ValleyState(prefs)..load();
    expect(restored.inventory['streakFreeze'],1);expect(restored.inventory['xp15'],1);
    expect(restored.inventory['xp2'],1);expect(restored.inventory['xp3'],1);
    expect(restored.coins,0);expect(restored.gems,60);expect(restored.eggs,1);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  test('the exchange requires one diamond for 100 coins', () async {
    final s=ValleyState(await SharedPreferences.getInstance())..gems=1..coins=0;
    expect(s.exchangeGemsForCoins(),isTrue);expect(s.gems,0);expect(s.coins,100);
    expect(s.exchangeGemsForCoins(),isFalse);expect(s.gems,0);expect(s.coins,100);
    expect(s.buyItem('xp15',0,coinsCurrency:true),isFalse);
    expect(s.buyItem('xp15',-1,coinsCurrency:true),isFalse);
  });
}
