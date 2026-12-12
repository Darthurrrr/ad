import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/effects.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/motion_sensor.dart';
import 'package:lunar_valley/pet_device_tilt.dart';
import 'package:shared_preferences/shared_preferences.dart';

Matrix4 _matrix(WidgetTester tester) => tester.widget<Transform>(
  find.byKey(const ValueKey('pet-device-tilt'))).transform;
double _perspectiveX(WidgetTester tester)=>_matrix(tester).entry(3,0).abs();
double _perspectiveY(WidgetTester tester)=>_matrix(tester).entry(3,1).abs();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));

  test('gravity samples reject invalid and non-finite events', () {
    expect(MotionSensor.parse([2, -3]),const Offset(2,-3));
    expect(MotionSensor.parse(const Offset(1,2)),const Offset(1,2));
    expect(MotionSensor.parse([double.nan,2]),isNull);
    expect(MotionSensor.parse([double.infinity,2]),isNull);
    expect(MotionSensor.parse(['bad',2]),isNull);
    expect(MotionSensor.parse([1]),isNull);
  });

  testWidgets('calibrated perspective preserves tap and stroke hit areas', (tester) async {
    final samples=StreamController<Offset>.broadcast(sync:true);
    addTearDown(samples.close);
    var strokes=0,taps=0;
    Future<void> show(bool enabled,{bool reduced=false}) => tester.pumpWidget(MaterialApp(
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:reduced),child:child!),
      home:Center(child:StrokeInteraction(onStroke:()=>strokes++,onTap:()=>taps++,child:
        PetDeviceTilt(enabled:enabled,samples:samples.stream,child:const SizedBox(width:200,height:200))))));
    await show(true);expect(samples.hasListener,true);
    samples.add(const Offset(1,2));await tester.pump();expect(_perspectiveX(tester),0);
    samples.add(const Offset(5,2));await tester.pump();
    final first=_perspectiveX(tester);expect(first,greaterThan(0));expect(first,lessThan(.0003));
    for(var i=0;i<20;i++){samples.add(const Offset(9,2));await tester.pump();}
    expect(_perspectiveX(tester),greaterThan(first));expect(_perspectiveX(tester).abs(),lessThanOrEqualTo(.0003));
    expect(_perspectiveY(tester),0);
    for(var i=0;i<20;i++){samples.add(const Offset(9,6));await tester.pump();}
    expect(_perspectiveY(tester),greaterThan(0));expect(_perspectiveY(tester),lessThan(.0003));
    expect(_matrix(tester).entry(1,0).abs(),lessThan(.05));
    final rotate=tester.widget<Transform>(find.byKey(const ValueKey('pet-device-tilt')));
    expect(rotate.alignment,Alignment.bottomCenter);expect(rotate.transformHitTests,false);
    await tester.tap(find.byType(StrokeInteraction));await tester.drag(find.byType(StrokeInteraction),const Offset(45,0));
    expect(taps,1);expect(strokes,1);
    await show(false);await tester.pump();
    expect(_perspectiveX(tester),0);expect(_perspectiveY(tester),0);expect(samples.hasListener,false);
    await show(true,reduced:true);await tester.pump();
    expect(_perspectiveX(tester),0);expect(samples.hasListener,false);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('both tilt axes reverse their perspective direction and stay finite', (tester) async {
    final samples=StreamController<Offset>.broadcast(sync:true);addTearDown(samples.close);
    await tester.pumpWidget(MaterialApp(home:Center(child:PetDeviceTilt(
      enabled:true,samples:samples.stream,child:const SizedBox(width:200,height:200)))));
    samples.add(Offset.zero);await tester.pump();
    for(var i=0;i<50;i++){samples.add(const Offset(5,5));await tester.pump();}
    final firstX=_matrix(tester).entry(3,0),firstY=_matrix(tester).entry(3,1);
    expect(firstX.abs(),greaterThan(.0001));expect(firstY.abs(),greaterThan(.0001));
    for(var i=0;i<70;i++){samples.add(const Offset(-5,-5));await tester.pump();}
    expect(_matrix(tester).entry(3,0)*firstX,lessThan(0));
    expect(_matrix(tester).entry(3,1)*firstY,lessThan(0));
    expect(_matrix(tester).storage.every((value)=>value.isFinite),isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('perspective stops for paused app and covered route, and recalibrates on return', (tester) async {
    final samples=StreamController<Offset>.broadcast(sync:true);
    addTearDown(samples.close);
    final nav=GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey:nav,home:Scaffold(body:PetDeviceTilt(
      enabled:true,samples:samples.stream,child:const SizedBox.expand()))));
    samples.add(Offset.zero);await tester.pump();samples.add(const Offset(4,0));await tester.pump();
    expect(_perspectiveX(tester),greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await tester.pump();
    // Paused bindings do not produce frames, but must unsubscribe immediately.
    expect(samples.hasListener,false);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pump();
    expect(_perspectiveX(tester),0);expect(samples.hasListener,true);samples.add(const Offset(4,0));await tester.pump();expect(_perspectiveX(tester),0);
    nav.currentState!.push(MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:Text('covered'))));
    await tester.pump();await tester.pump(const Duration(milliseconds:400));expect(samples.hasListener,false);
    nav.currentState!.pop();await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(samples.hasListener,true);
    await tester.pumpWidget(const SizedBox.shrink());expect(samples.hasListener,false);
  });

  testWidgets('sensor errors restore a still pet and release the listener', (tester) async {
    final samples=StreamController<Offset>.broadcast(sync:true);
    addTearDown(samples.close);
    await tester.pumpWidget(MaterialApp(home:PetDeviceTilt(enabled:true,samples:samples.stream,child:const SizedBox.expand())));
    samples.add(Offset.zero);await tester.pump();samples.add(const Offset(4,0));await tester.pump();
    expect(_perspectiveX(tester),greaterThan(0));
    samples.addError(StateError('sensor unavailable'));await tester.pump();
    expect(_perspectiveX(tester),0);expect(samples.hasListener,false);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('home pet tilts without altering affection, tap or swipe behavior', (tester) async {
    final samples=StreamController<Offset>.broadcast(sync:true);
    addTearDown(samples.close);
    final state=ValleyState(await SharedPreferences.getInstance())..particles=false..sound=false;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(navigatorObservers:[homeRouteObserver],home:Home(s:state,play:(_){},motionSamples:samples.stream)));
    await tester.pump();samples.add(Offset.zero);await tester.pump();samples.add(const Offset(4,0));await tester.pump();
    expect(_perspectiveX(tester),greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('pet')));await tester.pump();expect(state.affection,1);
    await tester.drag(find.byKey(const ValueKey('pet')),const Offset(50,0));await tester.pump();expect(state.affection,2);
    state.backgroundMotion=false;state.update();await tester.pump();
    expect(_perspectiveX(tester),0);expect(samples.hasListener,false);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
