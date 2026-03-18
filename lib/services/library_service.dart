import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/song_model.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'auth_service.dart';

class LibraryService extends ChangeNotifier {
  static const String _likedKey = 'liked_songs';
  static const String _recentKey = 'recent_songs';
  static const String _downloadedKey = 'downloaded_songs';
  
  static final LibraryService _instance = LibraryService._internal();
  factory LibraryService() => _instance;
  LibraryService._internal();

  List<SongModel> _likedSongs = [];
  List<SongModel> _recentSongs = [];
  List<SongModel> _downloadedSongs = [];
  bool _isSyncing = false;
  String? _lastSyncError;

  StreamSubscription<User?>? _authSubscription;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<SongModel> get likedSongs => _likedSongs;
  List<SongModel> get recentSongs => _recentSongs;
  List<SongModel> get downloadedSongs => _downloadedSongs;
  bool get isSyncing => _isSyncing;
  String? get lastSyncError => _lastSyncError;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load liked songs
    final likedStrList = prefs.getStringList(_likedKey) ?? [];
    _likedSongs = [];
    for (var s in likedStrList) {
      try {
        _likedSongs.add(SongModel.fromJson(json.decode(s)));
      } catch (e) {
        debugPrint('Error parsing liked song: $e');
      }
    }

    // Load recent songs
    final recentStrList = prefs.getStringList(_recentKey) ?? [];
    _recentSongs = [];
    for (var s in recentStrList) {
      try {
        _recentSongs.add(SongModel.fromJson(json.decode(s)));
      } catch (e) {
        debugPrint('Error parsing recent song: $e');
      }
    }

    // Load downloaded songs
    final downloadedStrList = prefs.getStringList(_downloadedKey) ?? [];
    _downloadedSongs = [];
    for (var s in downloadedStrList) {
      try {
        _downloadedSongs.add(SongModel.fromJson(json.decode(s)));
      } catch (e) {
        debugPrint('Error parsing downloaded song: $e');
      }
    }
        
    notifyListeners();

    // Check for existing user on first load
    final currentUser = AuthService().currentUser;
    if (currentUser != null) {
      _syncAll(currentUser.uid);
    }

