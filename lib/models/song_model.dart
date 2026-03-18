import 'package:vibetune/services/jiosaavn_api.dart';
import 'album_model.dart';

class SongModel {
  final String id;
  final String name;
  final String? year;
  final int? duration;
  final String? label;
  final String language;
  final bool hasLyrics;
  final String? albumId;
  final String? albumName;
  final String? albumUrl;
  final List<ArtistModel> primaryArtists;
  final List<ImageModel> images;
  final List<DownloadUrl> downloadUrls;
  final int? playCount;
  final String? localPath;
  final String source;

  SongModel({
    required this.id,
    required this.name,
    this.year,
    this.duration,
    this.label,
    required this.language,
    required this.hasLyrics,
    this.albumId,
    this.albumName,
    this.albumUrl,
    required this.primaryArtists,
    required this.images,
    required this.downloadUrls,
    this.playCount,
    this.localPath,
    this.source = 'jiosaavn',
  });

  String get artistNames =>
      primaryArtists.map((a) => a.name).join(', ');

  String get imageUrl {
    if (images.isEmpty) return '';
    final high = images.where((i) => i.quality == '500x500').toList();
    if (high.isNotEmpty) return high.first.url;
    return images.last.url;
  }

  String get thumbnailUrl {
    if (images.isEmpty) return '';
    // YouTube specific optimization
    if (source == 'youtube') {
      return imageUrl; // YouTube usually only has hq/mq so use the main one 
    }
    final low = images.where((i) => i.quality == '150x150').toList();
    if (low.isNotEmpty) return low.first.url;
    return images.first.url;
  }

  String get streamUrl {
    if (downloadUrls.isEmpty) return '';
    final high = downloadUrls.where((d) => d.quality == '320kbps').toList();
    if (high.isNotEmpty) return high.first.url;
    final mid = downloadUrls.where((d) => d.quality == '160kbps').toList();
    if (mid.isNotEmpty) return mid.first.url;
    return downloadUrls.last.url;
  }

  String get durationFormatted {
    if (duration == null) return '--:--';
    final mins = (duration! ~/ 60).toString().padLeft(2, '0');
    final secs = (duration! % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id'] ?? '',
      // ✅ cleanText yahan
      name: JioSaavnApi.cleanText(json['name'] ?? json['title'] ?? ''),
      year: json['year']?.toString(),
      duration: json['duration'] is int
          ? json['duration']
          : int.tryParse(json['duration']?.toString() ?? ''),
      // ✅ cleanText yahan
      label: json['label'] != null
          ? JioSaavnApi.cleanText(json['label'])
          : null,
      language: json['language'] ?? '',
      hasLyrics: json['hasLyrics'] == true ||
          json['hasLyrics'] == 'true' ||
          json['has_lyrics'] == true ||
          json['has_lyrics'] == 'true',
      albumId: json['album']?['id'],
      // ✅ cleanText yahan
      albumName: json['album']?['name'] != null
          ? JioSaavnApi.cleanText(json['album']['name'])
          : null,
      albumUrl: json['album']?['url'],
      primaryArtists: ((json['artists']?['primary'] ??
          json['primary_artists']) as List<dynamic>?)
          ?.map((a) => ArtistModel.fromJson(a))
          .toList() ??
          [],
      images: (json['image'] as List<dynamic>?)
          ?.map((i) => ImageModel.fromJson(i))
          .toList() ??
          [],
      downloadUrls: ((json['downloadUrl'] ?? json['download_url'])
      as List<dynamic>?)
          ?.map((d) => DownloadUrl.fromJson(d))
          .toList() ??
          [],
      playCount: json['playCount'] is int
          ? json['playCount']
          : int.tryParse(json['playCount']?.toString() ?? ''),
      localPath: json['localPath'],
      source: json['source'] ?? 'jiosaavn',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'year': year,
      'duration': duration,
      'label': label,
      'language': language,
      'hasLyrics': hasLyrics,
      'album': {
        'id': albumId,
        'name': albumName,
        'url': albumUrl,
      },
      'artists': {
        'primary': primaryArtists.map((a) => a.toJson()).toList(),
      },
      'image': images.map((i) => i.toJson()).toList(),
      'downloadUrl': downloadUrls.map((d) => d.toJson()).toList(),
      'playCount': playCount,
      'localPath': localPath,
      'source': source,
    };
  }
}

class ArtistModel {
  final String id;
  final String name;
  final String? role;
  final String? type;
  final List<ImageModel> images;
  final String? url;
  
  // High detail fields
  final int? followerCount;
  final String? bio;
  final List<SongModel>? topSongs;
  final List<AlbumModel>? topAlbums;

  ArtistModel({
    required this.id,
    required this.name,
    this.role,
    this.type,
    required this.images,
    this.url,
    this.followerCount,
    this.bio,
    this.topSongs,
    this.topAlbums,
  });

  String get imageUrl {
    if (images.isEmpty) return '';
    final high = images.where((i) => i.quality == '500x500').toList();
    if (high.isNotEmpty) return high.first.url;
    return images.last.url;
  }

  factory ArtistModel.fromJson(Map<String, dynamic> json) {
    return ArtistModel(
      id: json['id'] ?? '',
      // ✅ cleanText artist name mein bhi
      name: JioSaavnApi.cleanText(json['name'] ?? ''),
      role: json['role'],
      type: json['type'],
      images: (json['image'] as List<dynamic>?)
          ?.map((i) => ImageModel.fromJson(i))
          .toList() ??
          [],
      url: json['url'],
      followerCount: json['followerCount'] is int
          ? json['followerCount']
          : int.tryParse(json['followerCount']?.toString() ?? ''),
      bio: json['bio'] is List && (json['bio'] as List).isNotEmpty
          ? (json['bio'][0]['text'] ?? json['bio'][0]['title'])
          : null,
      topSongs: (json['topSongs'] as List<dynamic>?)
          ?.map((s) => SongModel.fromJson(s))
          .toList(),
      topAlbums: (json['topAlbums'] as List<dynamic>?)
          ?.map((a) => AlbumModel.fromJson(a))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'type': type,
      'image': images.map((i) => i.toJson()).toList(),
      'url': url,
    };
  }
}

class ImageModel {
  final String quality;
  final String url;

  ImageModel({required this.quality, required this.url});

  factory ImageModel.fromJson(Map<String, dynamic> json) {
    return ImageModel(
      quality: json['quality'] ?? '',
      url: json['url'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quality': quality,
      'url': url,
    };
  }
}

class DownloadUrl {
  final String quality;
  final String url;

  DownloadUrl({required this.quality, required this.url});

  factory DownloadUrl.fromJson(Map<String, dynamic> json) {
    return DownloadUrl(
      quality: json['quality'] ?? '',
      url: json['url'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quality': quality,
      'url': url,
    };
  }
}
