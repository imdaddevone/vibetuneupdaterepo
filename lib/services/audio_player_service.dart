import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import '../models/song_model.dart';
import 'jiosaavn_api.dart';
import 'library_service.dart';
import 'music_handler.dart';

enum PlaybackRepeatMode { off, all, one }

class AudioPlayerService extends ChangeNotifier {
  final MusicAudioHandler _handler;
  AudioPlayer get _player => _handler.player;

  List<SongModel> _originalQueue = [];
  List<SongModel> _queue = [];
  int _currentIndex = -1;
  bool _isPlaying = false;
  bool _isFetchingStream = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  bool _isShuffle = false;
  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.off;

  // ─── Getters ──────────────────────────────────────────────
  AudioPlayer get player => _player;
  List<SongModel> get queue => _queue;
  int get currentIndex => _currentIndex;
  bool get isPlaying => _isPlaying;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get isLoading => 
      _isFetchingStream ||
      _player.processingState == ProcessingState.loading || 
      _player.processingState == ProcessingState.buffering;
  bool get isShuffle => _isShuffle;
  PlaybackRepeatMode get repeatMode => _repeatMode;

  SongModel? get currentSong {
    if (_currentIndex >= 0 && _currentIndex < _queue.length) {
      return _queue[_currentIndex];
    }
    return null;
  }

  bool get hasPrevious => _currentIndex > 0;
  bool get hasNext => _currentIndex < _queue.length - 1;

  AudioPlayerService(this._handler) {
    _handler.onSkipNext = skipNext;
    _handler.onSkipPrevious = skipPrevious;
    _initListeners();
  }

