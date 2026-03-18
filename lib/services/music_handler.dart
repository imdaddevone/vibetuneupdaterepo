import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

class MusicAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  VoidCallback? onSkipNext;
  VoidCallback? onSkipPrevious;

  MusicAudioHandler() {
    _initStreams();
  }

  void _initStreams() {
    // Listen to playback state
    _player.playbackEventStream.listen((event) {
      _broadcastState();
    });

    // Listen to player state (playing, paused, buffering, etc)
    _player.playerStateStream.listen((state) {
      _broadcastState();
    });
  }

  void _broadcastState() {
    final playing = _player.playing;
    final processingState = _player.processingState;

    AudioProcessingState audioServiceProcessingState;
    switch (processingState) {
      case ProcessingState.idle:
        audioServiceProcessingState = AudioProcessingState.idle;
        break;
      case ProcessingState.loading:
      case ProcessingState.buffering:
        audioServiceProcessingState = AudioProcessingState.buffering;
        break;
      case ProcessingState.ready:
        audioServiceProcessingState = AudioProcessingState.ready;
        break;
      case ProcessingState.completed:
        audioServiceProcessingState = AudioProcessingState.completed;
        break;
    }

    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: audioServiceProcessingState,
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    ));
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> skipToNext() async => onSkipNext?.call();

  @override
  Future<void> skipToPrevious() async => onSkipPrevious?.call();

  /// Internal access to player for our service
  AudioPlayer get player => _player;
}
