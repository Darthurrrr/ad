import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/feature_scenes.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('five starts a resumable sequential batch', (tester) async {
    SharedPreferences.setMockInitialValues({});final s=ValleyState(await SharedPreferences.getInstance())..eggs=5..particles=false;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:SummonScreen(state:s,play:(_){},now:()=>DateTime.utc(2026,12,3,12))));
    await tester.tap(find.byKey(const ValueKey('banner-special')));await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('summon-five')));await tester.pump();await tester.tap(find.byKey(const ValueKey('summon-five')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(EggScreen),findsOneWidget);expect(s.summonRemaining,5);expect(s.summonFeatured,'stella');expect(s.eggs,5);
    await tester.tap(find.byKey(const ValueKey('ritual-back')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.text('Продолжить'),findsOneWidget);expect(s.summonRemaining,5);
    await tester.tap(find.byKey(const ValueKey('summon-open')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(EggScreen),findsOneWidget);expect(s.summonFeatured,'stella');expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
}
