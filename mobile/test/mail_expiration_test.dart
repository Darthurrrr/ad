import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/mail_screen.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('fixed birthday calendar covers every pet without invalid dates', () {
    expect(petBirthdays.keys.toSet(), pets.map((p) => p.id).toSet());
    for(final date in petBirthdays.values) {
      final parsed=DateTime(2027,date.$1,date.$2);
      expect((parsed.month,parsed.day),date);
    }
    expect(birthdayLabel('shadow_cat'),'17.01');
  });

  test('old update mail is expired for new and existing saves, without revoking rewards', () async {
    var now=DateTime(2027,11,29,12);
    final prefs=await SharedPreferences.getInstance();
    await prefs.setString(ValleyState.key,jsonEncode({'gems':123,'mailClaimed':true,'updateMailClaimed':true,'owned':['shadow_cat'],'mailReceivedAt':{'marine_update':now.toIso8601String()}}));
    var state=ValleyState(prefs,clock:()=>now)..load();
    expect(state.gems,123);expect(state.updateMailClaimed,isTrue);
    for(final mail in systemMail.where((m)=>m.isUpdate)) {
      expect(state.availableMail.any((m)=>m.id==mail.id),isFalse);
      expect(state.claimMail(mail.id),isFalse);
    }
    now=DateTime(2001); // An old clock must not resurrect retired messages.
    expect(state.availableMail.any((m)=>m.isUpdate),isFalse);
    state=ValleyState(prefs,clock:()=>now)..load();
    expect(state.gems,123);expect(state.updateMailClaimed,isTrue);
  });

  test('dated update uses three local calendar days, not first launch, and claims persist', () async {
    var now=DateTime(2027,12,30,23,59);
    const letter=SystemMail.update('new_update','Обновление','Подарок',60,releaseDate:(2027,12,31));
    final prefs=await SharedPreferences.getInstance();
    var state=ValleyState(prefs,clock:()=>now,systemMessages:[letter])..load();
    expect(state.availableMail,isEmpty);
    now=DateTime(2027,12,31);expect(state.availableMail.single.id,'new_update');
    now=DateTime(2028,1,2,23,59);expect(state.availableMail.single.id,'new_update');
    expect(state.claimMail('new_update'),isTrue);expect(state.gems,120);
    await Future<void>.delayed(Duration.zero);
    state=ValleyState(prefs,clock:()=>now,systemMessages:[letter])..load();
    expect(state.claimMail('new_update'),isFalse);expect(state.gems,120);
    now=DateTime(2028,1,3);expect(state.availableMail,isEmpty);
    expect(state.claimMail('new_update'),isFalse);
    final late=ValleyState(await SharedPreferences.getInstance(),clock:()=>now,systemMessages:[letter]);
    expect(late.availableMail,isEmpty);
  });

  test('new saves keep delivery time on restart even without opening mail', () async {
    var now=DateTime(2027,11,29,12);
    final prefs=await SharedPreferences.getInstance();
    var state=ValleyState(prefs,clock:()=>now)..load();
    final arrival=state.mailReceivedAt['welcome'];
    await Future<void>.delayed(Duration.zero);
    now=now.add(const Duration(days:4));
    state=ValleyState(prefs,clock:()=>now)..load();
    expect(state.availableMail,isEmpty);
    expect(state.mailReceivedAt['welcome'],arrival);
  });

  test('birthday belongs to owned pets, ends at midnight and rewards only once per year', () async {
    var now=DateTime(2027,1,17,12);
    final prefs=await SharedPreferences.getInstance();
    var state=ValleyState(prefs,clock:()=>now)..load();
    const id='birthday_shadow_cat_2027';
    expect(state.availableMail.first.id,id);
    expect(state.availableMail.first.sender,'Сумрак');
    expect(state.mailDeadline(state.availableMail.first),DateTime(2027,1,18));
    expect(state.availableMail.any((m)=>m.id.startsWith('birthday_moss_turtle')),isFalse);
    expect(state.claimMail(id),isTrue);
    expect(state.gems,80);
    expect(state.claimMail(id),isFalse);
    await Future<void>.delayed(Duration.zero);
    state=ValleyState(prefs,clock:()=>now)..load();
    expect(state.mailRewardClaimed(id),isTrue);
    expect(state.claimMail(id),isFalse);
    state.deleteReadMail();
    expect(state.deletedMail,contains(id));
    await Future<void>.delayed(Duration.zero);
    state=ValleyState(prefs,clock:()=>now)..load();
    expect(state.availableMail.any((m)=>m.id==id),isFalse);
    now=DateTime(2028,1,17,23,59);
    const next='birthday_shadow_cat_2028';
    expect(state.claimMail(next),isTrue);
    expect(state.gems,100);
    now=DateTime(2028,1,18);
    expect(state.availableMail.any((m)=>m.id==next),isFalse);
    expect(state.claimMail(next),isFalse);
  });

  test('unclaimed birthday is unavailable after midnight and only present for owned pets', () async {
    var now=DateTime(2027,2,8,23,59);
    final state=ValleyState(await SharedPreferences.getInstance(),clock:()=>now);
    const id='birthday_moss_turtle_2027';
    expect(state.availableMail.any((m)=>m.id==id),isFalse);
    state.owned.add('moss_turtle');state.update();
    expect(state.availableMail.any((m)=>m.id==id),isTrue);
    now=DateTime(2027,2,9);
    expect(state.claimMail(id),isFalse);
    state.claimAllMail();
    expect(state.birthdayMailClaimed,isNot(contains(id)));
  });

  testWidgets('mail shows birthday sender and countdown and expires while open', (tester) async {
    var now=DateTime(2027,1,17,23,59);
    final state=ValleyState(await SharedPreferences.getInstance(),clock:()=>now);
    tester.view.physicalSize=const Size(900,420);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:MailScreen(state:state)));await tester.pump();
    expect(find.text('От: Сумрак'),findsOneWidget);
    expect(find.byKey(const ValueKey('mail-remaining')),findsOneWidget);
    expect(find.textContaining('1 мин.'),findsOneWidget);
    now=DateTime(2027,1,18);
    await tester.pump(const Duration(minutes:1));await tester.pump();
    expect(find.text('От: Сумрак'),findsNothing);
    expect(state.claimMail('birthday_shadow_cat_2027'),isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
