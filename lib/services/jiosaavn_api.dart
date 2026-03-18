import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/song_model.dart';
import '../models/album_model.dart';

class JioSaavnApi {
  static const String _baseUrl = 'https://jiosaavn-api-atjc.onrender.com/api';
  static const String _directBaseUrl = 'https://www.jiosaavn.com/api.php';

  // ─── CLEAN TEXT ───────────────────────────────────────────
  static String cleanText(String text) {
    return text
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&#039;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&apos;', "'")
        .replaceAll('&#x27;', "'")
        .replaceAll('&#x2F;', '/');
  }

  // ─── SEARCH ───────────────────────────────────────────────

  static Future<List<SongModel>> searchSongs(String query,
      {int page = 0, int limit = 20}) async {
    // Try direct JioSaavn API first (matches official app results)
    try {
      final results = await _searchSongsDirect(query, page: page, limit: limit);
      if (results.isNotEmpty) return results;
    } catch (e) {
      debugPrint('Direct API failed, falling back: $e');
    }
    // Fallback to third-party API
    try {
      final url = Uri.parse(
          '$_baseUrl/search/songs?query=${Uri.encodeComponent(query)}&page=$page&limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final results = data['data']['results'] as List<dynamic>;
          return results.map((s) => SongModel.fromJson(s)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error searching songs (fallback): $e');
    }
    return [];
  }

  /// Search songs using JioSaavn's direct internal API for accurate results.
  static Future<List<SongModel>> _searchSongsDirect(String query,
      {int page = 0, int limit = 20}) async {
    // Direct API uses 1-based pages
    final apiPage = page + 1;
    final url = Uri.parse(
        '$_directBaseUrl?__call=search.getResults&_format=json&_marker=0'
        '&api_version=4&ctx=web6dot0&n=$limit&p=$apiPage'
        '&q=${Uri.encodeComponent(query)}');
    final response = await http.get(url);
    if (response.statusCode != 200) return [];

    final data = json.decode(response.body);
    final results = data['results'] as List<dynamic>? ?? [];

    return results.map((song) {
      final moreInfo = song['more_info'] as Map<String, dynamic>? ?? {};
      final artistMap = moreInfo['artistMap'] as Map<String, dynamic>? ?? {};
      final primaryArtists =
          artistMap['primary_artists'] as List<dynamic>? ?? [];

      // Build image list from the single image URL with quality variants
      final imageBase = (song['image'] ?? '').toString();
      final images = <Map<String, String>>[];
      if (imageBase.isNotEmpty) {
        images.add({
          'quality': '150x150',
          'url': imageBase.replaceAll('150x150', '150x150'),
        });
        images.add({
          'quality': '500x500',
          'url': imageBase.replaceAll('150x150', '500x500'),
        });
      }

      // Build a normalized JSON map that SongModel.fromJson understands
      final normalized = <String, dynamic>{
        'id': song['id'] ?? '',
        'name': cleanText(song['title'] ?? ''),
        'year': song['year']?.toString(),
        'duration': int.tryParse(moreInfo['duration']?.toString() ?? ''),
        'label': moreInfo['label'],
        'language': song['language'] ?? '',
        'hasLyrics': moreInfo['has_lyrics'] == 'true' ||
            moreInfo['has_lyrics'] == true,
        'album': {
          'id': moreInfo['album_id']?.toString(),
          'name': cleanText(moreInfo['album'] ?? ''),
          'url': moreInfo['album_url'],
        },
        'artists': {
          'primary': primaryArtists
              .map((a) => {
                    'id': a['id'] ?? '',
                    'name': cleanText(a['name'] ?? ''),
                    'role': a['role'] ?? 'primary_artists',
                    'type': a['type'] ?? 'artist',
                    'image': _buildArtistImageList(a['image']),
                    'url': a['perma_url'],
                  })
              .toList(),
        },
        'image': images,
        'downloadUrl': <Map<String, String>>[], // no stream URLs from search
        'playCount': int.tryParse(song['play_count']?.toString() ?? ''),
        'source': 'jiosaavn',
      };

      return SongModel.fromJson(normalized);
    }).toList();
  }

  /// Build image list from a single image URL with multiple quality variants.
  static List<Map<String, String>> _buildImageList(dynamic imageUrl) {
    if (imageUrl == null || imageUrl.toString().isEmpty) return [];
    String url = imageUrl.toString();

    // Standard JioSaavn image size patterns to upgrade
    final patterns = {
      '50x50': '500x500',
      '150x150': '500x500',
      '_50.jpg': '_500.jpg',
      '_150.jpg': '_500.jpg',
    };
    
    String highResUrl = url;
    patterns.forEach((oldP, newP) {
      if (url.contains(oldP)) {
        highResUrl = url.replaceAll(oldP, newP);
      }
    });

    return [
      {'quality': '150x150', 'url': url},
      {'quality': '500x500', 'url': highResUrl},
    ];
  }

  /// Build image list for an artist from a single image URL.
  /// Artist images sometimes have different naming conventions.
  static List<Map<String, String>> _buildArtistImageList(dynamic imageUrl) {
    return _buildImageList(imageUrl);
  }

  static Future<List<AlbumModel>> searchAlbums(String query,
      {int page = 0, int limit = 10}) async {
    // Try direct JioSaavn API first
    try {
      final results = await _searchAlbumsDirect(query, page: page, limit: limit);
      if (results.isNotEmpty) return results;
    } catch (e) {
      debugPrint('Direct Album API failed, falling back: $e');
    }
    // Fallback to third-party API
    try {
      final url = Uri.parse(
          '$_baseUrl/search/albums?query=${Uri.encodeComponent(query)}&page=$page&limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final results = data['data']['results'] as List<dynamic>;
          return results.map((a) => AlbumModel.fromJson(a)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error searching albums (fallback): $e');
    }
    return [];
  }

  /// Search albums using JioSaavn's direct internal API.
  static Future<List<AlbumModel>> _searchAlbumsDirect(String query,
      {int page = 0, int limit = 10}) async {
    final apiPage = page + 1;
    final url = Uri.parse(
        '$_directBaseUrl?__call=search.getAlbumResults&_format=json&_marker=0'
        '&api_version=4&ctx=web6dot0&n=$limit&p=$apiPage'
        '&q=${Uri.encodeComponent(query)}');
    final response = await http.get(url);
    if (response.statusCode != 200) return [];

    final data = json.decode(response.body);
    final results = data['results'] as List<dynamic>? ?? [];

    return results.map((album) {
      final moreInfo = album['more_info'] as Map<String, dynamic>? ?? {};
      final artistMap = moreInfo['artistMap'] as Map<String, dynamic>? ?? {};
      final primaryArtists =
          artistMap['primary_artists'] as List<dynamic>? ?? [];

      return AlbumModel(
        id: album['id'] ?? '',
        name: cleanText(album['title'] ?? ''),
        year: int.tryParse(album['year']?.toString() ?? ''),
        language: album['language'],
        songCount: int.tryParse(moreInfo['song_count']?.toString() ?? ''),
        url: album['perma_url'],
        images: _buildImageList(album['image'])
            .map((m) => ImageModel.fromJson(m))
            .toList(),
        primaryArtists: primaryArtists
            .map((a) => ArtistModel(
                  id: a['id'] ?? '',
                  name: cleanText(a['name'] ?? ''),
                  images: _buildArtistImageList(a['image'])
                      .map((m) => ImageModel.fromJson(m))
                      .toList(),
                  url: a['perma_url'],
                ))
            .toList(),
        songs: [], // detailed songs come from album details lookup
      );
    }).toList();
  }

  static Future<Map<String, dynamic>?> globalSearch(String query) async {
    try {
      final url = Uri.parse(
          '$_baseUrl/search?query=${Uri.encodeComponent(query)}');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      debugPrint('Error in global search: $e');
    }
    return null;
  }

  // ─── SONGS ────────────────────────────────────────────────

  static Future<SongModel?> getSongById(String id) async {
    try {
      final url = Uri.parse('$_baseUrl/songs/$id');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final songs = data['data'] as List<dynamic>;
          if (songs.isNotEmpty) {
            return SongModel.fromJson(songs.first);
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting song: $e');
    }
    return null;
  }

  static Future<List<SongModel>> getSongSuggestions(String songId,
      {int limit = 10}) async {
    try {
      final url =
      Uri.parse('$_baseUrl/songs/$songId/suggestions?limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final results = data['data'] as List<dynamic>;
          return results.map((s) => SongModel.fromJson(s)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error getting suggestions: $e');
    }
    return [];
  }

  static Future<String?> getLyrics(String songId) async {
    try {
      final url = Uri.parse('$_baseUrl/songs/$songId/lyrics');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['data']['lyrics'];
        }
      }
    } catch (e) {
      debugPrint('Error getting lyrics: $e');
    }
    return null;
  }

  // ─── ALBUMS ───────────────────────────────────────────────

  static Future<AlbumModel?> getAlbumById(String id) async {
    try {
      final url = Uri.parse('$_baseUrl/albums?id=$id');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return AlbumModel.fromJson(data['data']);
        }
      }
    } catch (e) {
      debugPrint('Error getting album: $e');
    }
    return null;
  }

  // ─── PLAYLISTS ────────────────────────────────────────────

  static Future<PlaylistModel?> getPlaylistById(String id,
      {int page = 0, int limit = 50}) async {
    try {
      final url =
      Uri.parse('$_baseUrl/playlists?id=$id&page=$page&limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return PlaylistModel.fromJson(data['data']);
        }
      }
    } catch (e) {
      debugPrint('Error getting playlist: $e');
    }
    return null;
  }

  // ─── TRENDING ─────────────────────────────────────────────

  static Future<List<SongModel>> getTrendingSongs() async {
    final queries = ['trending', 'top hits', 'latest bollywood'];
    final List<SongModel> allSongs = [];

    for (final query in queries) {
      final songs = await searchSongs(query, limit: 10);
      allSongs.addAll(songs);
      if (allSongs.length >= 20) break;
    }

    final seen = <String>{};
    return allSongs.where((s) => seen.add(s.id)).toList();
  }

  static Future<List<PlaylistModel>> searchPlaylists(
      String query,
      {int page = 0, int limit = 10}) async {
    // Try direct JioSaavn API first
    try {
      final results = await _searchPlaylistsDirect(query, page: page, limit: limit);
      if (results.isNotEmpty) return results;
    } catch (e) {
      debugPrint('Direct Playlist API failed, falling back: $e');
    }
    // Fallback to third-party API
    try {
      final url = Uri.parse(
          '$_baseUrl/search/playlists?query=${Uri.encodeComponent(query)}&page=$page&limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final results = data['data']['results'] as List<dynamic>;
          return results.map((p) => PlaylistModel.fromJson(p)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error searching playlists (fallback): $e');
    }
    return [];
  }

  /// Search playlists using JioSaavn's direct internal API.
  static Future<List<PlaylistModel>> _searchPlaylistsDirect(String query,
      {int page = 0, int limit = 10}) async {
    final apiPage = page + 1;
    final url = Uri.parse(
        '$_directBaseUrl?__call=search.getPlaylistResults&_format=json&_marker=0'
        '&api_version=4&ctx=web6dot0&n=$limit&p=$apiPage'
        '&q=${Uri.encodeComponent(query)}');
    final response = await http.get(url);
    if (response.statusCode != 200) return [];

    final data = json.decode(response.body);
    final results = data['results'] as List<dynamic>? ?? [];

    return results.map((playlist) {
      final moreInfo = playlist['more_info'] as Map<String, dynamic>? ?? {};
      return PlaylistModel(
        id: playlist['id'] ?? '',
        name: cleanText(playlist['title'] ?? ''),
        songCount: int.tryParse(moreInfo['song_count']?.toString() ?? ''),
        language: moreInfo['language'],
        url: playlist['perma_url'],
        images: _buildImageList(playlist['image'])
            .map((m) => ImageModel.fromJson(m))
            .toList(),
        songs: [], // detailed songs come from playlist details lookup
      );
    }).toList();
  }

  // ─── ARTISTS ─────────────────────────────────────────────

  static Future<List<ArtistModel>> searchArtists(
      String query,
      {int page = 0, int limit = 10}) async {
    // Try direct JioSaavn API first
    try {
      final results = await _searchArtistsDirect(query, page: page, limit: limit);
      if (results.isNotEmpty) return results;
    } catch (e) {
      debugPrint('Direct Artist API failed, falling back: $e');
    }
    // Fallback to third-party API
    try {
      final url = Uri.parse(
          '$_baseUrl/search/artists?query=${Uri.encodeComponent(query)}&page=$page&limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final results = data['data']['results'] as List<dynamic>;
          return results.map((a) => ArtistModel.fromJson(a)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error searching artists (fallback): $e');
    }
    return [];
  }

  /// Search artists using JioSaavn's direct internal API.
  static Future<List<ArtistModel>> _searchArtistsDirect(String query,
      {int page = 0, int limit = 10}) async {
    final apiPage = page + 1;
    final url = Uri.parse(
        '$_directBaseUrl?__call=search.getArtistResults&_format=json&_marker=0'
        '&api_version=4&ctx=web6dot0&n=$limit&p=$apiPage'
        '&q=${Uri.encodeComponent(query)}');
    final response = await http.get(url);
    if (response.statusCode != 200) return [];

    final data = json.decode(response.body);
    final results = data['results'] as List<dynamic>? ?? [];

    return results.map((artist) {
      return ArtistModel(
        id: artist['id']?.toString() ?? '',
        name: cleanText(artist['name'] ?? artist['title'] ?? ''),
        role: artist['role'],
        type: artist['type'] ?? 'artist',
        images: _buildArtistImageList(artist['image'])
            .map((m) => ImageModel.fromJson(m))
            .toList(),
        url: artist['perma_url'],
      );
    }).toList();
  }

  static Future<ArtistModel?> getArtistById(String id) async {
    try {
      final url = Uri.parse('$_baseUrl/artists?id=$id');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return ArtistModel.fromJson(data['data']);
        }
      }
    } catch (e) {
      debugPrint('Error getting artist details: $e');
    }
    return null;
  }

  static Future<List<SongModel>> getArtistSongs(String id, {int page = 0, int limit = 10}) async {
    try {
      final url = Uri.parse('$_baseUrl/artists/$id/songs?page=$page&limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          // The API returns songs under 'songs', not 'results'
          final songs = data['data']['songs'] as List<dynamic>? 
              ?? data['data']['results'] as List<dynamic>? 
              ?? [];
          return songs.map((s) => SongModel.fromJson(s)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error getting artist songs: $e');
    }
    return [];
  }

  static Future<List<AlbumModel>> getArtistAlbums(String id, {int page = 0, int limit = 10}) async {
    try {
      final url = Uri.parse('$_baseUrl/artists/$id/albums?page=$page&limit=$limit');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          // The API may return albums under 'albums' instead of 'results'
          final albums = data['data']['albums'] as List<dynamic>? 
              ?? data['data']['results'] as List<dynamic>? 
              ?? [];
          return albums.map((a) => AlbumModel.fromJson(a)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error getting artist albums: $e');
    }
    return [];
  }
}