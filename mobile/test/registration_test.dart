import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/registration_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('local registration validates and stores player name', (tester) async {
    SharedPreferences.setMockInitialValues({});final prefs=await SharedPreferences.getInstance();final s=ValleyState(prefs)..particles=false;
    tester.view.physicalSize=const Size(720,360);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:RegistrationScreen(state:s)));await tester.pump();
    await tester.ensureVisible(find.text('Начать путешествие'));await tester.tap(find.text('Начать путешествие'));await tester.pump();
    expect(s.profileRegistered,false);expect(find.text('Введи имя, чтобы начать'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'Луна');await tester.ensureVisible(find.text('Начать путешествие'));await tester.tap(find.text('Начать путешествие'));await tester.pump();
    expect(s.profileRegistered,true);expect(s.name,'Луна');await Future<void>.delayed(Duration.zero);
    final restored=ValleyState(prefs)..load();expect(restored.profileRegistered,true);expect(restored.name,'Луна');expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
