/// Each available pet has a short stylised cue; Fenrir uses a CC0 dog bark.
const petSounds = <String, String>{
  'shadow_cat':'pet_cat', 'velvet_cat':'pet_cat', 'sun_lion':'pet_cat',
  'cloud_fox':'pet_fox', 'kitsune':'pet_fox', 'fosmerin':'pet_fox',
  'moss_turtle':'pet_soft', 'wood_mouse':'pet_soft', 'forest_raccoon':'pet_soft',
  'paf':'pet_soft', 'river_otter':'pet_soft',
  'tide_axolotl':'pet_water', 'water_drop':'pet_water', 'tide_wisp':'pet_water',
  'neri':'pet_water', 'marta':'pet_marta', 'noctarrius':'pet_noctarrius',
  'aurora_stag':'pet_aurora', 'sakura_stag':'pet_sakura', 'lunar_stag':'pet_lunaria',
  'moss_wisp':'pet_chime', 'daffnia':'pet_chime',
  'ember_wisp':'pet_magic', 'flamme':'pet_magic', 'leviathan':'pet_leviathan',
  'stella':'pet_bird', 'dusk_moth':'pet_moth', 'fenrir':'fenrir_bark',
};
String petInteractionSound(String id) => petSounds[id] ?? 'pet_cuddle';
