import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/journey_screen.dart';
import 'package:lunar_valley/journey_sky.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));

  test('shooting stars travel across the sky with pauses between them', () {
    expect(journeyStarTrails(0),isEmpty);
    final early=journeyStarTrails(.08).single;
    final later=journeyStarTrails(.12).single;
    expect(later.position.dx,lessThan(early.position.dx));
    expect(later.position.dy,greaterThan(early.position.dy));
    expect(early.opacity,greaterThan(0));
    expect(journeyStarTrails(.22),isEmpty);
    expect(journeyStarTrails(.40),hasLength(1));
    expect(journeyStarTrails(.75),hasLength(1));
    expect(journeyStarTrails(double.nan),isEmpty);
  });

  testWidgets('stars respect particles and reduced motion without blocking journey nodes', (tester) async {
    final state=ValleyState(await SharedPreferences.getInstance())..backgroundMotion=false;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> show({bool reduced=false}) => tester.pumpWidget(MaterialApp(
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:reduced),child:child!),
      home:JourneyScreen(state:state,play:(_){})));
    await show();await tester.pump(const Duration(seconds:2));
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsOneWidget);
    expect(find.ancestor(of:find.byKey(const ValueKey('journey-shooting-stars')),matching:find.byType(IgnorePointer)),findsWidgets);
    expect(tester.widget<InkWell>(find.byKey(const ValueKey('journey-node-0'))).onTap,isNotNull);
    expect(tester.widget<InkWell>(find.byKey(const ValueKey('journey-node-1'))).onTap,isNull);
    state.particles=false;state.update();await tester.pump();
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsNothing);
    state.particles=true;state.update();await tester.pump();
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsOneWidget);
    await show(reduced:true);await tester.pump();
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('stars pause when app or route is not visible', (tester) async {
    final navigator=GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey:navigator,
      home:const Scaffold(body:JourneyShootingStars(enabled:true))));
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await tester.pump();
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pump();
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsOneWidget);
    navigator.currentState!.push(MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:Text('covered'))));
    await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byKey(const ValueKey('journey-shooting-stars'),skipOffstage:false),findsNothing);
    navigator.currentState!.pop();await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byKey(const ValueKey('journey-shooting-stars')),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
