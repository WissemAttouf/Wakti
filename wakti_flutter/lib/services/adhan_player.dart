import 'package:audioplayers/audioplayers.dart';

/// Lecture de l'adhan complet dans l'appli.
class AdhanPlayer {
  AdhanPlayer._();
  static final instance = AdhanPlayer._();
  final _p = AudioPlayer();
  bool playing = false;

  String _asset(String prayer) => switch (prayer) {
        'fajr' => 'audio/adhan-fajr.mp3',
        'maghrib' => 'audio/adhan-maghrib.mp3',
        _ => 'audio/adhan-standard.mp3',
      };

  Future<void> playFor(String prayer) async {
    await _p.stop();
    await _p.play(AssetSource(_asset(prayer)));
    playing = true;
    _p.onPlayerComplete.first.then((_) => playing = false);
  }

  Future<void> stop() async {
    await _p.stop();
    playing = false;
  }
}