    // Listen to Auth Changes to trigger cloud sync
    _authSubscription = AuthService().userStream.listen((user) {
      if (user != null) {
        _syncAll(user.uid);
      }
    });
  }

  Future<void> _syncAll(String uid) async {
    if (_isSyncing) return;
    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    debugPrint('LibraryService: Starting sync for user $uid');
    try {
      await Future.wait([
        _syncLikedSongsWithCloud(uid),
        _syncRecentSongsWithCloud(uid),
      ]);
      debugPrint('LibraryService: Sync completed successfully');
    } catch (e) {
      _lastSyncError = 'Sync failed: $e';
      debugPrint('LibraryService: Sync error: $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> forceSync() async {
    final user = AuthService().currentUser;
    if (user != null) {
      await _syncAll(user.uid);
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  // ─── LIKED SONGS ──────────────────────────────────────────
  
  bool isLiked(String songId) {
    return _likedSongs.any((s) => s.id == songId);
  }

  Future<void> toggleLike(SongModel song) async {
    if (isLiked(song.id)) {
      _likedSongs.removeWhere((s) => s.id == song.id);
    } else {
      _likedSongs.insert(0, song); // Add to top
    }
    await _saveLiked();
    notifyListeners();
  }
  
  Future<void> _saveLiked() async {
    final prefs = await SharedPreferences.getInstance();
    final strList = _likedSongs.map((s) => json.encode(s.toJson())).toList();
    await prefs.setStringList(_likedKey, strList);
    
    // Also save to top-level if user is logged in
    final user = AuthService().currentUser;
    if (user != null) {
      try {
        final collection = _firestore.collection('users').doc(user.uid).collection('liked_songs');
        // Clear old ones (optional mapping approach) or just update the doc
        // For simplicity, we can store them in a single document as an array, or push them as individual docs.
        // Using a single document to keep it simple and preserve exact order:
        await _firestore.collection('users').doc(user.uid).set({
          'liked_songs': _likedSongs.map((s) => s.toJson()).toList(),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error saving to Firestore: $e');
      }
    }
  }

  Future<void> _syncLikedSongsWithCloud(String uid) async {
    try {
      // Force fetch from server to bypass stale cache on new devices
      final doc = await _firestore.collection('users').doc(uid).get(const GetOptions(source: Source.server));
      
      if (doc.exists && doc.data() != null && doc.data()!.containsKey('liked_songs')) {
        // Cloud data exists. Merge or override.
        // For this implementation, we will merge local with cloud, favoring cloud if duplicate.
        final cloudSongsData = doc.data()!['liked_songs'] as List<dynamic>;
        debugPrint('LibraryService: Found ${cloudSongsData.length} liked songs in cloud');
        final cloudSongs = cloudSongsData.map((s) => SongModel.fromJson(s as Map<String, dynamic>)).toList();
        
        final localSongsMap = {for (var s in _likedSongs) s.id: s};
        for (var cs in cloudSongs) {
          localSongsMap[cs.id] = cs;
        }
        
        // Convert map back to list (newest first might require sorting, but map values are close)
        _likedSongs = localSongsMap.values.toList();
        
        // Notify UI
        notifyListeners();
        
        // Update both local storage and cloud to be fully synced
        await _saveLiked(); 
      } else if (_likedSongs.isNotEmpty) {
        // First time login, migrate local likes to cloud
        await _saveLiked();
      }
    } catch (e) {
      debugPrint('Error syncing with Firestore: $e');
    }
  }

  // ─── RECENT SONGS ─────────────────────────────────────────

  Future<void> addRecent(SongModel song) async {
    // Remove if already exists so it can be moved to the top
    _recentSongs.removeWhere((s) => s.id == song.id);
    
    // Add to top
    _recentSongs.insert(0, song);
    
    // Keep only last 20
    if (_recentSongs.length > 20) {
      _recentSongs = _recentSongs.take(20).toList();
    }
    
    await _saveRecents();
    notifyListeners();
  }

  Future<void> _saveRecents() async {
    final prefs = await SharedPreferences.getInstance();
    final strList = _recentSongs.map((s) => json.encode(s.toJson())).toList();
    await prefs.setStringList(_recentKey, strList);

    // Also save to cloud if user is logged in
    final user = AuthService().currentUser;
    if (user != null) {
      try {
        await _firestore.collection('users').doc(user.uid).set({
          'recent_songs': _recentSongs.map((s) => s.toJson()).toList(),
          'history_updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error saving recents to Firestore: $e');
      }
    }
  }

  Future<void> _syncRecentSongsWithCloud(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get(const GetOptions(source: Source.server));
      if (doc.exists && doc.data() != null && doc.data()!.containsKey('recent_songs')) {
        final cloudRecentsData = doc.data()!['recent_songs'] as List<dynamic>;
        debugPrint('LibraryService: Found ${cloudRecentsData.length} recent songs in cloud');
        
        final cloudRecents = cloudRecentsData.map((s) => SongModel.fromJson(s as Map<String, dynamic>)).toList();
        
        // Order: Local (most recent) followed by Cloud (historical)
        final merged = [..._recentSongs];
        final localIds = _recentSongs.map((s) => s.id).toSet();
        for (var cs in cloudRecents) {
          if (!localIds.contains(cs.id)) {
            merged.add(cs);
          }
        }
        
        _recentSongs = merged;
        // Keep only last 20
        if (_recentSongs.length > 20) {
          _recentSongs = _recentSongs.take(20).toList();
        }
        
        notifyListeners();
        await _saveRecents(); 
      } else if (_recentSongs.isNotEmpty) {
        await _saveRecents();
      }
    } catch (e) {
      debugPrint('Error syncing recents with Firestore: $e');
    }
  }

  // ─── DOWNLOADED SONGS ─────────────────────────────────────

  bool isDownloaded(String songId) {
    return _downloadedSongs.any((s) => s.id == songId);
  }

  Future<void> addDownloadedSong(SongModel song) async {
    if (!isDownloaded(song.id)) {
      _downloadedSongs.insert(0, song);
      await _saveDownloaded();
      notifyListeners();
    }
  }

  Future<void> removeDownloadedSong(String songId) async {
    // Also try to delete the physical file if it exists
    final song = _downloadedSongs.firstWhere((s) => s.id == songId);
    if (song.localPath != null) {
      try {
        final file = File(song.localPath!);
        if (await file.exists()) {
          await file.delete();
          debugPrint('Deleted downloaded file: ${song.localPath}');
        }
      } catch (e) {
        debugPrint('Error deleting file: $e');
      }
    }

    _downloadedSongs.removeWhere((s) => s.id == songId);
    await _saveDownloaded();
    notifyListeners();
  }

  Future<void> _saveDownloaded() async {
    final prefs = await SharedPreferences.getInstance();
    final strList = _downloadedSongs.map((s) => json.encode(s.toJson())).toList();
    await prefs.setStringList(_downloadedKey, strList);
  }
}
