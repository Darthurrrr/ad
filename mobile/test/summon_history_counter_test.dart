import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/feature_scenes.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  testWidgets('history shows both guarantees even with no retained results', (tester) async {
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final s=ValleyState(await SharedPreferences.getInstance())..particles=false..classicHatches=49..eventHatches=17;
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:SummonScreen(state:s,play:(_){})));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('summon-history')));await tester.pump();await tester.pump(const Duration(milliseconds:250));
    final classic=find.byKey(const ValueKey('history-classic-counter'));
    final event=find.byKey(const ValueKey('history-event-counter'));
    expect(find.descendant(of:classic,matching:find.text('Открыто яиц: 49')),findsOneWidget);
    expect(find.descendant(of:classic,matching:find.text('До эпического или выше: 1')),findsOneWidget);
    expect(find.descendant(of:classic,matching:find.text('До легендарного или выше: 1')),findsOneWidget);
    expect(find.descendant(of:event,matching:find.text('Открыто яиц: 17')),findsOneWidget);
    expect(find.descendant(of:event,matching:find.text('До эпического или выше: 3')),findsOneWidget);
    expect(find.descendant(of:event,matching:find.text('До легендарного или выше: 33')),findsOneWidget);
    expect(find.text('Здесь появятся последние призывы.'),findsOneWidget);
    s.classicHatches=50;s.eventHatches=18;s.update();await tester.pump();
    expect(find.descendant(of:classic,matching:find.text('Открыто яиц: 50')),findsOneWidget);
    expect(find.descendant(of:classic,matching:find.text('До эпического или выше: 10')),findsOneWidget);
    expect(find.descendant(of:classic,matching:find.text('До легендарного или выше: 50')),findsOneWidget);
    expect(find.descendant(of:event,matching:find.text('До эпического или выше: 2')),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
}
