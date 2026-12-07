import 'dart:math';
import 'package:audioplayers/audioplayers.dart';

const loadingTrack = 'audio/loading_theme.mp3';
const underwaterTrack = 'audio/abyssal_drift.mp3';
const starPianoTrack = 'audio/star_piano_music.wav';
const backgroundTracks = ['audio/background_sakuya3.mp3', 'audio/background_music_labs.mp3'];

/// One selection per app session, not a new track on every rebuild or resume.
String chooseBackgroundTrack(Random random) => backgroundTracks[random.nextInt(backgroundTracks.length)];

abstract class MusicOutput {
  Future<void> playLoop(String asset);
  Future<void> pause();
  Future<void> resume();
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

class PlayerMusicOutput implements MusicOutput {
  final AudioPlayer _player = AudioPlayer();
  @override Future<void> playLoop(String asset) async {
    await _player.stop();
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource(asset), volume: .28);
  }
  @override Future<void> pause() => _player.pause();
  @override Future<void> resume() => _player.resume();
  @override Future<void> setVolume(double volume) => _player.setVolume(volume);
  @override Future<void> dispose() => _player.dispose();
}

/// Serializes all transitions, including a scene switch during an async start.
class MusicController {
  MusicController(this.output, this.backgroundTrack);
  final MusicOutput output;
  final String backgroundTrack;
  bool loading = true, enabled = true, foreground = true, underwater = false, _disposed = false;
  String? _current;
  bool _playing = false;
  bool _ducked = false;
  bool _training = false;
  bool _shop = false;
  bool _piano = false;
  // Sound effects duck the already-lower game volume without restarting music.
  double get _volume => _ducked ? .08 : (_shop ? .16 : (_training ? .19 : .28));
  Future<void> _queue = Future.value();

  Future<void> synchronize({required bool loading, required bool enabled, required bool foreground, bool underwater=false}) {
    this.loading=loading; this.enabled=enabled; this.foreground=foreground;this.underwater=underwater;
    _queue = _queue.then((_) async {
      if (_disposed) return;
      if (!this.enabled || !this.foreground) {
        if (_playing) { await output.pause(); _playing=false; }
        return;
      }
      final target = this.loading ? loadingTrack : (_piano ? starPianoTrack : (this.underwater ? underwaterTrack : backgroundTrack));
      if (_current != target) {
        await output.playLoop(target);
        _current=target; _playing=true;
        if (_ducked || _training || _shop) await output.setVolume(_volume);
      } else if (!_playing) {
        await output.resume(); _playing=true;
      }
    }).catchError((Object _) { _current=null; _playing=false; });
    return _queue;
  }
  Future<void> _updateVolume() {
    _queue=_queue.then((_) async {
      if (!_disposed && _current!=null) await output.setVolume(_volume);
    }).catchError((Object _) {});
    return _queue;
  }
  Future<void> setDucked(bool value) { _ducked=value; return _updateVolume(); }
  Future<void> setTraining(bool value) { _training=value; return _updateVolume(); }
  Future<void> setPiano(bool value) {
    _piano=value;
    return synchronize(loading:loading,enabled:enabled,foreground:foreground,underwater:underwater);
  }
  Future<void> setShop(bool value) { _shop=value; return _updateVolume(); }
  Future<void> dispose() {
    _disposed=true;
    _queue=_queue.then((_)=>output.dispose()).catchError((Object _) {});
    return _queue;
  }
}
