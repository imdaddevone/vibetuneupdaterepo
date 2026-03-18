import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/song_model.dart';
import 'library_service.dart';

class DownloadService extends ChangeNotifier {
  static final DownloadService _instance = DownloadService._internal();
  factory DownloadService() => _instance;
  DownloadService._internal();

  /// Map of songId -> progress (0.0 to 1.0)
  final Map<String, double> _downloadProgress = {};

  bool isDownloading(String songId) {
    return _downloadProgress.containsKey(songId);
  }

  double? getProgress(String songId) {
    return _downloadProgress[songId];
  }

  Future<bool> _requestPermission() async {
    if (Platform.isAndroid) {
      // First try standard storage permission
      final status = await Permission.storage.request();
      if (status.isGranted) return true;
      
      // If denied, maybe it's Android 13+ or requires manage storage
      final manageStatus = await Permission.manageExternalStorage.request();
      if (manageStatus.isGranted) return true;
      
      // On Android 13+ (API 33+), audio permission is used instead for media
      final audioStatus = await Permission.audio.request();
      if (audioStatus.isGranted) return true;

      return false;
    }
    return true; // iOS handles sandbox permissions automatically
  }

  Future<void> downloadSong(SongModel song, {Function(double)? onProgress, VoidCallback? onComplete, Function(String)? onError}) async {
    if (LibraryService().isDownloaded(song.id)) {
      _safeInvoke(() => onError?.call('Song is already downloaded.'));
      return;
    }
    
    if (isDownloading(song.id)) {
      _safeInvoke(() => onError?.call('Song is currently downloading.'));
      return;
    }

    final url = song.streamUrl;
    if (url.isEmpty) {
      _safeInvoke(() => onError?.call('No stream URL available.'));
      return;
    }

    // Request permissions before starting
    final hasPermission = await _requestPermission();
    if (!hasPermission) {
      _safeInvoke(() => onError?.call('Storage permission denied.'));
      return;
    }

    _downloadProgress[song.id] = 0.0;
    _safeInvoke(() => onProgress?.call(0.0));
    notifyListeners();

    IOSink? sink;
    try {
      Directory? dir;
      if (Platform.isAndroid) {
        dir = Directory('/storage/emulated/0/Download/VibeTune');
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      final safeName = song.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '${dir.path}/$safeName.m4a';
      final file = File(filePath);

      final client = http.Client();
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode != 200) {
        throw Exception('Server returned status code ${response.statusCode}');
      }

      final contentLength = response.contentLength ?? 0;
      int bytesDownloaded = 0;

      sink = file.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        bytesDownloaded += chunk.length;
        
        if (contentLength > 0) {
          final progress = bytesDownloaded / contentLength;
          _downloadProgress[song.id] = progress;
          _safeInvoke(() => onProgress?.call(progress));
          notifyListeners();
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      // Download complete, update song model and library
      final downloadedSong = SongModel(
        id: song.id,
        name: song.name,
        year: song.year,
        duration: song.duration,
        label: song.label,
        language: song.language,
        hasLyrics: song.hasLyrics,
        albumId: song.albumId,
        albumName: song.albumName,
        albumUrl: song.albumUrl,
        primaryArtists: song.primaryArtists,
        images: song.images,
        downloadUrls: song.downloadUrls,
        playCount: song.playCount,
        localPath: filePath,
        source: song.source,
      );

      await LibraryService().addDownloadedSong(downloadedSong);
      _safeInvoke(() => onComplete?.call());
      
    } catch (e) {
      debugPrint('Error downloading song: $e');
      _safeInvoke(() => onError?.call(e.toString()));
    } finally {
      await sink?.close();
      _downloadProgress.remove(song.id);
      notifyListeners();
    }
  }

  /// Safely invoke a callback to prevent it from crashing the download service 
  /// if the widget providing the callback is disposed.
  void _safeInvoke(VoidCallback callback) {
    try {
      callback();
    } catch (e) {
      debugPrint('DownloadService: Suppressed callback error (likely disposed widget): $e');
    }
  }
}
