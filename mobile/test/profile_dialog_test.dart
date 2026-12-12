import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/app_theme.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/profile_dialog.dart';
import 'package:lunar_valley/parallax_background.dart';
import 'package:lunar_valley/ornate_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('profile scrolls with a full collection and saves changes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state=ValleyState(await SharedPreferences.getInstance());
    state.owned=pets.map((p)=>p.id).toList();
    tester.view.physicalSize=const Size(720,360);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:valleyTheme(),home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()=>showDialog<void>(context:context,builder:(_)=>ProfileDialog(state:state)),child:const Text('Открыть'))))));
    await tester.tap(find.text('Открыть'));await tester.pump(const Duration(milliseconds:400));
    final bg=tester.widget<ParallaxBackground>(find.byKey(const ValueKey('profile-background-art')));
    expect(bg.enabled,true);expect(bg.asset,'assets/backgrounds/collection_art.jpg');
    state.backgroundMotion=false;state.update();await tester.pump();
    expect(tester.widget<ParallaxBackground>(find.byKey(const ValueKey('profile-background-art'))).enabled,false);
    expect(find.byType(ProfileAvatarFrame),findsWidgets);expect(find.byType(LevelBadge),findsOneWidget);
    expect(find.byWidgetPredicate((w)=>w is Image && w.image is AssetImage && ((w.image as AssetImage).assetName=='assets/ui/profile_frame_art.png' || (w.image as AssetImage).assetName=='assets/ui/level_badge_art.png')),findsNothing);
    await tester.enterText(find.byType(TextField),'Луна');
    FocusManager.instance.primaryFocus?.unfocus();await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('profile-save')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-save')));await tester.pump(const Duration(milliseconds:400));
    expect(state.name,'Луна');expect(tester.takeException(),isNull);
  });
}
