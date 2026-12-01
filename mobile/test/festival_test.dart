import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('festival boundaries and countdown do not show zero days',(){
    expect(FestivalWindow(DateTime(2026,11,7,23,59)).active,true);
    expect(FestivalWindow(DateTime(2026,11,8)).active,false);
    expect(FestivalWindow(DateTime(2026,11,30)).deadline,DateTime(2026,12,1));
    expect(festivalCountdown(const Duration(minutes:45)), '45 мин.');
    expect(festivalCountdown(const Duration(hours:2,minutes:5)), '2 ч. 5 мин.');
  });
  test('event reward is once per active cycle and persists',() async {
    SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    final state=ValleyState(prefs);
    final now=DateTime(2026,11,4,12);
    state.history=List.generate(3,(i)=>{'time':DateTime(2026,11,2+i).toIso8601String()});
    expect(state.festivalGames(now),3);
    expect(state.claimFestival(now),true);
    expect(state.gems,80);
    expect(state.claimFestival(now),false);
    await Future<void>.delayed(Duration.zero);
    final restored=ValleyState(prefs)..load();
    expect(restored.claimFestival(now),false);
    expect(restored.claimFestival(DateTime(2026,11,8)),false);
  });
}
