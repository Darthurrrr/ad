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
}
