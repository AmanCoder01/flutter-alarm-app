import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../models/alarm_sound.dart';

class SoundPreviewService {
  SoundPreviewService({AudioPlayer? player})
      : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  String? _playingSoundId;

  String? get playingSoundId => _playingSoundId;

  Future<void> togglePreview(
    AlarmSound sound, {
    void Function()? onComplete,
  }) async {
    if (_playingSoundId == sound.id) {
      await stop();
      return;
    }
    await stop();
    _playingSoundId = sound.id;
    _player.onPlayerComplete.first.then((_) {
      if (_playingSoundId == sound.id) {
        _playingSoundId = null;
        onComplete?.call();
      }
    });
    await _player.play(AssetSource(sound.assetPath));
  }

  Future<void> stop() async {
    _playingSoundId = null;
    await _player.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
