import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/album_model.dart';
import '../services/jiosaavn_api.dart';
import '../services/audio_player_service.dart';
import '../widgets/vibetune_snackbar.dart';
import '../widgets/song_tile.dart';
import '../widgets/mini_player.dart';

class AlbumDetailScreen extends StatefulWidget {
  final String albumId;
  final AudioPlayerService playerService;

  const AlbumDetailScreen({
    super.key,
    required this.albumId,
    required this.playerService,
  });

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  AlbumModel? _album;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAlbum();
  }

  Future<void> _loadAlbum() async {
    final album = await JioSaavnApi.getAlbumById(widget.albumId);
    setState(() {
      _album = album;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
        ),
      );
    }

    if (_album == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Album')),
        body: const Center(
          child: Text('Album not found',
              style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final album = _album!;

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // ─── Collapsing Header ─────
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                backgroundColor: const Color(0xFF0D0D0D),
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(120),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white, size: 22),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: album.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: const Color(0xFF222244),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: const Color(0xFF222244),
                          child: const Icon(Icons.album,
                              color: Color(0xFF666680), size: 60),
                        ),
                      ),
                      // Gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              const Color(0xFF0D0D0D).withAlpha(200),
                              const Color(0xFF0D0D0D),
                            ],
                            stops: const [0.3, 0.7, 1.0],
                          ),
                        ),
                      ),
                      // Album info at bottom
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              album.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              album.artistNames,
                              style: const TextStyle(
                                color: Color(0xFFB0B0C0),
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                if (album.year != null)
                                  Text(
                                    '${album.year}',
                                    style: const TextStyle(
                                      color: Color(0xFF666680),
                                      fontSize: 12,
                                    ),
                                  ),
                                if (album.year != null &&
                                    album.songs.isNotEmpty)
                                  const Text(' • ',
                                      style:
                                          TextStyle(color: Color(0xFF666680))),
                                if (album.songs.isNotEmpty)
                                  Text(
                                    '${album.songs.length} songs',
                                    style: const TextStyle(
                                      color: Color(0xFF666680),
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ─── Play All Button ─────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Play All
                      GestureDetector(
                        onTap: () {
                          if (album.songs.isNotEmpty) {
                            widget.playerService.playAll(album.songs);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6C63FF), Color(0xFF9D4EDD)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_arrow_rounded,
                                  color: Colors.white, size: 22),
                              SizedBox(width: 6),
                              Text(
                                'Play All',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      // Song count
                      Text(
                        '${album.songs.length} tracks',
                        style: const TextStyle(
                          color: Color(0xFF666680),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ─── Songs List ─────
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: SongTile(
                        song: album.songs[index],
                        playerService: widget.playerService,
                        index: index,
                        onTap: () {
                          widget.playerService.playAll(
                            album.songs,
                            startIndex: index,
                          );
                        },
                      ),
                    );
                  },
                  childCount: album.songs.length,
                ),
              ),

              // Bottom padding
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
