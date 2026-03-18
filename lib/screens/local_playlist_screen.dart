import 'package:flutter/material.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';
import '../services/library_service.dart';
import '../widgets/vibetune_snackbar.dart';
import '../widgets/song_tile.dart';
import '../widgets/mini_player.dart';

class LocalPlaylistScreen extends StatelessWidget {
  final String title;
  final List<SongModel> songs;
  final AudioPlayerService playerService;
  final IconData headerIcon;

  const LocalPlaylistScreen({
    super.key,
    required this.title,
    required this.songs,
    required this.playerService,
    required this.headerIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030303),
      body: Stack(
        children: [
          SafeArea(
            child: CustomScrollView(
              slivers: [
                // ─── Header ─────
                SliverAppBar(
                  backgroundColor: const Color(0xFF030303),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  pinned: true,
                ),
                
                // ─── Title and Cover ─────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                    child: Column(
                      children: [
                        Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F1F1F),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(headerIcon, color: Colors.white, size: 80),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${songs.length} songs',
                          style: TextStyle(
                            color: Colors.white.withAlpha(150),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 24),
                        
                        // Play All & Shuffle Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: songs.isEmpty ? null : () {
                                if (!playerService.isShuffle) {
                                  playerService.toggleShuffle(); // Optional: Ensure it's not shuffled for 'Play All'
                                }
                                playerService.playAll(songs, startIndex: 0);
                              },
                              icon: const Icon(Icons.play_arrow, color: Colors.black),
                              label: const Text('Play All', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                              ),
                            ),
                            const SizedBox(width: 16),
                            OutlinedButton.icon(
                              onPressed: songs.isEmpty ? null : () {
                                if (!playerService.isShuffle) {
                                  playerService.toggleShuffle();
                                }
                                // Play all usually handles the shuffle if service is set to shuffle
                                playerService.playAll(songs, startIndex: 0);
                              },
                              icon: const Icon(Icons.shuffle, color: Colors.white),
                              label: const Text('Shuffle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: const Color(0xFF1F1F1F),
                                side: BorderSide.none,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                // ─── Song List ─────
                ListenableBuilder(
                  listenable: LibraryService(),
                  builder: (context, _) {
                    // Refresh local songs list from service to ensure correctness after deletion
                    final currentSongs = title == 'Your Likes' 
                        ? LibraryService().likedSongs 
                        : title == 'Recents' 
                            ? LibraryService().recentSongs 
                            : LibraryService().downloadedSongs;

                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final song = currentSongs[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SongTile(
                                    song: song,
                                    playerService: playerService,
                                    onTap: () {
                                      playerService.playAll(currentSongs, startIndex: index);
                                    },
                                  ),
                                ),
                                if (title == 'Downloaded Songs')
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF5252), size: 22),
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          backgroundColor: const Color(0xFF1F1F1F),
                                          title: const Text('Delete Download?', style: TextStyle(color: Colors.white)),
                                          content: Text('Are you sure you want to delete "${song.name}" from your downloads?', style: const TextStyle(color: Colors.white70)),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, false),
                                              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, true),
                                              child: const Text('Delete', style: TextStyle(color: Color(0xFFFF5252))),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirm == true) {
                                        await LibraryService().removeDownloadedSong(song.id);
                                        if (context.mounted) {
                                          VibeTuneSnackBar.show(
                                            context,
                                            message: 'Deleted ${song.name}',
                                            type: SnackBarType.error,
                                          );
                                        }
                                      }
                                    },
                                  ),
                              ],
                            ),
                          );
                        },
                        childCount: currentSongs.length,
                      ),
                    );
                  }
                ),
                
                // Bottom padding for mini-player
                const SliverToBoxAdapter(
                  child: SizedBox(height: 120),
                ),
              ],
            ),
          ),
          
          // ─── Mini Player ─────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: MiniPlayer(playerService: playerService),
            ),
          ),
        ],
      ),
    );
  }
}
