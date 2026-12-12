import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('store promo and exchange retain progress', (tester) async {
    SharedPreferences.setMockInitialValues({});final s=ValleyState(await SharedPreferences.getInstance())..particles=false;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),navigatorObservers:[homeRouteObserver],home:Home(s:s,play:(_){})));await tester.pump();
    await tester.tap(find.byWidgetPredicate((w)=>w is IconAsset && w.asset=='20_shop.png'));
    await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.text('Обмен и промокоды'));await tester.pump();
    expect(find.text('Тестовые алмазы'),findsNothing);
    await tester.enterText(find.byKey(const ValueKey('promo-input')),'1000');await tester.tap(find.byKey(const ValueKey('promo-submit')));await tester.pump();expect(s.gems,1060);
    await tester.ensureVisible(find.text('Обменять'));await tester.pump();
    await tester.tap(find.text('Обменять'));await tester.pump();expect(s.gems,1059);expect(s.coins,220);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('collection promo can be entered in the shop', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s=ValleyState(await SharedPreferences.getInstance())..particles=false..prologueComplete=true;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),navigatorObservers:[homeRouteObserver],home:Home(s:s,play:(_){})));
    await tester.pump();
    await tester.tap(find.byWidgetPredicate((w)=>w is IconAsset && w.asset=='20_shop.png'));
    await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.text('Обмен и промокоды'));await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('promo-input')),'1002');
    await tester.tap(find.byKey(const ValueKey('promo-submit')));await tester.pump();
    expect(s.gems,100059);
    expect(s.owned.toSet(),pets.where((p)=>p.summonable).map((p)=>p.id).toSet());
    expect(find.textContaining('получено 99999 алмазов'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
