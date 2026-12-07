import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/background_motion_scope.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/parallax_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));

  testWidgets('panel keeps rounded border, input and interaction across motion changes', (tester) async {
    final state=ValleyState(await SharedPreferences.getInstance());
    var pressed=0;
    await tester.pumpWidget(BackgroundMotionScope(state:state,child:MaterialApp(home:Scaffold(body:Center(
      child:SizedBox(width:400,child:ValleyPanel(art:'assets/backgrounds/training_art.jpg',child:Column(mainAxisSize:MainAxisSize.min,children:[
        const TextField(key:ValueKey('panel-input')),
        FilledButton(key:const ValueKey('panel-action'),onPressed:()=>pressed++,child:const Text('Действие')),
      ]))),
    )))));
    await tester.pump();
    ParallaxBackground background()=>tester.widget<ParallaxBackground>(find.byKey(const ValueKey('panel-background-art')));
    expect(background().asset,'assets/backgrounds/training_art.jpg');expect(background().enabled,true);
    final border=tester.widget<Container>(find.byKey(const ValueKey('panel-art-border')));
    expect((border.decoration! as BoxDecoration).borderRadius,BorderRadius.circular(20));
    expect((border.decoration! as BoxDecoration).border,isNotNull);
    expect(find.ancestor(of:find.byKey(const ValueKey('panel-art-border')),matching:find.byType(ClipRRect)),findsNothing);
    await tester.enterText(find.byKey(const ValueKey('panel-input')),'Луна');
    state.backgroundMotion=false;state.update();await tester.pump();
    expect(background().enabled,false);
    expect(find.text('Луна'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('panel-action')));await tester.pump();
    expect(pressed,1);
    state.backgroundMotion=true;state.update();await tester.pump();
    expect(background().enabled,true);expect(find.text('Луна'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dialog route inherits the preference and keeps its controls', (tester) async {
    final state=ValleyState(await SharedPreferences.getInstance())..backgroundMotion=false;
    var pressed=0;
    await tester.pumpWidget(BackgroundMotionScope(state:state,child:MaterialApp(home:Scaffold(body:Builder(
      builder:(context)=>TextButton(onPressed:()=>showDialog<void>(context:context,builder:(_)=>ValleyDialog(title:'Игры',child:
        FilledButton(key:const ValueKey('dialog-action'),onPressed:()=>pressed++,child:const Text('Играть')))),child:const Text('Открыть')),
    )))));
    await tester.tap(find.text('Открыть'));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    ParallaxBackground background()=>tester.widget<ParallaxBackground>(find.byKey(const ValueKey('panel-background-art')));
    expect(background().asset,'assets/backgrounds/training_art.jpg');expect(background().enabled,false);
    state.backgroundMotion=true;state.update();await tester.pump();
    expect(background().enabled,true);
    await tester.tap(find.byKey(const ValueKey('dialog-action')));await tester.pump();
    expect(pressed,1);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
