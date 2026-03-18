import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/audio_player_service.dart';
import '../services/jiosaavn_api.dart';
import '../models/song_model.dart';
import '../widgets/song_tile.dart';
import '../services/library_service.dart';
import '../services/download_service.dart';
import '../widgets/vibetune_snackbar.dart';

class PlayerScreen extends StatefulWidget {
  final AudioPlayerService playerService;

  const PlayerScreen({super.key, required this.playerService});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  // 0: Up Next, 1: Lyrics, 2: Related (hidden initially, shown in bottom sheet)
  int _selectedTab = 0;

  String? _lyrics;
  bool _isLoadingLyrics = false;
  
  List<SongModel> _relatedSongs = [];
  bool _isLoadingRelated = false;

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.toString().padLeft(2, '0');
    final secs = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _showBottomSheet(BuildContext context, int initialTab, SongModel currentSong) {
    setState(() => _selectedTab = initialTab);
    
    // Fetch data if needed
    if (initialTab == 1 && _lyrics == null) {
      _fetchLyrics(currentSong.id);
    } else if (initialTab == 2 && _relatedSongs.isEmpty) {
      _fetchRelated(currentSong.id);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75, // 75% of screen
              decoration: const BoxDecoration(
                color: Color(0xFF1F1F1F),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                   // Handle
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 12, bottom: 8),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(50),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  
                  // Tabs
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _tabButton('UP NEXT', 0, setModalState, currentSong),
                        _tabButton('LYRICS', 1, setModalState, currentSong),
                        _tabButton('RELATED', 2, setModalState, currentSong),
                      ],
                    ),
                  ),
                  const Divider(color: Color(0xFF2A2A2A), height: 1),
                  
                  // Content
                  Expanded(
                    child: IndexedStack(
                      index: _selectedTab,
                      children: [
                        _buildUpNextTab(),
                        _buildLyricsTab(),
                        _buildRelatedTab(),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
        );
      },
    ).whenComplete(() {
      // Clear data if song changes later, handled in listener usually
    });
  }

  Widget _tabButton(String title, int index, StateSetter setModalState, SongModel currentSong) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () {
        setModalState(() => _selectedTab = index);
        setState(() => _selectedTab = index); // Sync parent state
        if (index == 1 && _lyrics == null) {
          _fetchLyrics(currentSong.id).then((_) => setModalState((){}));
        } else if (index == 2 && _relatedSongs.isEmpty) {
          _fetchRelated(currentSong.id).then((_) => setModalState((){}));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? Colors.white : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white.withAlpha(150),
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Future<void> _fetchLyrics(String songId) async {
    setState(() => _isLoadingLyrics = true);
    final lyrics = await JioSaavnApi.getLyrics(songId);
    if (mounted) {
      setState(() {
        _lyrics = lyrics ?? "Lyrics not available for this track.";
        _isLoadingLyrics = false;
      });
    }
  }

  Future<void> _fetchRelated(String songId) async {
    setState(() => _isLoadingRelated = true);
    final related = await JioSaavnApi.getSongSuggestions(songId, limit: 15);
    if (mounted) {
      setState(() {
        _relatedSongs = related;
        _isLoadingRelated = false;
      });
    }
  }

  Widget _buildUpNextTab() {
    return ListenableBuilder(
      listenable: widget.playerService,
      builder: (context, _) {
        final queue = widget.playerService.queue;
        final currentIndex = widget.playerService.currentIndex;
        
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: queue.length,
          itemBuilder: (context, index) {
            final song = queue[index];
            final isPlaying = index == currentIndex;
            
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: CachedNetworkImage(
                  imageUrl: song.imageUrl,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              title: Text(
                song.name,
                style: TextStyle(
                  color: isPlaying ? Colors.white : Colors.white.withAlpha(200),
                  fontSize: 15,
                  fontWeight: isPlaying ? FontWeight.bold : FontWeight.normal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                song.artistNames,
                style: TextStyle(
                  color: Colors.white.withAlpha(isPlaying ? 150 : 100),
                  fontSize: 13,
                ),
              ),
              trailing: isPlaying 
                ? const Icon(Icons.equalizer, color: Colors.white, size: 20)
                : null,
              onTap: () {
                widget.playerService.playAll(queue, startIndex: index);
              },
            );
          },
        );
      }
    );
  }

  Widget _buildLyricsTab() {
    if (_isLoadingLyrics) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Text(
          _lyrics ?? "No lyrics found.",
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            height: 1.6,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildRelatedTab() {
    if (_isLoadingRelated) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    if (_relatedSongs.isEmpty) {
      return const Center(
        child: Text("No related songs found.", style: TextStyle(color: Colors.white)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _relatedSongs.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SongTile(
            song: _relatedSongs[index],
            playerService: widget.playerService,
            onTap: () {
              // Create a new queue from related songs
              widget.playerService.playAll(_relatedSongs, startIndex: index);
              Navigator.pop(context); // Close bottom sheet
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.playerService,
      builder: (context, _) {
        final song = widget.playerService.currentSong;
        
        // Reset sheet data if song changes while sheet is supposedly 'open' implicitly
        // (Handled elegantly just by re-fetching if user opens tabs again)

        return Scaffold(
          backgroundColor: const Color(0xFF030303),
          body: SafeArea(
            child: Column(
              children: [
                // ─── Top Bar ─────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 32),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F1F1F),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Playing from Library',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                        onPressed: () {
                          VibeTuneSnackBar.show(
                            context,
                            message: 'More options coming soon!',
                            type: SnackBarType.info,
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ─── Album Art ─────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Hero(
                      tag: 'player_art_${song?.id}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: song != null
                            ? CachedNetworkImage(
                                imageUrl: song.imageUrl,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(color: const Color(0xFF1E1E1E)),
                                errorWidget: (context, url, error) => Container(
                                  color: const Color(0xFF1E1E1E),
                                  child: const Icon(Icons.music_note_rounded, color: Colors.white24, size: 80),
                                ),
                              )
                            : Container(color: const Color(0xFF1E1E1E)),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // ─── Song Info ─────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song?.name ?? 'No Song Playing',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              song?.artistNames ?? '',
                              style: TextStyle(
                                color: Colors.white.withAlpha(180),
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      ListenableBuilder(
                        listenable: Listenable.merge([LibraryService(), DownloadService()]),
                        builder: (context, _) {
                          final isLiked = song != null && LibraryService().isLiked(song.id);
                          final isDownloaded = song != null && LibraryService().isDownloaded(song.id);
                          final isDownloading = song != null && DownloadService().isDownloading(song.id);
                          final downloadProgress = song != null ? DownloadService().getProgress(song.id) : null;

                          return Row(
                            children: [
                              // Download Button
                              if (song != null)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: isDownloading
                                      ? SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            value: downloadProgress,
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : IconButton(
                                          icon: Icon(
                                            isDownloaded ? Icons.download_done_rounded : Icons.download_rounded,
                                            color: isDownloaded ? const Color(0xFF6C63FF) : Colors.white,
                                          ),
                                          onPressed: () {
                                              VibeTuneSnackBar.show(
                                                context,
                                                message: 'Downloading started...',
                                                type: SnackBarType.action,
                                              );
                                              // Start download in background
                                              DownloadService().downloadSong(
                                                song,
                                                onComplete: () {
                                                  if (context.mounted) {
                                                    VibeTuneSnackBar.show(
                                                      context,
                                                      message: 'Download complete!',
                                                      type: SnackBarType.success,
                                                    );
                                                  }
                                                },
                                                onError: (error) {
                                                  if (context.mounted) {
                                                    VibeTuneSnackBar.show(
                                                      context,
                                                      message: 'Download failed: $error',
                                                      type: SnackBarType.error,
                                                    );
                                                  }
                                                },
                                              );
                                          },
                                        ),
                                ),
                              
                              // Dislike Button
                              IconButton(
                                icon: const Icon(Icons.thumb_down_alt_outlined, color: Colors.white),
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Disliked')),
                                  );
                                },
                              ),
                              // Like Button
                              IconButton(
                                icon: Icon(
                                  isLiked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  if (song != null) {
                                    LibraryService().toggleLike(song);
                                  }
                                },
                              ),
                            ],
                          );
                        }
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ─── Seek Bar ─────
                StreamBuilder<Duration>(
                  stream: widget.playerService.positionStream,
                  builder: (context, snapshot) {
                    final position = snapshot.data ?? Duration.zero;
                    final duration = widget.playerService.duration;
                    
                    return Column(
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 2,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                            activeTrackColor: Colors.white,
                            inactiveTrackColor: Colors.white.withAlpha(50),
                            thumbColor: Colors.white,
                            overlayColor: Colors.white.withAlpha(40),
                          ),
                          child: Slider(
                            value: duration.inMilliseconds > 0
                                ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
                                : 0.0,
                            onChanged: (value) {
                              widget.playerService.seekToPercent(value);
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(position),
                                style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 12),
                              ),
                              Text(
                                _formatDuration(duration),
                                style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 8),

                // ─── Controls ─────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Shuffle
                      IconButton(
                        icon: Icon(
                          widget.playerService.isShuffle ? Icons.shuffle_on_rounded : Icons.shuffle_rounded,
                          color: widget.playerService.isShuffle ? Colors.white : Colors.white.withAlpha(150), 
                          size: 28
                        ),
                        onPressed: widget.playerService.toggleShuffle,
                      ),

                      // Previous
                      IconButton(
                        icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 40),
                        onPressed: widget.playerService.skipPrevious,
                      ),

                      // Play/Pause
                      GestureDetector(
                        onTap: widget.playerService.togglePlayPause,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: widget.playerService.isLoading
                              ? const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: Colors.black,
                                  ),
                                )
                              : Icon(
                                  widget.playerService.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.black, // Dark icon on white circle
                                  size: 40,
                                ),
                        ),
                      ),

                      // Next
                      IconButton(
                        icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 40),
                        onPressed: widget.playerService.hasNext ? widget.playerService.skipNext : null,
                      ),

                      // Repeat
                      IconButton(
                        icon: Icon(
                          widget.playerService.repeatMode == PlaybackRepeatMode.one 
                             ? Icons.repeat_one_rounded 
                             : widget.playerService.repeatMode == PlaybackRepeatMode.all 
                                 ? Icons.repeat_on_rounded 
                                 : Icons.repeat_rounded,
                          color: widget.playerService.repeatMode != PlaybackRepeatMode.off ? Colors.white : Colors.white.withAlpha(150), 
                          size: 28
                        ),
                        onPressed: widget.playerService.toggleRepeatMode,
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // ─── Bottom Tabs ─────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _bottomRowButton('UP NEXT', 0, song),
                      _bottomRowButton('LYRICS', 1, song),
                      _bottomRowButton('RELATED', 2, song),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bottomRowButton(String title, int index, SongModel? currentSong) {
    return GestureDetector(
      onTap: () {
        if (currentSong != null) {
          _showBottomSheet(context, index, currentSong);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F1F),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
