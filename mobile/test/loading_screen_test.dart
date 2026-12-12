import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/effects.dart';
import 'package:lunar_valley/loading_screen.dart';

void main(){
  testWidgets('loading waits for assets and minimum duration; effects follow settings', (tester) async {
    tester.view.physicalSize=const Size(720,360);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final ready=Completer<void>();var calls=0;
    await tester.pumpWidget(MaterialApp(home:LoadingScreen(onReady:(){calls++;},particles:true,minimumDuration:const Duration(seconds:2),prepareAssets:(_)=>ready.future)));
    await tester.pump();expect(find.byType(SparkleField),findsNWidgets(2));
    await tester.pump(const Duration(seconds:3));expect(calls,0);
    ready.complete();await tester.pump();expect(calls,1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MaterialApp(home:LoadingScreen(onReady:(){},particles:false,minimumDuration:Duration.zero,prepareAssets:(_) async {})));
    await tester.pump();expect(find.byType(SparkleField),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('disposing during the minimum delay cancels it and does not navigate', (tester) async {
    var calls=0;
    await tester.pumpWidget(MaterialApp(home:LoadingScreen(onReady:(){calls++;},particles:false,
      minimumDuration:const Duration(seconds:10),prepareAssets:(_) async {})));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds:12));
    expect(calls,0);expect(tester.takeException(),isNull);
  });
  testWidgets('disposing loading screen does not navigate afterwards', (tester) async {
    final ready=Completer<void>();var calls=0;
    await tester.pumpWidget(MaterialApp(home:LoadingScreen(onReady:(){calls++;},particles:false,minimumDuration:Duration.zero,prepareAssets:(_)=>ready.future)));
    await tester.pump();await tester.pumpWidget(const SizedBox.shrink());ready.complete();await tester.pump();expect(calls,0);
  });
}
