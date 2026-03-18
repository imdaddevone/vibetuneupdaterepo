import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/library_screen.dart';
import 'services/audio_player_service.dart';
import 'services/library_service.dart';
import 'services/music_handler.dart';
import 'services/auth_service.dart';
import 'widgets/mini_player.dart';
import 'screens/donation_screen.dart';
import 'services/settings_service.dart';
import 'screens/login_screen.dart';
import 'services/update_service.dart';

MusicAudioHandler? _audioHandler;
String? _initError;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('VibeTune: Starting initialization...');
  
  try {
    debugPrint('VibeTune: Initializing Firebase...');
    await Firebase.initializeApp();
    debugPrint('VibeTune: Firebase initialized.');
  } catch (e) {
    debugPrint('VibeTune: Error initializing Firebase: $e');
  }
  
  try {
    debugPrint('VibeTune: Initializing AudioService...');
    _audioHandler = await AudioService.init(
      builder: () => MusicAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.vibetune.vibetune.channel.audio',
        androidNotificationChannelName: 'Music Playback',
        androidStopForegroundOnPause: true,
      ),
    );
    debugPrint('VibeTune: AudioService initialized.');
  } catch (e) {
    _initError = e.toString();
    debugPrint('VibeTune: Error initializing AudioService: $e');
  }

  try {
    debugPrint('VibeTune: Initializing LibraryService...');
    await LibraryService().init();
    debugPrint('VibeTune: LibraryService initialized.');
  } catch (e) {
    debugPrint('VibeTune: Error initializing LibraryService: $e');
  }

  try {
    debugPrint('VibeTune: Initializing SettingsService...');
    await SettingsService().init();
    debugPrint('VibeTune: SettingsService initialized.');
  } catch (e) {
    debugPrint('VibeTune: Error initializing SettingsService: $e');
  }
  
  debugPrint('VibeTune: Running app...');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VibeTune',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const RootHandler(),
    );
  }
}

class RootHandler extends StatefulWidget {
  const RootHandler({super.key});

  @override
  State<RootHandler> createState() => _RootHandlerState();
}

class _RootHandlerState extends State<RootHandler> {
  bool _initialized = false;
  final SettingsService _settingsService = SettingsService();
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkStatus();
    _settingsService.addListener(_onSettingsUpdate);
    _authService.addListener(_onAuthUpdate);
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsUpdate);
    _authService.removeListener(_onAuthUpdate);
    super.dispose();
  }

  void _onSettingsUpdate() => setState(() {});
  void _onAuthUpdate() => setState(() {});

  Future<void> _checkStatus() async {
    // Services are initialized in main() already, but we ensure state is ready
    setState(() => _initialized = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.blue)),
      );
    }

    // Logic: If logged in OR is guest -> MainScreen. Else -> LoginScreen.
    if (_authService.isLoggedIn || _settingsService.isGuest) {
      return const MainScreen();
    }

    return LoginScreen(
      onLoginSuccess: () {
        setState(() {}); // Trigger rebuild to show MainScreen
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  late final AudioPlayerService _playerService;

  @override
  void initState() {
    super.initState();
    if (_audioHandler != null) {
      _playerService = AudioPlayerService(_audioHandler!);
    } else {
      // In a real app, you'd show an error screen. 
      // For now, we'll initialize it with a 'dummy' state if possible 
      // but the app is likely in a broken state if AudioService failed.
      debugPrint('VibeTune: Cannot initialize PlayerService because AudioHandler is null.');
    }

    // Check for updates from GitHub silently
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateService.checkForUpdates(context);
    });
  }
  
  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  void dispose() {
    if (_audioHandler != null) {
      _playerService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_audioHandler == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Failed to initialize audio service.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  _initError ?? 'Unknown error occurred.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => main(), // Try again
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // ─── Main Content ─────
          IndexedStack(
            index: _currentIndex,
            children: [
              HomeScreen(
                playerService: _playerService,
                onTabSelected: _switchTab,
              ),
              ExploreScreen(onTabSelected: _switchTab),
              LibraryScreen(playerService: _playerService),
              SearchScreen(playerService: _playerService),
              const DonationScreen(),
            ],
          ),

          // ─── Mini Player ─────
          // Placed at the bottom of the stack, just above the bottom nav bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0, 
            child: MiniPlayer(playerService: _playerService),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_filled),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music_outlined),
            activeIcon: Icon(Icons.library_music),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_outlined),
            activeIcon: Icon(Icons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_outline_rounded),
            activeIcon: Icon(Icons.favorite_rounded),
            label: 'Support',
          ),
        ],
      ),
    );
  }
}
