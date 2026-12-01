import 'dart:math';
import 'package:audioplayers/audioplayers.dart';

const loadingTrack = 'audio/loading_theme.mp3';
const backgroundTracks = ['audio/background_sakuya3.mp3', 'audio/background_music_labs.mp3'];

/// One selection per app session, not a new track on every rebuild or resume.
String chooseBackgroundTrack(Random random) => backgroundTracks[random.nextInt(backgroundTracks.length)];

abstract class MusicOutput {
  Future<void> playLoop(String asset);
  Future<void> pause();
  Future<void> resume();
  Future<void> dispose();
}

class PlayerMusicOutput implements MusicOutput {
  final AudioPlayer _player = AudioPlayer();
  @override Future<void> playLoop(String asset) async {
    await _player.stop();
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource(asset), volume: .35);
  }
  @override Future<void> pause() => _player.pause();
  @override Future<void> resume() => _player.resume();
  @override Future<void> dispose() => _player.dispose();
}

/// Serializes all transitions, including a scene switch during an async start.
class MusicController {
  MusicController(this.output, this.backgroundTrack);
  final MusicOutput output;
  final String backgroundTrack;
  bool loading = true, enabled = true, foreground = true, _disposed = false;
  String? _current;
  bool _playing = false;
  Future<void> _queue = Future.value();

  Future<void> synchronize({required bool loading, required bool enabled, required bool foreground}) {
    this.loading=loading; this.enabled=enabled; this.foreground=foreground;
    _queue = _queue.then((_) async {
      if (_disposed) return;
      if (!this.enabled || !this.foreground) {
        if (_playing) { await output.pause(); _playing=false; }
        return;
      }
      final target = this.loading ? loadingTrack : backgroundTrack;
      if (_current != target) {
        await output.playLoop(target);
        _current=target; _playing=true;
      } else if (!_playing) {
        await output.resume(); _playing=true;
      }
    }).catchError((Object _) { _current=null; _playing=false; });
    return _queue;
  }
  Future<void> dispose() {
    _disposed=true;
    _queue=_queue.then((_)=>output.dispose()).catchError((Object _) {});
    return _queue;
  }
}
