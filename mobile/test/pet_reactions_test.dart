import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/model.dart';
import 'package:lunar_valley/pet_blink_face.dart';
import 'package:lunar_valley/pet_sounds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('each available pet has an existing interaction sound', () async {
    for (final pet in pets.where((pet) => pet.summonable)) {
      expect(petSounds, contains(pet.id));
      final data = await rootBundle.load('assets/audio/${petInteractionSound(pet.id)}.wav');
      expect(data.lengthInBytes, greaterThan(44));
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
    }
    expect(pets.where((pet) => pet.summonable).map((pet) => petInteractionSound(pet.id)).toSet().length, 29);
    expect(petInteractionSound('fenrir'), 'fenrir_bark');
    expect(petInteractionSound('aurora_stag'), 'pet_aurora');
    expect(petInteractionSound('sakura_stag'), 'pet_sakura');
    expect(petInteractionSound('marta'), 'pet_marta');
    expect(petInteractionSound('lunar_stag'), 'pet_lunaria');
    expect(petInteractionSound('noctarrius'), 'pet_noctarrius');
    expect(petInteractionSound('leviathan'), 'pet_leviathan');
  });
  test('blink frames preserve size, alpha and change only around the eyes', () async {
    const bounds = <String, List<int>>{
      'shadow_cat_form1': [210, 100, 445, 250], 'shadow_cat_form2': [215, 105, 490, 280],
      'shadow_cat_form3': [80, 130, 355, 290], 'fenrir_form1': [228, 43, 340, 118],
      'fenrir_form2': [330, 24, 410, 90], 'fenrir_form3': [460, 176, 540, 252],
      'moss_turtle_form1': [215, 94, 442, 253], 'moss_turtle_form2': [191, 108, 382, 227],
      'moss_turtle_form3': [298, 126, 380, 213],
      'tide_axolotl_form1': [172, 123, 398, 281], 'tide_axolotl_form2': [227, 103, 395, 220],
      'tide_axolotl_form3': [226, 96, 384, 198], 'kitsune_form1': [210, 75, 358, 168],
      'kitsune_form2': [312, 73, 461, 156], 'kitsune_form3': [367, 235, 543, 329],
      'cloud_fox_form1': [103, 132, 286, 254], 'cloud_fox_form2': [69, 105, 231, 212],
      'cloud_fox_form3': [60, 88, 184, 177],
      'velvet_cat_form1': [216, 90, 456, 229], 'velvet_cat_form2': [222, 102, 485, 261],
      'velvet_cat_form3': [82, 135, 351, 280], 'sun_lion_form1': [189, 137, 383, 264],
      'sun_lion_form2': [226, 99, 382, 199], 'sun_lion_form3': [285, 68, 408, 143],
      'river_otter_form1': [142, 12, 252, 85], 'river_otter_form2': [169, 12, 287, 90],
      'river_otter_form3': [148, 1, 266, 72],
      'wood_mouse_form1': [120, 56, 242, 142], 'wood_mouse_form2': [120, 66, 253, 157],
      'wood_mouse_form3': [145, 65, 286, 151], 'forest_raccoon_form1': [134, 62, 257, 139],
      'forest_raccoon_form2': [163, 73, 292, 163], 'forest_raccoon_form3': [201, 58, 337, 135],
      'paf_form1': [163, 10, 302, 112], 'paf_form2': [308, 10, 472, 127],
      'paf_form3': [525, 51, 710, 166],
      'neri_form1': [202, 47, 338, 146], 'neri_form2': [360, 157, 468, 242],
      'neri_form3': [575, 228, 680, 309], 'fosmerin_form1': [145, 103, 283, 186],
      'fosmerin_form2': [338, 141, 490, 234], 'fosmerin_form3': [437, 139, 602, 241],
      'water_drop_form1': [148, 80, 350, 215], 'water_drop_form2': [190, 188, 435, 363],
      'water_drop_form3': [200, 240, 483, 414],
      'moss_wisp_form1': [75, 67, 193, 145], 'moss_wisp_form2': [114, 108, 242, 196],
      'moss_wisp_form3': [103, 160, 255, 256], 'tide_wisp_form1': [72, 31, 189, 113],
      'tide_wisp_form2': [103, 104, 233, 195], 'tide_wisp_form3': [94, 133, 243, 230],
      'ember_wisp_form1': [73, 37, 191, 119], 'ember_wisp_form2': [107, 108, 236, 197],
      'ember_wisp_form3': [102, 141, 252, 236],
      'flamme_form1': [130, 117, 276, 205], 'flamme_form2': [169, 142, 309, 231],
      'flamme_form3': [243, 166, 381, 254], 'aurora_stag_form1': [123, 165, 308, 274],
      'aurora_stag_form2': [118, 136, 223, 207], 'aurora_stag_form3': [141, 113, 216, 168],
      'sakura_stag_form1': [171, 105, 311, 196], 'sakura_stag_form2': [297, 130, 385, 197],
      'sakura_stag_form3': [429, 222, 528, 295],
      'marta_form1': [133, 50, 286, 164], 'marta_form2': [137, 117, 337, 226],
      'marta_form3': [193, 154, 413, 272], 'lunar_stag_form1': [170, 91, 299, 189],
      'lunar_stag_form2': [269, 144, 369, 218], 'lunar_stag_form3': [373, 236, 478, 312],
      'noctarrius_form1': [111, 102, 271, 198], 'noctarrius_form2': [262, 133, 411, 227],
      'noctarrius_form3': [253, 219, 454, 329],
      'leviathan_form1': [160, 87, 282, 168], 'leviathan_form2': [281, 135, 382, 209],
      'leviathan_form3': [259, 167, 314, 222], 'stella_form1': [185, 30, 314, 117],
      'stella_form2': [295, 51, 368, 112], 'stella_form3': [363, 192, 443, 250],
      'dusk_moth_form1': [143, 165, 303, 250], 'dusk_moth_form2': [325, 202, 466, 269],
      'dusk_moth_form3': [467, 259, 599, 322],
    };
    expect(blinkingPets, pets.where((pet) => pet.summonable && !{'daffnia','aurora_owl'}.contains(pet.id)).map((pet) => pet.id).toSet());
    expect(bounds.length, blinkingPets.length * 3);
    for (final pet in blinkingPets) {
      for (var form = 1; form <= 3; form++) {
        expect(bounds, contains('${pet}_form$form'));
      }
    }
    for (final entry in bounds.entries) {
      Future<ui.Image> image(String suffix) async {
        final bytes = await rootBundle.load('assets/pets/${entry.key}$suffix.png');
        return decodeImageFromList(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
      }
      final original = await image(''), closed = await image('_blink');
      expect(closed.width, original.width); expect(closed.height, original.height);
      final a = (await original.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      final b = (await closed.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      // Tiny transparent highlights in the original moth eyes must be filled
      // when the eyes close. All other alpha pixels must remain untouched.
      const filledEyeHoles = <String, List<List<int>>>{
        'dusk_moth_form2': [[372, 226, 382, 236]],
        'dusk_moth_form3': [[512, 281, 520, 289], [565, 281, 571, 288]],
      };
      var changed = 0, alphaDifferences = 0, outsideEyeArea = 0;
      for (var y = 0; y < original.height; y++) {
        for (var x = 0; x < original.width; x++) {
          final index = (y * original.width + x) * 4;
          if (a[index + 3] != b[index + 3]) {
            final allowed = (filledEyeHoles[entry.key] ?? []).any((r) =>
              x >= r[0] && y >= r[1] && x < r[2] && y < r[3] &&
              a[index + 3] < b[index + 3]);
            if (!allowed) alphaDifferences++;
          }
          if (a[index] != b[index] || a[index + 1] != b[index + 1] || a[index + 2] != b[index + 2]) {
            final r = entry.value;
            if (x < r[0] || y < r[1] || x >= r[2] || y >= r[3]) outsideEyeArea++;
            changed++;
          }
        }
      }
      expect(alphaDifferences, 0);
      expect(outsideEyeArea, 0);
      expect(changed, greaterThan(100));
      original.dispose(); closed.dispose();
    }
  });
  testWidgets('blink pauses when disabled and restarts with an open face', (tester) async {
    final pet = pets.firstWhere((p) => p.id == 'shadow_cat');
    Future<void> show(bool enabled) => tester.pumpWidget(MaterialApp(home: PetBlinkFace(pet: pet, stage: 0, enabled: enabled)));
    String asset() => (tester.widget<Image>(find.byKey(const ValueKey('pet-face'))).image as AssetImage).assetName;
    await show(true); expect(asset(), endsWith('shadow_cat_form1.png'));
    for (var i = 0; i < 80 && !asset().endsWith('_blink.png'); i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(asset(), endsWith('shadow_cat_form1_blink.png'));
    await show(false); expect(asset(), endsWith('shadow_cat_form1.png'));
    await tester.pump(const Duration(seconds: 10)); expect(asset(), endsWith('shadow_cat_form1.png'));
    await show(true); expect(asset(), endsWith('shadow_cat_form1.png'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pet bends toward horizontal and vertical swipe directions', (tester) async {
    final direction = ValueNotifier<Offset>(const Offset(1, 0));
    addTearDown(direction.dispose);
    await tester.pumpWidget(MaterialApp(home: Center(child: PetStrokeStretch(
      strength: const AlwaysStoppedAnimation(1.0), direction: direction,
      child: const SizedBox(width: 100, height: 100),
    ))));
    Transform stretch() => tester.widget<Transform>(find.byKey(const ValueKey('pet-stroke-stretch')));
    expect(stretch().alignment, Alignment.bottomCenter);
    expect(stretch().transform.entry(0, 1), closeTo(-.065, .0001));
    direction.value = const Offset(-1, 0);
    await tester.pump();
    expect(stretch().transform.entry(0, 1), closeTo(.065, .0001));
    direction.value = const Offset(0, -1);
    await tester.pump();
    expect(stretch().transform.entry(1, 1), closeTo(1.055, .0001));
    direction.value = const Offset(0, 1);
    await tester.pump();
    expect(stretch().transform.entry(1, 1), closeTo(.945, .0001));
    direction.value = const Offset(.7071067811865476, .7071067811865476);
    await tester.pump();
    expect(stretch().transform.entry(0, 1), closeTo(-.065 * .7071067811865476, .0001));
    expect(stretch().transform.entry(1, 1), closeTo(1 - .055 * .7071067811865476, .0001));
  });

}