  // ─── Streams ─────────────────────────────────────────────
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  void _initListeners() {
    _player.positionStream.listen((pos) {
      _position = pos;
    });

    _player.durationStream.listen((dur) {
      _duration = dur ?? Duration.zero;
    });

    _player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      
      final processingState = state.processingState;
      if (processingState == ProcessingState.completed) {
        if (_repeatMode == PlaybackRepeatMode.one) {
          _player.seek(Duration.zero);
          _player.play();
        } else if (hasNext) {
          skipNext();
        } else if (_repeatMode == PlaybackRepeatMode.all) {
          _currentIndex = 0;
          _loadAndPlay();
        } else {
          _isPlaying = false;
          _player.seek(Duration.zero);
          _player.pause();
        }
      }
      notifyListeners();
    });
  }

  // ─── Play a single song ───────────────────────────────────
  Future<void> playSong(SongModel song) async {
    _originalQueue = [song];
    _queue = [song];
    _currentIndex = 0;
    _isShuffle = false; // Reset shuffle for single play
    await _loadAndPlay();
  }

  // ─── Play a list of songs starting from index ─────────────
  Future<void> playAll(List<SongModel> songs, {int startIndex = 0}) async {
    if (songs.isEmpty) return;
    _originalQueue = List.from(songs);
    _queue = List.from(songs);
    _currentIndex = startIndex.clamp(0, songs.length - 1);
    
    if (_isShuffle) {
      _shuffleQueueKeepingCurrent();
    }
    
    await _loadAndPlay();
  }

  // ─── Add song to queue ────────────────────────────────────
  void addToQueue(SongModel song) {
    _originalQueue.add(song);
    _queue.add(song);
    notifyListeners();
  }

  // ─── Core play logic ──────────────────────────────────────
  Future<void> _loadAndPlay() async {
    final song = currentSong;
    if (song == null) return;

    // Instantly notify listeners so the UI displays the song and loading indicator
    _isFetchingStream = true;
    notifyListeners();

    try {
      // Save to recently played
      LibraryService().addRecent(song);

      // Update system metadata
      _handler.mediaItem.add(MediaItem(
        id: song.id,
        album: song.albumName,
        title: song.name,
        artUri: Uri.parse(song.imageUrl),
        artist: song.artistNames,
        duration: song.duration != null ? Duration(seconds: song.duration!) : null,
      ));

      // Play local file if available
      final isDownloaded = LibraryService().isDownloaded(song.id);
      if (isDownloaded) {
        final downloadedSong = LibraryService().downloadedSongs.firstWhere((s) => s.id == song.id);
        if (downloadedSong.localPath != null) {
          final file = File(downloadedSong.localPath!);
          if (await file.exists()) {
            _isFetchingStream = false;
            await _player.setFilePath(downloadedSong.localPath!);
            await _player.play();
            return;
          } else {
            LibraryService().removeDownloadedSong(song.id);
          }
        }
      }

      // JioSaavn: Search results from direct API don't have stream URLs.
      // We need to fetch full details if missing.
      String url = song.streamUrl;
      if (url.isEmpty && song.source == 'jiosaavn') {
        final fullSong = await JioSaavnApi.getSongById(song.id);
        if (fullSong != null) {
          url = fullSong.streamUrl;
          // Update the song in the queue with full details (for future plays/metadata)
          _queue[_currentIndex] = fullSong;
        }
      }

      _isFetchingStream = false;
        
      if (url.isEmpty) {
        debugPrint('No stream URL for: ${song.name}');
        notifyListeners();
        return;
      }
        
      await _player.setAudioSource(AudioSource.uri(Uri.parse(url)));
      await _player.play();
      
    } catch (e) {
      _isFetchingStream = false;
      debugPrint('Error playing song (just_audio): $e');
      debugPrint('Source: ${song.source}, ID: ${song.id}');
      notifyListeners();
    }
  }

  // ─── Controls ─────────────────────────────────────────────
  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> skipNext() async {
    if (hasNext) {
      _currentIndex++;
      await _loadAndPlay();
    } else if (_repeatMode == PlaybackRepeatMode.all) {
      _currentIndex = 0;
      await _loadAndPlay();
    }
  }

  Future<void> skipPrevious() async {
    // If more than 3 seconds in, or no previous song, restart current song
    if (_position.inSeconds > 3 || !hasPrevious) {
      await _player.seek(Duration.zero);
      if (!_isPlaying) await _player.play();
      return;
    }
    
    if (hasPrevious) {
      _currentIndex--;
      await _loadAndPlay();
    }
  }

  Future<void> seekTo(Duration position) async {
    await _player.seek(position);
  }

  Future<void> seekToPercent(double percent) async {
    final newPos = Duration(
        milliseconds: (_duration.inMilliseconds * percent).round());
    await _player.seek(newPos);
  }

  // ─── Shuffle & Repeat ─────────────────────────────────────
  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    
    if (_isShuffle) {
      _shuffleQueueKeepingCurrent();
    } else {
      // Restore original queue but keep current song playing
      final current = currentSong;
      _queue = List.from(_originalQueue);
      if (current != null) {
        _currentIndex = _queue.indexWhere((s) => s.id == current.id);
        if (_currentIndex == -1) {
           // Fallback if not found (shouldn't happen)
           _currentIndex = 0;
           _queue.insert(0, current); 
        }
      }
    }
    notifyListeners();
  }

  void _shuffleQueueKeepingCurrent() {
    if (_queue.isEmpty) return;
    final current = currentSong;
    
    final remainingSongs = List<SongModel>.from(_queue);
    
    if (current != null) {
      remainingSongs.removeWhere((s) => s.id == current.id);
    }
    
    remainingSongs.shuffle(Random());
    
    _queue = [];
    if (current != null) {
      _queue.add(current);
    }
    _queue.addAll(remainingSongs);
    _currentIndex = 0;
  }

  void toggleRepeatMode() {
    switch (_repeatMode) {
      case PlaybackRepeatMode.off:
        _repeatMode = PlaybackRepeatMode.all;
        break;
      case PlaybackRepeatMode.all:
        _repeatMode = PlaybackRepeatMode.one;
        break;
      case PlaybackRepeatMode.one:
        _repeatMode = PlaybackRepeatMode.off;
        break;
    }
    notifyListeners();
  }

  // ─── Cleanup ──────────────────────────────────────────────
  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
