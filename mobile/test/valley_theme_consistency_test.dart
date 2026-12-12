import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';

void main() {
  testWidgets('shared cards, choices and controls keep the valley palette', (tester) async {
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:Scaffold(body:Column(children:[
      const Card(child:Text('Панель')),
      ChoiceChip(label:const Text('Выбор'),selected:true,onSelected:(_){}),
      OutlinedButton(onPressed:(){},child:const Text('Кнопка')),
      Switch(value:true,onChanged:(_){}),
      const LinearProgressIndicator(value:.5),
    ]))));
    final context=tester.element(find.text('Панель'));final theme=Theme.of(context);
    expect(theme.cardTheme.color,const Color(0xff382752));
    expect(theme.chipTheme.selectedColor,const Color(0xff6d527f));
    expect(theme.progressIndicatorTheme.color,ValleyColors.gold);
    expect(find.text('Выбор'),findsOneWidget);expect(tester.takeException(),isNull);
  });
}
