import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';

class SongTile extends StatelessWidget {
  final SongModel song;
  final AudioPlayerService playerService;
  final VoidCallback? onTap;
  final bool showDuration;
  final int? index;

  const SongTile({
    super.key,
    required this.song,
    required this.playerService,
    this.onTap,
    this.showDuration = true,
    this.index,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: playerService,
      builder: (context, _) {
        final isCurrentSong = playerService.currentSong?.id == song.id;
        final isPlaying = isCurrentSong && playerService.isPlaying;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap ?? () => playerService.playSong(song),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: isCurrentSong
                  ? BoxDecoration(
                      color: const Color(0xFF6C63FF).withAlpha(25),
                      borderRadius: BorderRadius.circular(12),
                    )
                  : null,
              child: Row(
                children: [
                  // Index number
                  if (index != null)
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${index! + 1}',
                        style: TextStyle(
                          color: isCurrentSong
                              ? const Color(0xFF6C63FF)
                              : const Color(0xFF666680),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  // Album art
                  ClipRRect(
                    borderRadius: BorderRadius.circular(song.source == 'youtube' ? 4 : 8),
                    child: CachedNetworkImage(
                      imageUrl: song.thumbnailUrl,
                      width: song.source == 'youtube' ? 90 : 50,
                      height: 50,
                      memCacheWidth: song.source == 'youtube' ? 270 : 150, // Optimize memory
                      memCacheHeight: 150,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        width: song.source == 'youtube' ? 90 : 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFF222244),
                          borderRadius: BorderRadius.circular(song.source == 'youtube' ? 4 : 8),
                        ),
                        child: const Icon(Icons.music_note,
                            color: Color(0xFF666680), size: 24),
                      ),
                      errorWidget: (context, url, error) => Container(
                        width: song.source == 'youtube' ? 90 : 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFF222244),
                          borderRadius: BorderRadius.circular(song.source == 'youtube' ? 4 : 8),
                        ),
                        child: const Icon(Icons.music_note,
                            color: Color(0xFF666680), size: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Song info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.name,
                          style: TextStyle(
                            color: isCurrentSong
                                ? const Color(0xFF6C63FF)
                                : Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          song.artistNames.isNotEmpty
                              ? song.artistNames
                              : 'Unknown Artist',
                          style: const TextStyle(
                            color: Color(0xFFB0B0C0),
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Duration
                  if (showDuration)
                    Text(
                      song.durationFormatted,
                      style: const TextStyle(
                        color: Color(0xFF666680),
                        fontSize: 12,
                      ),
                    ),

                  // Playing indicator
                  if (isPlaying)
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(
                        Icons.equalizer_rounded,
                        color: Color(0xFF6C63FF),
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
