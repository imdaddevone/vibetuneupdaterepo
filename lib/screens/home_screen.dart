import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/song_model.dart';
import '../models/album_model.dart';
import '../services/jiosaavn_api.dart';
import '../services/audio_player_service.dart';
import '../services/library_service.dart';
import '../widgets/song_tile.dart';
import '../widgets/vibetune_snackbar.dart';
import 'album_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final AudioPlayerService playerService;
  final ValueChanged<int> onTabSelected;

  const HomeScreen({
    super.key,
    required this.playerService,
    required this.onTabSelected,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<SongModel> _quickPicks = [];
  List<AlbumModel> _popularAlbums = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        JioSaavnApi.searchAlbums('top hits', limit: 10),
        _fetchQuickPicks(),
      ]);
      if (mounted) {
        setState(() {
          _popularAlbums = results[0] as List<AlbumModel>;
          _quickPicks = results[1] as List<SongModel>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      debugPrint('Error loading home data: $e');
    }
  }

  Future<List<SongModel>> _fetchQuickPicks() async {
    final recentSongs = LibraryService().recentSongs;
    
    if (recentSongs.isNotEmpty) {
      // Pick a random recent song out of the last 5 to ensure variety on refresh
      final recentPool = recentSongs.take(5).toList();
      recentPool.shuffle();
      final seedSong = recentPool.first;

      try {
        final suggestions = await JioSaavnApi.getSongSuggestions(
          seedSong.id,
          limit: 50, // Fetch more to shuffle and pick 16
        );
        if (suggestions.isNotEmpty) {
          suggestions.shuffle();
          return suggestions.take(16).toList(); // Return exactly 16 (4x4 grid)
        }
      } catch (e) {
        debugPrint('Error fetching suggestions: $e');
      }
    }
    
    // Fallback to trending or top hits if no history or suggestions fail
    try {
      final fallback = await JioSaavnApi.searchSongs('top hits', limit: 50);
      fallback.shuffle();
      return fallback.take(16).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030303),
      appBar: AppBar(
        title: Row(
          children: [
             Icon(Icons.play_circle_filled, color: Colors.white, size: 28),
             const SizedBox(width: 8),
             Text('Music', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.cast),
            onPressed: () {
              VibeTuneSnackBar.show(
                context,
                message: 'Cast coming soon! 📺',
                type: SnackBarType.info,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => widget.onTabSelected(3),
          ),
          GestureDetector(
            onTap: () {
              VibeTuneSnackBar.show(
                context,
                message: 'Profile features coming soon! 👤',
                type: SnackBarType.info,
              );
            },
            child: const CircleAvatar(
              backgroundColor: Color(0xFF282828),
              radius: 14,
              child: Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsScreen(playerService: widget.playerService),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : RefreshIndicator(
              onRefresh: _loadData,
              color: Colors.white,
              backgroundColor: const Color(0xFF282828),
              child: CustomScrollView(
                slivers: [
                  // ─── Mood Chips ─────
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 60, // Fixed height to ensure chips are never cut off
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        children: [
                          _moodChip('Romance'),
                          _moodChip('Relax'),
                          _moodChip('Workout'),
                          _moodChip('Party'),
                          _moodChip('Focus'),
                          _moodChip('Sad'),
                        ],
                      ),
                    ),
                  ),

                  // ─── Greeting & Quick Picks ─────
                  if (_quickPicks.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), // Reduced top padding to close gap
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0xFF282828),
                              radius: 16,
                              child: Icon(Icons.person, size: 20, color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Quick picks',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 275, // Increased from 260 to fix the 8px bottom overflow
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: (_quickPicks.length / 4).ceil().clamp(0, 4), // Limit to max 4 columns
                          itemBuilder: (context, colIndex) {
                            return SizedBox(
                              width: MediaQuery.of(context).size.width - 48,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(4, (rowIndex) {
                                  final songIndex = colIndex * 4 + rowIndex;
                                  if (songIndex >= _quickPicks.length) {
                                    return const SizedBox(height: 64); // Spacer for incomplete columns using actual tile height
                                  }
                                  final song = _quickPicks[songIndex];
                                  return SongTile(
                                    song: song,
                                    playerService: widget.playerService,
                                    onTap: () {
                                      widget.playerService.playAll(
                                        _quickPicks,
                                        startIndex: songIndex,
                                      );
                                    },
                                  );
                                }),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],

                  // ─── Your Daily Discover (Albums acting as playlists) ─────
                  if (_popularAlbums.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), // Reduced top padding significantly
                        child: Row(
                          children: [
                            const Text(
                              'Your daily discover',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 220,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _popularAlbums.length,
                          itemBuilder: (context, index) {
                            return _albumCard(_popularAlbums[index]);
                          },
                        ),
                      ),
                    ),
                  ],

                  // Bottom padding for mini player
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 120),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _moodChip(String label) {
    return GestureDetector(
      onTap: () => widget.onTabSelected(1), // Route to explore for moods
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF282828),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withAlpha(20)),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _albumCard(AlbumModel album) {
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
        width: 160,
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: CachedNetworkImage(
                    imageUrl: album.imageUrl,
                    width: 160,
                    height: 160,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 160,
                      height: 160,
                      color: const Color(0xFF1E1E1E),
                      child: const Icon(Icons.album, color: Colors.grey, size: 40),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 160,
                      height: 160,
                      color: const Color(0xFF1E1E1E),
                      child: const Icon(Icons.album, color: Colors.grey, size: 40),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(180),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cast, color: Colors.white, size: 12),
                        SizedBox(width: 4),
                        Icon(Icons.play_arrow, color: Colors.white, size: 12),
                      ],
                    ),
                  ),
                )
              ],
            ),
            const SizedBox(height: 8),
            Text(
              album.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              album.artistNames,
              style: TextStyle(
                color: Colors.white.withAlpha(150),
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
