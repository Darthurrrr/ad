import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/quest_cards.dart';
import 'package:lunar_valley/section_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('quest styling keeps original reward and achievement progress', (tester) async {
    final state = ValleyState(await SharedPreferences.getInstance())
      ..particles = false ..sound = false ..gamesPlayed = 3 ..lastAccuracy = 80;
    state.history = [{'time': DateTime.now().toIso8601String(), 'accuracy': 80, 'title': 'Тест', 'errors': 1, 'avg': 300}];
    tester.view.physicalSize = const Size(900, 420);tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: valleyTheme(), navigatorObservers: [homeRouteObserver],
      home: Home(s: state, play: (_) {})));
    await tester.pump();
    await tester.tap(find.byWidgetPredicate((w) => w is SidebarButton && w.label == 'Задания'));
    await tester.pump();await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SectionScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('quest-mascot')), findsOneWidget);
    expect(find.byKey(const ValueKey('quest-daily')), findsOneWidget);
    final quest = find.byKey(const ValueKey('quest-games'));
    await tester.ensureVisible(quest);await tester.pump();
    await tester.tap(find.descendant(of: quest, matching: find.text('Забрать')));await tester.pump();
    expect(state.gems, 80);expect(state.claimedQuests, contains('games'));
    expect(find.descendant(of: quest, matching: find.text('Получено')), findsOneWidget);
    expect(state.gems, 80);
    await tester.tap(find.byKey(const ValueKey('section-tab-Достижения')));
    await tester.pump();await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('achievement-first')), findsOneWidget);
    final first = tester.widget<QuestCard>(find.byKey(const ValueKey('achievement-first')));
    final trail = tester.widget<QuestCard>(find.byKey(const ValueKey('achievement-trail')));
    expect(first.status, 'Открыто');expect(first.progress, 1);
    expect(trail.status, 'В процессе');expect(trail.progress, closeTo(.3, .001));
    expect(state.gems, 80); // Achievements do not invent new payouts.
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('quest panels remain scrollable on compact landscape', (tester) async {
    tester.view.physicalSize = const Size(720, 360);tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: valleyTheme(),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
      home: SectionScreen(title:'Задания', onSwitch: (_) {}, child: Column(children: [
        for(var i=0;i<5;i++) QuestCard(icon:Icons.star,title:'Задание $i',detail:'Выполни тренировку',
          progress:.5,progressLabel:'1 / 2',status:'В процессе'),
      ]))));
    await tester.pump();
    await tester.ensureVisible(find.text('Задание 4'));await tester.pump();
    expect(find.byKey(const ValueKey('section-content-scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
