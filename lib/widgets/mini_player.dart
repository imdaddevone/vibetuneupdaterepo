import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/audio_player_service.dart';
import '../screens/player_screen.dart';

class MiniPlayer extends StatelessWidget {
  final AudioPlayerService playerService;

  const MiniPlayer({super.key, required this.playerService});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: playerService,
      builder: (context, _) {
        final song = playerService.currentSong;
        if (song == null) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PlayerScreen(playerService: playerService),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF212121), // YT Music mini player color
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(50),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
              border: Border(
                top: BorderSide(color: Colors.white.withAlpha(10), width: 0.5),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      // Album Art
                      Hero(
                        tag: 'player_art_${song.id}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: CachedNetworkImage(
                            imageUrl: song.imageUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: const Color(0xFF1E1E1E),
                              width: 48,
                              height: 48,
                              child: const Icon(Icons.music_note, color: Colors.grey, size: 24),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: const Color(0xFF1E1E1E),
                              width: 48,
                              height: 48,
                              child: const Icon(Icons.music_note, color: Colors.grey, size: 24),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      
                      // Song Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              song.artistNames,
                              style: TextStyle(
                                color: Colors.white.withAlpha(150),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      
                      // Controls
                      if (playerService.isLoading)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          ),
                        )
                      else
                        IconButton(
                          icon: Icon(
                            playerService.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                          onPressed: () => playerService.togglePlayPause(),
                        ),
                      IconButton(
                        icon: const Icon(
                          Icons.skip_next_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                        onPressed: playerService.hasNext ? () => playerService.skipNext() : null,
                      ),
                    ],
                  ),
                ),
                // Thin progress bar at bottom
                StreamBuilder<Duration>(
                  stream: playerService.positionStream,
                  builder: (context, snapshot) {
                    final position = snapshot.data ?? Duration.zero;
                    final duration = playerService.duration;
                    double progress = 0.0;
                    if (duration.inMilliseconds > 0) {
                      progress = (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
                    }
                    return LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white.withAlpha(30),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      minHeight: 1.5,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
