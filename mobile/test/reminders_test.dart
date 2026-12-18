import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));

  test('disabled by default, opt-in survives reload and reset disables it', () async {
    final prefs=await SharedPreferences.getInstance();
    var state=ValleyState(prefs);
    expect(state.remindersEnabled,isFalse);
    state.remindersEnabled=true;state.update();await Future<void>.delayed(Duration.zero);
    state=ValleyState(prefs)..load();expect(state.remindersEnabled,isTrue);
    state.reset();expect(state.remindersEnabled,isFalse);
  });

  test('plan uses next unclaimed mail, ignores expired or claimed rewards and follows streak', () async {
    var now=DateTime(2027,12,31,12);
    const mail=[SystemMail.update('update_a','A','A',5,releaseDate:(2027,12,30)),
      SystemMail.update('update_b','B','B',5,releaseDate:(2027,12,31))];
    final state=ValleyState(await SharedPreferences.getInstance(),clock:()=>now,systemMessages:mail);
    state.remindersEnabled=true;state.recordDailyLogin(now);
    var plan=ReminderPlan.fromState(state,now);
    expect(plan.enabled,isTrue);expect(plan.checkinDay,'');
    expect(plan.streakDeadline,DateTime(2028,1,2));
    expect(plan.mailDeadline,DateTime(2028,1,2));
    expect(state.claimMail('update_a'),isTrue);
    plan=ReminderPlan.fromState(state,now);expect(plan.mailDeadline,DateTime(2028,1,3));
    expect(state.claimCheckin(now),isTrue);
    expect(ReminderPlan.fromState(state,now).checkinDay,'2027-12-31');
    now=DateTime(2028,1,3);
    plan=ReminderPlan.fromState(state,now);
    expect(plan.mailDeadline,isNull);expect(plan.streakDeadline,isNull);
  });

  test('no deadline when no unread eligible reward', () async {
    final now=DateTime(2027,2,10);
    final state=ValleyState(await SharedPreferences.getInstance(),clock:()=>now,systemMessages:const []);
    expect(ReminderPlan.fromState(state,now).mailDeadline,isNull);
  });
}
