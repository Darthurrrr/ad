import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/effects.dart';

void main() {
  testWidgets('slash overlay preserves taps, swipes and neighbouring buttons', (tester) async {
    var taps=0, swipes=0, buttonTaps=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Column(children:[
      SlashEffectOverlay(child:GestureDetector(key:const ValueKey('touch-target'),onTap:()=>taps++,onPanEnd:(_)=>swipes++,child:Container(width:180,height:180,color:Colors.purple))),
      TextButton(onPressed:()=>buttonTaps++,child:const Text('Кнопка')),
    ]))));
    expect(find.byKey(const ValueKey('slash-painter')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('touch-target')));await tester.pump();
    expect(taps,1); expect(swipes,0);
    await tester.drag(find.byKey(const ValueKey('touch-target')),const Offset(65,0));await tester.pump();
    expect(taps,1); expect(swipes,1);
    await tester.tap(find.text('Кнопка'));await tester.pump();
    expect(buttonTaps,1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('disabling effects does not disable gestures', (tester) async {
    var taps=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SlashEffectOverlay(enabled:false,child:GestureDetector(key:const ValueKey('disabled-target'),onTap:()=>taps++,child:Container(width:100,height:100,color:Colors.purple))))));
    await tester.tap(find.byKey(const ValueKey('disabled-target')));await tester.pump();
    expect(taps,1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('tap makes no artificial mark and swipes use canvas coordinates', (tester) async {
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Align(alignment:Alignment.topLeft,child:Padding(
      padding:const EdgeInsets.only(left:80,top:40),child:Transform.scale(scale:1.25,alignment:Alignment.topLeft,child:SlashEffectOverlay(child:Container(key:const ValueKey('canvas-target'),width:160,height:120,color:Colors.purple))),
    )))));
    final canvas=find.byKey(const ValueKey('slash-painter'));
    SlashTrailPainter painter()=>tester.widget<CustomPaint>(canvas).painter! as SlashTrailPainter;
    await tester.tap(find.byKey(const ValueKey('canvas-target')));await tester.pump();expect(painter().points,isEmpty);
    final box=tester.renderObject<RenderBox>(canvas);final start=box.localToGlobal(const Offset(25,35));
    final gesture=await tester.startGesture(start);await gesture.moveTo(box.localToGlobal(const Offset(75,35)));await tester.pump();
    expect(painter().points.first.dx,closeTo(25,.1));expect(painter().points.first.dy,closeTo(35,.1));
    expect(painter().points.last.dx,closeTo(75,.1));expect(painter().points.last.dy,closeTo(35,.1));
    await gesture.up();await tester.pump();await tester.pump(const Duration(milliseconds:400));expect(painter().points,isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
