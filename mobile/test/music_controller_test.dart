import 'dart:async';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunar_valley/music_controller.dart';

class FakeOutput implements MusicOutput {
  final calls=<String>[];
  Completer<void>? blockStart;
  @override Future<void> playLoop(String asset) async { calls.add('play:$asset'); await blockStart?.future; }
  @override Future<void> pause() async {calls.add('pause');}
  @override Future<void> resume() async {calls.add('resume');}
  @override Future<void> setVolume(double volume) async {calls.add('volume:$volume');}
  @override Future<void> dispose() async {calls.add('dispose');}
}
void main() {
  test('choose only once per session from the two supplied background tracks', () {
    final random=Random(42);
    final choices=List.generate(100,(_)=>chooseBackgroundTrack(random)).toSet();
    expect(choices,backgroundTracks.toSet());
  });
  test('loading gives way to one looping track; mute and lifecycle resume it', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks[1]);
    await controller.synchronize(loading:true,enabled:true,foreground:true);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.synchronize(loading:false,enabled:false,foreground:true);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.synchronize(loading:false,enabled:true,foreground:false);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.dispose();
    expect(output.calls,['play:$loadingTrack','play:${backgroundTracks[1]}','pause','resume','pause','resume','dispose']);
  });
  test('an async loading start cannot leave the old track playing on a quick switch', () async {
    final output=FakeOutput()..blockStart=Completer<void>();final controller=MusicController(output,backgroundTracks.first);
    final start=controller.synchronize(loading:true,enabled:true,foreground:true);
    await Future<void>.delayed(Duration.zero);
    final switchTrack=controller.synchronize(loading:false,enabled:true,foreground:true);
    output.blockStart!.complete();await start;await switchTrack;
    expect(output.calls,['play:$loadingTrack','play:${backgroundTracks.first}']);
    await controller.dispose();
  });
  test('disabled music does not start on the loading screen', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:true,enabled:false,foreground:true);
    await controller.synchronize(loading:false,enabled:false,foreground:true);
    expect(output.calls,isEmpty);await controller.dispose();
  });
  test('music ducks during effects and returns to its prior volume', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.setDucked(true);await controller.setDucked(false);
    expect(output.calls,['play:${backgroundTracks.first}','volume:0.08','volume:0.28']);
    await controller.dispose();
  });

  test('training is quieter, effects duck further, and exit restores volume', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.setTraining(true);
    await controller.setDucked(true);
    await controller.setDucked(false);
    await controller.setTraining(false);
    expect(output.calls,['play:${backgroundTracks.first}','volume:0.19','volume:0.08','volume:0.19','volume:0.28']);
    await controller.dispose();
  });
  test('training respects mute and pause, including track initialization', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:false,enabled:false,foreground:true);
    await controller.setTraining(true);
    expect(output.calls,isEmpty);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    expect(output.calls,['play:${backgroundTracks.first}','volume:0.19']);
    await controller.synchronize(loading:false,enabled:true,foreground:false);
    await controller.setTraining(false);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    expect(output.calls,['play:${backgroundTracks.first}','volume:0.19','pause','volume:0.28','resume']);
    await controller.dispose();
  });

  test('piano selects its own backing and restores the current world track', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.setPiano(true);
    await controller.synchronize(loading:false,enabled:true,foreground:false);
    await controller.synchronize(loading:false,enabled:true,foreground:true,underwater:true);
    await controller.setPiano(false);
    expect(output.calls,['play:${backgroundTracks.first}','play:$starPianoTrack','pause','resume','play:$underwaterTrack']);
    await controller.dispose();
  });
  test('muted background music stays muted in piano mode', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:false,enabled:false,foreground:true);
    await controller.setPiano(true);expect(output.calls,isEmpty);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    expect(output.calls,['play:$starPianoTrack']);
    await controller.setPiano(false);await controller.dispose();
  });

  test('shop lowers music without restarting it', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:false,enabled:true,foreground:true);
    await controller.setShop(true);await controller.setShop(false);
    expect(output.calls,['play:${backgroundTracks.first}','volume:0.16','volume:0.28']);
    await controller.dispose();
  });

  test('underwater track changes with the pet and returns to the chosen valley track', () async {
    final output=FakeOutput();final controller=MusicController(output,backgroundTracks.first);
    await controller.synchronize(loading:true,enabled:true,foreground:true,underwater:true);
    await controller.synchronize(loading:false,enabled:true,foreground:true,underwater:true);
    await controller.synchronize(loading:false,enabled:true,foreground:true,underwater:true);
    await controller.synchronize(loading:false,enabled:true,foreground:true,underwater:false);
    expect(output.calls,['play:$loadingTrack','play:$underwaterTrack','play:${backgroundTracks.first}']);
    await controller.dispose();
  });
}
