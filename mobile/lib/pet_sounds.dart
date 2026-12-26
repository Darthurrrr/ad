/// Each available pet has its own short stylised cue; Fenrir uses a CC0 dog bark.
const petSounds = <String, String>{
  'shadow_cat':'pet_shadow_cat', 'velvet_cat':'pet_velvet_cat', 'sun_lion':'pet_sun_lion',
  'cloud_fox':'pet_cloud_fox', 'kitsune':'pet_kitsune', 'fosmerin':'pet_fosmerin',
  'moss_turtle':'pet_moss_turtle', 'wood_mouse':'pet_wood_mouse', 'forest_raccoon':'pet_forest_raccoon',
  'paf':'pet_paf', 'river_otter':'pet_river_otter',
  'tide_axolotl':'pet_tide_axolotl', 'water_drop':'pet_water_drop', 'tide_wisp':'pet_tide_wisp',
  'neri':'pet_neri', 'marta':'pet_marta', 'noctarrius':'pet_noctarrius',
  'aurora_stag':'pet_aurora', 'sakura_stag':'pet_sakura', 'lunar_stag':'pet_lunaria',
  'moss_wisp':'pet_moss_wisp', 'daffnia':'pet_daffnia',
  'ember_wisp':'pet_ember_wisp', 'flamme':'pet_flamme', 'leviathan':'pet_leviathan',
  'aurora_owl':'pet_aurora_owl', 'stella':'pet_bird', 'dusk_moth':'pet_moth', 'fenrir':'fenrir_bark',
};
String petInteractionSound(String id) => petSounds[id] ?? 'pet_cuddle';
