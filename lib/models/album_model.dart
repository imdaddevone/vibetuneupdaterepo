import 'song_model.dart';

class AlbumModel {
  final String id;
  final String name;
  final String? description;
  final int? year;
  final String? language;
  final int? songCount;
  final int? playCount;
  final String? url;
  final List<ImageModel> images;
  final List<ArtistModel> primaryArtists;
  final List<SongModel> songs;

  AlbumModel({
    required this.id,
    required this.name,
    this.description,
    this.year,
    this.language,
    this.songCount,
    this.playCount,
    this.url,
    required this.images,
    required this.primaryArtists,
    required this.songs,
  });

  String get imageUrl {
    if (images.isEmpty) return '';
    final high = images.where((i) => i.quality == '500x500').toList();
    if (high.isNotEmpty) return high.first.url;
    return images.last.url;
  }

  String get artistNames =>
      primaryArtists.map((a) => a.name).join(', ');

  factory AlbumModel.fromJson(Map<String, dynamic> json) {
    return AlbumModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      year: json['year'] is int
          ? json['year']
          : int.tryParse(json['year']?.toString() ?? ''),
      language: json['language'],
      songCount: json['songCount'] is int
          ? json['songCount']
          : int.tryParse(json['songCount']?.toString() ?? ''),
      playCount: json['playCount'] is int
          ? json['playCount']
          : int.tryParse(json['playCount']?.toString() ?? ''),
      url: json['url'],
      images: (json['image'] as List<dynamic>?)
              ?.map((i) => ImageModel.fromJson(i))
              .toList() ??
          [],
      primaryArtists: (json['artists']?['primary'] as List<dynamic>?)
              ?.map((a) => ArtistModel.fromJson(a))
              .toList() ??
          [],
      songs: (json['songs'] as List<dynamic>?)
              ?.map((s) => SongModel.fromJson(s))
              .toList() ??
          [],
    );
  }
}

class PlaylistModel {
  final String id;
  final String name;
  final String? description;
  final int? songCount;
  final int? playCount;
  final String? language;
  final String? url;
  final List<ImageModel> images;
  final List<SongModel> songs;

  PlaylistModel({
    required this.id,
    required this.name,
    this.description,
    this.songCount,
    this.playCount,
    this.language,
    this.url,
    required this.images,
    required this.songs,
  });

  String get imageUrl {
    if (images.isEmpty) return '';
    final high = images.where((i) => i.quality == '500x500').toList();
    if (high.isNotEmpty) return high.first.url;
    return images.last.url;
  }

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    return PlaylistModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      songCount: json['songCount'] is int
          ? json['songCount']
          : int.tryParse(json['songCount']?.toString() ?? ''),
      playCount: json['playCount'] is int
          ? json['playCount']
          : int.tryParse(json['playCount']?.toString() ?? ''),
      language: json['language'],
      url: json['url'],
      images: (json['image'] as List<dynamic>?)
              ?.map((i) => ImageModel.fromJson(i))
              .toList() ??
          [],
      songs: (json['songs'] as List<dynamic>?)
              ?.map((s) => SongModel.fromJson(s))
              .toList() ??
          [],
    );
  }
}
