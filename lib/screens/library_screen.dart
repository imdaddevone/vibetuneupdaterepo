import 'package:flutter/material.dart';
import '../services/library_service.dart';
import '../services/audio_player_service.dart';
import '../services/auth_service.dart';
import 'local_playlist_screen.dart';
import '../widgets/vibetune_snackbar.dart';

class LibraryScreen extends StatelessWidget {
  final AudioPlayerService playerService;

  const LibraryScreen({super.key, required this.playerService});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030303),
      appBar: AppBar(
        title: const Text('Library', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        actions: [
          ListenableBuilder(
            listenable: LibraryService(),
            builder: (context, _) {
              if (LibraryService().isSyncing) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue),
                    ),
                  ),
                );
              }
              return IconButton(
                icon: const Icon(Icons.cloud_sync_rounded, color: Colors.blue),
                onPressed: () => LibraryService().forceSync(),
                tooltip: 'Sync with Cloud',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white), 
            onPressed: () {
              VibeTuneSnackBar.show(
                context,
                message: 'Search library coming soon',
                type: SnackBarType.info,
              );
            }
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: LibraryService(),
        builder: (context, _) {
          final likedSongs = LibraryService().likedSongs;
          final recentSongs = LibraryService().recentSongs;

          return RefreshIndicator(
            onRefresh: () => LibraryService().forceSync(),
            backgroundColor: const Color(0xFF1F1F1F),
            color: Colors.blue,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                if (LibraryService().lastSyncError != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                LibraryService().lastSyncError!,
                                style: const TextStyle(color: Colors.red, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () => LibraryService().forceSync(),
                          icon: const Icon(Icons.refresh, size: 16, color: Colors.red),
                          label: const Text('Try Sync Again', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (LibraryService().isSyncing)
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Syncing with cloud...', style: TextStyle(color: Colors.blue, fontSize: 13, fontWeight: FontWeight.bold)),
                              if (AuthService().currentUser?.email != null)
                                Text(
                                  'Account: ${AuthService().currentUser!.email}',
                                  style: TextStyle(color: Colors.blue.withValues(alpha: 0.7), fontSize: 11),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      _chip('Playlists'),
                      _chip('Songs'),
                      _chip('Albums'),
                      _chip('Artists'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // ─── LIKED SONGS ───
                ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    color: const Color(0xFF1F1F1F),
                    child: const Icon(Icons.favorite, color: Colors.white, size: 24),
                  ),
                  title: const Text('Your Likes', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  subtitle: Text('${likedSongs.length} songs', style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 14)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LocalPlaylistScreen(
                          title: 'Your Likes',
                          songs: likedSongs,
                          playerService: playerService,
                          headerIcon: Icons.favorite,
                        ),
                      ),
                    );
                  },
                ),
                
                // ─── RECENTLY PLAYED ───
                ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    color: const Color(0xFF1F1F1F),
                    child: const Icon(Icons.history, color: Colors.white, size: 24),
                  ),
                  title: const Text('Recents', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  subtitle: Text('${recentSongs.length} songs', style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 14)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LocalPlaylistScreen(
                          title: 'Recents',
                          songs: recentSongs,
                          playerService: playerService,
                          headerIcon: Icons.history,
                        ),
                      ),
                    );
                  },
                ),
                
                // ─── DOWNLOADED SONGS ───
                ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    color: const Color(0xFF1F1F1F),
                    child: const Icon(Icons.download_done_rounded, color: Colors.white, size: 24),
                  ),
                  title: const Text('Downloaded Songs', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  subtitle: Text('${LibraryService().downloadedSongs.length} songs', style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 14)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LocalPlaylistScreen(
                          title: 'Downloaded Songs',
                          songs: LibraryService().downloadedSongs.toList(), // Use toList to prevent reference issues
                          playerService: playerService,
                          headerIcon: Icons.download_done_rounded,
                        ),
                      ),
                    );
                  },
                ),
  
                // Preview of recents
                if (recentSongs.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 32, 16, 8),
                    child: Text('Recent Activity', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  ...recentSongs.take(5).map((song) => ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.network(song.imageUrl, width: 48, height: 48, fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(width: 48, height: 48, color: const Color(0xFF1F1F1F)),
                      ),
                    ),
                    title: Text(song.name, style: const TextStyle(color: Colors.white, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(song.artistNames, style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 13), maxLines: 1),
                    onTap: () {
                      playerService.playAll(recentSongs, startIndex: recentSongs.indexOf(song));
                    },
                  ))
                ]
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF282828),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
    );
  }
}
