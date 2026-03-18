import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/song_model.dart';
import '../models/album_model.dart';
import '../services/jiosaavn_api.dart';
import '../services/audio_player_service.dart';
import '../widgets/song_tile.dart';
import 'album_detail_screen.dart';
import 'artist_detail_screen.dart';
import 'playlist_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final AudioPlayerService playerService;

  const SearchScreen({super.key, required this.playerService});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _artistsScrollController = ScrollController();
  final ScrollController _albumsScrollController = ScrollController();
  final ScrollController _playlistsScrollController = ScrollController();
  Timer? _debounce;

  // Search results
  List<SongModel> _songs = [];
  List<AlbumModel> _albums = [];
  List<ArtistModel> _artists = [];
  List<PlaylistModel> _playlists = [];

  bool _isSearching = false;
  bool _hasSearched = false;
  bool _isLoadingMore = false;
  String _selectedSegment = 'All'; // All, Tracks, Albums, Artists, Playlists

  // Page tracking for each category
  int _songsPage = 0;
  int _albumsPage = 0;
  int _artistsPage = 0;
  int _playlistsPage = 0;

  final List<String> _segments = ['All', 'Tracks', 'Albums', 'Artists', 'Playlists'];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _artistsScrollController.dispose();
    _albumsScrollController.dispose();
    _playlistsScrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.trim().isNotEmpty) {
        _performSearch(query.trim());
      } else {
        setState(() {
          _songs = [];
          _albums = [];
          _artists = [];
          _playlists = [];
          _hasSearched = false;
          _songsPage = 0;
          _albumsPage = 0;
          _artistsPage = 0;
          _playlistsPage = 0;
        });
      }
    });
  }

  Future<void> _performSearch(String query) async {
    if (!mounted) return;
    setState(() => _isSearching = true);

    try {
      if (_selectedSegment == 'All') {
        final results = await Future.wait([
          JioSaavnApi.searchSongs(query, limit: 10),
          JioSaavnApi.searchAlbums(query, limit: 10),
          JioSaavnApi.searchArtists(query, limit: 10),
          JioSaavnApi.searchPlaylists(query, limit: 10),
        ]);
        if (mounted) {
          setState(() {
            _songs = results[0] as List<SongModel>;
            _albums = results[1] as List<AlbumModel>;
            _artists = results[2] as List<ArtistModel>;
            _playlists = results[3] as List<PlaylistModel>;
            _songsPage = 0;
            _albumsPage = 0;
            _artistsPage = 0;
            _playlistsPage = 0;
            _isSearching = false;
            _hasSearched = true;
          });
        }
      } else if (_selectedSegment == 'Tracks') {
        final songs = await JioSaavnApi.searchSongs(query, limit: 50);
        if (mounted) {
          setState(() {
            _songs = songs;
            _albums = [];
            _artists = [];
            _playlists = [];
            _isSearching = false;
            _hasSearched = true;
          });
        }
      } else if (_selectedSegment == 'Albums') {
        final albums = await JioSaavnApi.searchAlbums(query, limit: 50);
        if (mounted) {
          setState(() {
            _songs = [];
            _albums = albums;
            _artists = [];
            _playlists = [];
            _isSearching = false;
            _hasSearched = true;
          });
        }
      } else if (_selectedSegment == 'Artists') {
        final artists = await JioSaavnApi.searchArtists(query, limit: 50);
        if (mounted) {
          setState(() {
            _songs = [];
            _albums = [];
            _artists = artists;
            _playlists = [];
            _isSearching = false;
            _hasSearched = true;
          });
        }
      } else if (_selectedSegment == 'Playlists') {
        final playlists = await JioSaavnApi.searchPlaylists(query, limit: 50);
        if (mounted) {
          setState(() {
            _songs = [];
            _albums = [];
            _artists = [];
            _playlists = playlists;
            _isSearching = false;
            _hasSearched = true;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _loadMoreSongs() async {
    if (_isLoadingMore) return;
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _isLoadingMore = true);
    try {
      _songsPage++;
      final moreSongs = await JioSaavnApi.searchSongs(query, page: _songsPage, limit: 10);
      if (mounted) {
        setState(() {
          _songs.addAll(moreSongs);
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _loadMoreAlbums() async {
    if (_isLoadingMore) return;
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _isLoadingMore = true);
    try {
      _albumsPage++;
      final previousCount = _albums.length;
      final moreAlbums = await JioSaavnApi.searchAlbums(query, page: _albumsPage, limit: 10);
      if (mounted) {
        setState(() {
          _albums.addAll(moreAlbums);
          _isLoadingMore = false;
        });
        // Auto-scroll to show the first newly loaded album
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_albumsScrollController.hasClients) {
            final targetOffset = previousCount * 156.0; // 140 width + 16 margin
            _albumsScrollController.animateTo(
              targetOffset,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _loadMoreArtists() async {
    if (_isLoadingMore) return;
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _isLoadingMore = true);
    try {
      _artistsPage++;
      final previousCount = _artists.length;
      final moreArtists = await JioSaavnApi.searchArtists(query, page: _artistsPage, limit: 10);
      if (mounted) {
        setState(() {
          _artists.addAll(moreArtists);
          _isLoadingMore = false;
        });
        // Auto-scroll to show the first newly loaded artist
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_artistsScrollController.hasClients) {
            final targetOffset = previousCount * 116.0; // 100 width + 16 margin
            _artistsScrollController.animateTo(
              targetOffset,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _loadMorePlaylists() async {
    if (_isLoadingMore) return;
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _isLoadingMore = true);
    try {
      _playlistsPage++;
      final previousCount = _playlists.length;
      final morePlaylists = await JioSaavnApi.searchPlaylists(query, page: _playlistsPage, limit: 10);
      if (mounted) {
        setState(() {
          _playlists.addAll(morePlaylists);
          _isLoadingMore = false;
        });
        // Auto-scroll to show the first newly loaded playlist
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_playlistsScrollController.hasClients) {
            final targetOffset = previousCount * 156.0; // 140 width + 16 margin
            _playlistsScrollController.animateTo(
              targetOffset,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030303), // YT Music dark background
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          onChanged: _onSearchChanged,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 18),
          decoration: InputDecoration(
            hintText: 'Search songs, albums...',
            hintStyle: TextStyle(
              color: Colors.white.withAlpha(150),
              fontSize: 18,
            ),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _songs = [];
                  _albums = [];
                  _artists = [];
                  _playlists = [];
                  _hasSearched = false;
                  _songsPage = 0;
                  _albumsPage = 0;
                  _artistsPage = 0;
                  _playlistsPage = 0;
                });
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: SizedBox(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _segments.length,
              itemBuilder: (context, index) {
                final segment = _segments[index];
                final isSelected = _selectedSegment == segment;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
                  child: ChoiceChip(
                    label: Text(segment, style: TextStyle(color: isSelected ? Colors.black : Colors.white)),
                    selected: isSelected,
                    selectedColor: Colors.white,
                    backgroundColor: Colors.white.withAlpha(20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    showCheckmark: false,
                    onSelected: (selected) {
                      if (selected && _selectedSegment != segment) {
                        setState(() => _selectedSegment = segment);
                        if (_searchController.text.trim().isNotEmpty) {
                          _performSearch(_searchController.text.trim());
                        } else {
                           setState(() {
                             _songs = [];
                             _albums = [];
                             _artists = [];
                             _playlists = [];
                             _hasSearched = false;
                           });
                        }
                      }
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
      body: _isSearching
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white))
          : !_hasSearched
              ? _buildEmptyState()
              : _buildResults(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_rounded,
              size: 80, color: Colors.white.withAlpha(40)),
          const SizedBox(height: 16),
          Text(
            'Search for songs or albums',
            style: TextStyle(
              color: Colors.white.withAlpha(120),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_songs.isEmpty && _albums.isEmpty && _artists.isEmpty && _playlists.isEmpty) {
      return Center(
        child: Text(
          'No results found',
          style: TextStyle(color: Colors.white.withAlpha(120), fontSize: 16),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 120, top: 8),
      children: [
        // Artists Section
        if (_artists.isNotEmpty && (_selectedSegment == 'All' || _selectedSegment == 'Artists')) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text('Artists',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
          SizedBox(
            height: 140,
            child: ListView.builder(
              controller: _artistsScrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _artists.length + 1, // +1 for "See more" button
              itemBuilder: (context, index) {
                // Last item is the "See more" button
                if (index == _artists.length) {
                  return GestureDetector(
                    onTap: _isLoadingMore ? null : _loadMoreArtists,
                    child: Container(
                      width: 100,
                      margin: const EdgeInsets.only(right: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withAlpha(20),
                              border: Border.all(color: Colors.white.withAlpha(40)),
                            ),
                            child: _isLoadingMore
                                ? const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'See more',
                            style: TextStyle(
                              color: Colors.white.withAlpha(180),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final artist = _artists[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ArtistDetailScreen(
                          artistId: artist.id,
                          playerService: widget.playerService,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: 100,
                    margin: const EdgeInsets.only(right: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: artist.imageUrl,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                                color: const Color(0xFF1E1E1E),
                                child: const Icon(Icons.person,
                                    color: Colors.grey, size: 40)),
                            errorWidget: (context, url, error) => Container(
                                color: const Color(0xFF1E1E1E),
                                child: const Icon(Icons.person,
                                    color: Colors.grey, size: 40)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          artist.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],


        // Albums Section
        if (_albums.isNotEmpty && (_selectedSegment == 'All' || _selectedSegment == 'Albums')) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text('Albums',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
          SizedBox(
            height: 180,
            child: ListView.builder(
              controller: _albumsScrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _albums.length + 1,
              itemBuilder: (context, index) {
                // Last item is the "See more" button
                if (index == _albums.length) {
                  return GestureDetector(
                    onTap: _isLoadingMore ? null : _loadMoreAlbums,
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: Colors.white.withAlpha(20),
                              border: Border.all(color: Colors.white.withAlpha(40)),
                            ),
                            child: _isLoadingMore
                                ? const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'See more',
                            style: TextStyle(
                              color: Colors.white.withAlpha(180),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final album = _albums[index];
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
                                child: const Icon(Icons.album,
                                    color: Colors.grey)),
                            errorWidget: (context, url, error) => Container(
                                color: const Color(0xFF1E1E1E),
                                child: const Icon(Icons.album,
                                    color: Colors.grey)),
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
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],


        // Playlists Section
        if (_playlists.isNotEmpty && (_selectedSegment == 'All' || _selectedSegment == 'Playlists')) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text('Playlists',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
          SizedBox(
            height: 180,
            child: ListView.builder(
              controller: _playlistsScrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _playlists.length + 1,
              itemBuilder: (context, index) {
                // Last item is the "See more" button
                if (index == _playlists.length) {
                  return GestureDetector(
                    onTap: _isLoadingMore ? null : _loadMorePlaylists,
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: Colors.white.withAlpha(20),
                              border: Border.all(color: Colors.white.withAlpha(40)),
                            ),
                            child: _isLoadingMore
                                ? const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'See more',
                            style: TextStyle(
                              color: Colors.white.withAlpha(180),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final playlist = _playlists[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlaylistDetailScreen(
                          playlistId: playlist.id,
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
                            imageUrl: playlist.imageUrl,
                            width: 140,
                            height: 140,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                                color: const Color(0xFF1E1E1E),
                                child: const Icon(Icons.queue_music,
                                    color: Colors.grey)),
                            errorWidget: (context, url, error) => Container(
                                color: const Color(0xFF1E1E1E),
                                child: const Icon(Icons.queue_music,
                                    color: Colors.grey)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          playlist.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],


        // Songs Section
        if (_songs.isNotEmpty && (_selectedSegment == 'All' || _selectedSegment == 'Tracks')) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text('Songs',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _songs.length,
            itemBuilder: (context, index) {
              final song = _songs[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: SongTile(
                  song: song,
                  playerService: widget.playerService,
                  onTap: () {
                    widget.playerService.playAll(
                      _songs,
                      startIndex: index,
                    );
                  },
                ),
              );
            },
          ),
        ],

        // See More Songs
        if (_songs.isNotEmpty && (_selectedSegment == 'All' || _selectedSegment == 'Tracks'))
          _buildSeeMoreButton('See more songs', _loadMoreSongs),
      ],
    );
  }

  Widget _buildSeeMoreButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: _isLoadingMore ? null : onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withAlpha(30)),
        ),
        child: Center(
          child: _isLoadingMore
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}

