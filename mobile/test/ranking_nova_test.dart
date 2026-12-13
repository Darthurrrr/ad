import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/main.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/nova_chat.dart';
import 'package:lunar_valley/ranking.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));

  test('ranking uses saved completed games, fixed bots and deterministic tie break', () async {
    final prefs=await SharedPreferences.getInstance();
    var state=ValleyState(prefs)..name='Мира'..gamesPlayed=5;
    expect(rankingScore(state),50);
    expect(rankingPlace(state),7);
    state.recordGame('Проверка',8,2,[400,500],30);
    expect(rankingScore(state),60);
    expect(rankingPlace(state),6); // tie with bot on 60, player first
    expect(rankingEntries(state).where((entry)=>!entry.isPlayer).length,rankingBots.length);
    await Future<void>.delayed(Duration.zero);
    state=ValleyState(prefs)..load();
    expect(state.name,'Мира');expect(rankingScore(state),60);expect(rankingPlace(state),6);
    state.gamesPlayed=100;expect(rankingPlace(state),1);
  });

  test('Nova uses real progress and explains bots without inventing history', () async {
    final state=ValleyState(await SharedPreferences.getInstance())..name='Мира';
    expect(novaAnswer('progress',state),contains('ещё не завершил'));
    state.gamesPlayed=8;state.lastAccuracy=90;
    state.history=[{'accuracy':80},{'accuracy':90}];
    expect(novaAnswer('progress',state),contains('85%'));
    expect(novaAnswer('ranking',state),contains('боты'));
    expect(novaAnswer('ranking',state),contains('80 очков'));
    state.journeyCompleted=3;
    expect(novaAnswer('journey',state),contains('узлов: 3'));
    expect(novaAnswer('pets',state),contains(state.pet.name));
    expect(novaAnswer('pets',state),isNot(contains('день рождения')));
  });

  testWidgets('side rating and settings analytics and Nova remain reachable', (tester) async {
    final state=ValleyState(await SharedPreferences.getInstance())..particles=false..backgroundMotion=false;
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),navigatorObservers:[homeRouteObserver],home:Home(s:state,play:(_){})));
    await tester.pump();
    expect(find.byWidgetPredicate((w)=>w is SidebarButton && w.label=='Аналитика'),findsNothing);
    final rating=find.byWidgetPredicate((w)=>w is SidebarButton && w.label=='Рейтинг');
    expect(rating,findsOneWidget);
    await tester.tap(rating);await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(RankingBoard),findsOneWidget);
    expect(find.textContaining('боты с постоянными'),findsOneWidget);
    expect(find.byKey(const ValueKey('ranking-player')),findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.byTooltip('Настройки'));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    final analytics=find.byKey(const ValueKey('settings-analytics'));
    await tester.ensureVisible(analytics);await tester.pump();await tester.tap(analytics);await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.textContaining('Средняя точность'),findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));await tester.pump();await tester.pump(const Duration(milliseconds:400));
    final chat=find.byKey(const ValueKey('settings-nova-chat'));
    await tester.ensureVisible(chat);await tester.pump();await tester.tap(chat);await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(find.byType(NovaChatScreen),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nova-topic-progress')));await tester.pump();
    expect(find.textContaining('ещё не завершил'),findsOneWidget);
    final rankingTopic=find.byKey(const ValueKey('nova-topic-ranking'));
    await tester.ensureVisible(rankingTopic);await tester.pump();await tester.tap(rankingTopic);await tester.pump();await tester.pump();
    expect(find.textContaining('соперники — боты'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Nova chat fits compact landscape', (tester) async {
    final state=ValleyState(await SharedPreferences.getInstance())..backgroundMotion=false;
    tester.view.physicalSize=const Size(720,360);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:NovaChatScreen(state:state)));
    expect(find.text('Разговор с Новой'),findsOneWidget);
    expect(find.text('Готовые вопросы · без сети'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nova-topic-progress')));await tester.pump();
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
