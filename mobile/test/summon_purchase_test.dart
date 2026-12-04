import 'package:flutter/material.dart';
import 'package:flutter/painting.dart' show applyBoxFit;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/feature_scenes.dart';
import 'package:lunar_valley/games.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late ValleyState s;
  setUp(() async {SharedPreferences.setMockInitialValues({});s=ValleyState(await SharedPreferences.getInstance())..particles=false;});
  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:SummonScreen(state:s,play:(_){},now:()=>DateTime(2026,1,5))));await tester.pump();
  }
  testWidgets('event first shows Stella, classic tabs remain distinct, without stretching', (tester) async {
    await show(tester);
    expect(find.text('Событие'),findsOneWidget);
    final special=tester.widget<Image>(find.byKey(const ValueKey('summon-banner-art')));
    expect((special.image as AssetImage).assetName,'assets/backgrounds/stella_banner.png');
    expect(special.fit,BoxFit.contain);
    expect(find.byKey(const ValueKey('banner-countdown')),findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const ValueKey('banner-special'))).dy,lessThan(tester.getTopLeft(find.byKey(const ValueKey('banner-classic'))).dy));
    await tester.tap(find.byKey(const ValueKey('banner-fenrir')));await tester.pump();
    final image=tester.widget<Image>(find.byKey(const ValueKey('summon-banner-art')));expect((image.image as AssetImage).assetName,'assets/backgrounds/fenrir_banner.png');
    expect(find.byKey(const ValueKey('banner-countdown')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('banner-classic')));await tester.pump();
    expect((tester.widget<Image>(find.byKey(const ValueKey('summon-banner-art'))).image as AssetImage).assetName,'assets/backgrounds/kitsune_banner.png');
    expect(find.byKey(const ValueKey('summon-buy')),findsNothing);expect(find.byKey(const ValueKey('summon-resources')),findsOneWidget);
    final scroll=tester.state<ScrollableState>(find.descendant(of:find.byType(SummonScreen),matching:find.byType(Scrollable)).first);
    expect(scroll.position.maxScrollExtent,0);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('selector buttons have gradients, four-point stars and blue event', (tester) async {
    await show(tester);
    final eventBox=tester.widget<Container>(find.byKey(const ValueKey('banner-selector-style-2')));
    final gradient=(eventBox.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors.length,3);expect(gradient.colors.first,const Color(0xff347ac4));
    expect(find.text('Событие · Стелла'),findsNothing);expect(find.text('Стелла'),findsOneWidget);
    for(var i=0;i<3;i++) expect(find.byKey(ValueKey('selector-star-$i-1')),findsOneWidget);
    final art=tester.getSize(find.byKey(const ValueKey('summon-banner-art')));
    expect(art.width/art.height,closeTo(2,.01));
    await tester.tap(find.byKey(const ValueKey('banner-fenrir')));await tester.pump();
    final classic=tester.widget<Container>(find.byKey(const ValueKey('banner-selector-style-1')));
    expect(((classic.decoration! as BoxDecoration).gradient! as LinearGradient).colors.toSet().length,greaterThan(1));
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('2:1 banner stays proportional at different landscape sizes', (tester) async {
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    for(final viewport in [const Size(720,360),const Size(900,420),const Size(1200,400)]) {
      tester.view.physicalSize=viewport;
      await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:SummonScreen(state:s,play:(_){},now:()=>DateTime(2026,1,5))));await tester.pump();
      for(final selector in ['banner-special','banner-classic','banner-fenrir']) {
        await tester.tap(find.byKey(ValueKey(selector)));await tester.pump();
        final finder=find.byKey(const ValueKey('summon-banner-art'));
        final bounds=tester.getSize(finder);
        final image=tester.widget<Image>(finder);
        expect(bounds.width/bounds.height,closeTo(2,.001));
        expect(image.fit,BoxFit.contain);
        expect(tester.takeException(),isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
    // All three supplied images match the box and need neither cropping nor padding.
    for(final name in ['stella','kitsune','fenrir']) {
      final png=await rootBundle.load('assets/backgrounds/${name}_banner.png');
      final width=png.getUint32(16),height=png.getUint32(20);
      expect(width,1774);expect(height,887);
      final fitted=applyBoxFit(BoxFit.contain,Size(width.toDouble(),height.toDouble()),const Size(800,400));
      expect(fitted.source,Size(width.toDouble(),height.toDouble()));
      expect(fitted.destination,const Size(800,400));
    }
  });
  testWidgets('event expiry leaves an empty slot and does not charge', (tester) async {
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    var time=DateTime.utc(2026,12,3,12);s.gems=300;
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:SummonScreen(state:s,play:(_){},now:()=>time)));await tester.pump();
    expect(find.byKey(const ValueKey('summon-banner-art')),findsOneWidget);
    time=DateTime.utc(2026,12,6,3);await tester.pump(const Duration(seconds:15));
    expect((tester.widget<Image>(find.byKey(const ValueKey('summon-banner-art'))).image as AssetImage).assetName,'assets/backgrounds/daffnia_banner.png');
    expect(find.text('Даффния'),findsOneWidget);
    time=DateTime.utc(2026,12,13,3);await tester.pump(const Duration(seconds:15));
    expect(find.byKey(const ValueKey('event-empty')),findsOneWidget);expect(find.byKey(const ValueKey('summon-banner-art')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('summon-open')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(s.gems,300);expect(s.eggs,0);expect(s.summonRemaining,0);
    expect(find.textContaining('Событие завершилось'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('cancel and insufficient balance do not charge', (tester) async {
    s.eggs=2;s.gems=179;await show(tester);
    await tester.tap(find.byKey(const ValueKey('summon-five')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.text('Недостаточно алмазов'),findsOneWidget);expect(s.eggs,2);expect(s.gems,179);
    await tester.tap(find.byKey(const ValueKey('summon-confirm-purchase')));await tester.pump();expect(s.eggs,2);expect(s.gems,179);
    await tester.tap(find.byKey(const ValueKey('summon-cancel-purchase')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(s.summonRemaining,0);expect(find.byType(EggScreen),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('cancelling affordable purchase leaves resources unchanged', (tester) async {
    s.eggs=0;s.gems=60;await show(tester);
    await tester.tap(find.byKey(const ValueKey('summon-open')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.byKey(const ValueKey('summon-cancel-purchase')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(s.eggs,0);expect(s.gems,60);expect(s.summonRemaining,0);expect(find.byType(EggScreen),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('confirmed five purchases only three missing eggs', (tester) async {
    s.eggs=2;s.gems=200;await show(tester);
    await tester.tap(find.byKey(const ValueKey('banner-special')));await tester.pump();
    await tester.tap(find.byKey(const ValueKey('summon-five')));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(s.gems,200);expect(s.eggs,2);
    await tester.tap(find.byKey(const ValueKey('summon-confirm-purchase')));await tester.pump();await tester.pump(const Duration(milliseconds:400));await tester.pump(const Duration(milliseconds:400));
    expect(s.gems,20);expect(s.eggs,5);expect(s.summonRemaining,5);expect(s.summonFeatured,'stella');expect(find.byType(EggScreen),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('purchase is atomic and refuses active batches and changed balance',(){
    s.eggs=2;s.gems=179;expect(s.purchaseMissingAndStartSummon(5,featured:'stella'),false);expect(s.gems,179);expect(s.eggs,2);
    s.gems=180;expect(s.purchaseMissingAndStartSummon(5,featured:'stella',expectedMissing:2),false);expect(s.eggs,2);expect(s.gems,180);
    expect(s.purchaseMissingAndStartSummon(5,featured:'stella',expectedMissing:3),true);expect(s.gems,0);expect(s.eggs,5);
    s.gems=300;expect(s.purchaseMissingAndStartSummon(5),false);expect(s.gems,300);
  });
  test('partially opened legacy egg cannot be switched or charged',(){
    s.eggs=1;s.hits=2;s.gems=300;
    expect(s.purchaseMissingAndStartSummon(5,featured:'stella',expectedMissing:4),false);
    expect(s.gems,300);expect(s.eggs,1);expect(s.hits,2);
  });

}
