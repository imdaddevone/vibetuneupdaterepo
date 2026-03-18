import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/song_model.dart';
import '../models/album_model.dart';
import '../services/jiosaavn_api.dart';
import '../services/audio_player_service.dart';
import '../widgets/song_tile.dart';
import '../widgets/mini_player.dart';
import 'album_detail_screen.dart';

class ArtistDetailScreen extends StatefulWidget {
  final String artistId;
  final AudioPlayerService playerService;

  const ArtistDetailScreen({
    super.key,
    required this.artistId,
    required this.playerService,
  });

  @override
  State<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends State<ArtistDetailScreen> {
  ArtistModel? _artist;
  List<SongModel> _topSongs = [];
  List<SongModel> _allSongs = [];
  List<AlbumModel> _topAlbums = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArtistDetails();
  }

  Future<void> _loadArtistDetails() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        JioSaavnApi.getArtistById(widget.artistId),
        // The API hard-caps at 10 items despite limits, so we batch 5 pages concurrently
        JioSaavnApi.getArtistSongs(widget.artistId, page: 0, limit: 10), 
        JioSaavnApi.getArtistSongs(widget.artistId, page: 1, limit: 10),
        JioSaavnApi.getArtistSongs(widget.artistId, page: 2, limit: 10),
        JioSaavnApi.getArtistSongs(widget.artistId, page: 3, limit: 10),
        JioSaavnApi.getArtistSongs(widget.artistId, page: 4, limit: 10),
        JioSaavnApi.getArtistAlbums(widget.artistId, limit: 10),
      ]);

      if (mounted) {
        setState(() {
          _artist = results[0] as ArtistModel?;
          
          List<SongModel> allFetchedSongs = [];
          for (int i = 1; i <= 5; i++) {
            allFetchedSongs.addAll(results[i] as List<SongModel>? ?? []);
          }
          
          // Filter out duplicates in case the API paging is weird
          final seenIds = <String>{};
          allFetchedSongs = allFetchedSongs.where((song) => seenIds.add(song.id)).toList();

          _topAlbums = results[6] as List<AlbumModel>? ?? [];
          
          _allSongs = allFetchedSongs;
          _topSongs = allFetchedSongs.take(20).toList(); // First 20 as top songs
          
          // Fallback if topSongs/albums came inside the artist model directly
          if (_artist != null) {
            if (_topSongs.isEmpty && _artist!.topSongs != null) {
              _topSongs = _artist!.topSongs!.take(20).toList();
              if (_allSongs.isEmpty) _allSongs = _artist!.topSongs!;
            }
            if (_topAlbums.isEmpty && _artist!.topAlbums != null) {
              _topAlbums = _artist!.topAlbums!;
            }
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading artist details: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatFollowers(int? count) {
    if (count == null || count == 0) return '';
    if (count >= 10000000) {
      return '${(count / 10000000).toStringAsFixed(2)} crore monthly audience';
    } else if (count >= 100000) {
      return '${(count / 100000).toStringAsFixed(2)} lakh monthly audience';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K monthly audience';
    }
    return '$count monthly audience';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF030303),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (_artist == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF030303),
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Center(
          child: Text('Failed to load artist details', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF030303),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Hero Image Header
              SliverAppBar(
                expandedHeight: 350.0,
                floating: false,
                pinned: true,
                backgroundColor: const Color(0xFF030303),
                elevation: 0,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.share, color: Colors.white),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.search, color: Colors.white),
                    onPressed: () {},
                  ),
                  const SizedBox(width: 8),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                       Container(
                        color: const Color(0xFF1E1E1E),
                        child: CachedNetworkImage(
                          imageUrl: _artist!.imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(color: const Color(0xFF1E1E1E)),
                          errorWidget: (context, url, err) => Container(color: const Color(0xFF1E1E1E)),
                        ),
                      ),
                      // Gradient shadow for smooth text blending at the bottom
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withAlpha(50), 
                              Colors.transparent, 
                              const Color(0xFF030303),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Artist Title and Subtitle Info
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _artist!.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (_artist!.followerCount != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _formatFollowers(_artist!.followerCount),
                          style: TextStyle(
                            color: Colors.white.withAlpha(180),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      
                      // Action Buttons (Subscribe, Radio, Play)
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Text(
                              'Subscribe',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.podcasts, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              if (_topSongs.isNotEmpty) {
                                widget.playerService.playAll(_topSongs, startIndex: 0);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.play_arrow, color: Colors.black, size: 28),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Top Songs Header
              if (_topSongs.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Top songs',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            widget.playerService.playAll(_topSongs, startIndex: 0);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.white.withAlpha(50)),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              'Play all',
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Top Songs List
              if (_topSongs.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 300, 
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: (_topSongs.length / 4).ceil(),
                      itemBuilder: (context, colIndex) {
                        final startIndex = colIndex * 4;
                        final endIndex = (startIndex + 4 > _topSongs.length) 
                            ? _topSongs.length 
                            : startIndex + 4;
                        final columnSongs = _topSongs.sublist(startIndex, endIndex);

                        return Container(
                          width: MediaQuery.of(context).size.width * 0.88,
                          margin: const EdgeInsets.only(right: 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: columnSongs.asMap().entries.map((entry) {
                              int j = entry.key;
                              var song = entry.value;
                              int actualIndex = startIndex + j;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: SongTile(
                                  song: song,
                                  playerService: widget.playerService,
                                  onTap: () {
                                    widget.playerService.playAll(
                                      _topSongs,
                                      startIndex: actualIndex,
                                    );
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ),
                ),

              // Albums Section Header
              if (_topAlbums.isNotEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 32, 16, 12),
                    child: Text(
                      'Albums',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

              // Albums List
              if (_topAlbums.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _topAlbums.length,
                      itemBuilder: (context, index) {
                        final album = _topAlbums[index];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AlbumDetailScreen(
                                  albumId: album.id,
                                  playerService: widget.playerService,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            width: 140,
                            margin: const EdgeInsets.only(right: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: album.imageUrl,
                                    width: 140,
                                    height: 140,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(
                                      color: const Color(0xFF1E1E1E),
                                      child: const Icon(Icons.album, color: Colors.grey),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      color: const Color(0xFF1E1E1E),
                                      child: const Icon(Icons.album, color: Colors.grey),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  album.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (album.year != null)
                                  Text(
                                    album.year.toString(),
                                    style: TextStyle(
                                      color: Colors.white.withAlpha(150),
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

              // All Songs Section Header
              if (_allSongs.isNotEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 32, 16, 12),
                    child: Text(
                      'All songs',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

              // All Songs List (5-song vertical stack per horizontal page)
              if (_allSongs.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 380, // Approximate height for 5 songs stacked
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: (_allSongs.length / 5).ceil(),
                      itemBuilder: (context, colIndex) {
                        final startIndex = colIndex * 5;
                        final endIndex = (startIndex + 5 > _allSongs.length) 
                            ? _allSongs.length 
                            : startIndex + 5;
                        final columnSongs = _allSongs.sublist(startIndex, endIndex);

                        return Container(
                          width: MediaQuery.of(context).size.width * 0.88,
                          margin: const EdgeInsets.only(right: 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: columnSongs.asMap().entries.map((entry) {
                              int j = entry.key;
                              var song = entry.value;
                              int actualIndex = startIndex + j;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: SongTile(
                                  song: song,
                                  playerService: widget.playerService,
                                  onTap: () {
                                    widget.playerService.playAll(
                                      _allSongs,
                                      startIndex: actualIndex,
                                    );
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ),
                ),

              // Bottom padding for mini player
              const SliverToBoxAdapter(
                 child: SizedBox(height: 120),
              ),
            ],
          ),
          
          // ─── Mini Player ─────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: MiniPlayer(playerService: widget.playerService),
            ),
          ),
        ],
      ),
    );
  }
}
