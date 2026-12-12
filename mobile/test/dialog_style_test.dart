import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('reset confirmation uses the valley dialog and cancellation keeps progress', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state=ValleyState(await SharedPreferences.getInstance())..coins=321..particles=false;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),navigatorObservers:[homeRouteObserver],home:Home(s:state,play:(_){})));
    await tester.tap(find.byTooltip('Настройки'));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await tester.ensureVisible(find.text('Сбросить локальный прогресс'));await tester.pump();
    await tester.tap(find.text('Сбросить локальный прогресс'));await tester.pump(const Duration(milliseconds:400));
    expect(find.text('Удалить прогресс?'),findsOneWidget);
    expect(find.byType(AlertDialog),findsNothing);
    expect(find.byType(ValleyDialog),findsWidgets);
    await tester.tap(find.text('Отмена'));await tester.pump(const Duration(milliseconds:400));
    expect(state.coins,321);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
