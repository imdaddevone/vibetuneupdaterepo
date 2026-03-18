import 'package:flutter/material.dart';
import '../widgets/vibetune_snackbar.dart';
import '../services/settings_service.dart';
import '../services/audio_player_service.dart';
import '../widgets/mini_player.dart';
import '../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SettingsScreen extends StatefulWidget {
  final AudioPlayerService playerService;
  const SettingsScreen({super.key, required this.playerService});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settingsService = SettingsService();

  @override
  void initState() {
    super.initState();
    _settingsService.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    setState(() {}); // Rebuild when settings change
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Dark background like YTM
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(bottom: 120),
            children: [
              StreamBuilder<User?>(
                stream: AuthService().userStream,
                builder: (context, snapshot) {
                  final user = snapshot.data;
                  return _buildProfileHeader(user);
                },
              ),
              const Divider(color: Colors.white24, height: 1),
              _buildCategoryItem('Family Centre', onTap: () => _showNotImplemented(context)),
              _buildCategoryItem('General', onTap: () => _showNotImplemented(context)),
              _buildCategoryItem('Playback', onTap: () => _showPlaybackSettings(context)),
              _buildCategoryItem('Data saving', onTap: () => _showDataSavingSettings(context)),
              _buildCategoryItem('Downloads and storage', onTap: () => _showDownloadSettings(context)),
              _buildCategoryItem('Notifications', onTap: () => _showNotificationSettings(context)),
              _buildCategoryItem('Privacy and data', onTap: () => _showNotImplemented(context)),
              _buildCategoryItem('Recommendations', onTap: () => _showNotImplemented(context)),
              _buildCategoryItem('Get Music Premium', onTap: () => _showNotImplemented(context)),
              _buildCategoryItem('About VibeTune', onTap: () => _showNotImplemented(context)),
            ],
          ),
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

  Widget _buildProfileHeader(User? user) {
    if (user == null) {
      final isGuest = _settingsService.isGuest;
      final guestName = _settingsService.guestName;

      return Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 40,
              backgroundColor: Color(0xFF282828),
              child: Icon(Icons.person, size: 40, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Text(
              isGuest ? 'Guest: $guestName' : 'Sign in to sync your Library',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (!isGuest) ...[
              const SizedBox(height: 8),
              const Text(
                'Back up your liked songs to the cloud',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                final credential = await AuthService().signInWithGoogle();
                if (credential != null && mounted) {
                  // If they log in, they are no longer just a guest
                  await _settingsService.setGuest(false);
                  VibeTuneSnackBar.show(
                    context,
                    message: 'Welcome back, ${credential.user?.displayName ?? 'User'}!',
                    type: SnackBarType.success,
                  );
                } else if (mounted) {
                  VibeTuneSnackBar.show(
                    context,
                    message: 'Sign in failed or canceled.',
                    type: SnackBarType.error,
                  );
                }
              },
              icon: const Icon(Icons.login),
              label: const Text('Connect with Google'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
            if (isGuest) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  await _settingsService.setGuest(false, name: '');
                  if (mounted) {
                    VibeTuneSnackBar.show(
                      context,
                      message: 'Exited guest mode.',
                      type: SnackBarType.info,
                    );
                  }
                },
                icon: const Icon(Icons.exit_to_app, color: Colors.white70, size: 18),
                label: const Text('Exit Guest Mode', style: TextStyle(color: Colors.white70)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: const Color(0xFF282828),
            backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : null,
            child: user.photoURL == null ? const Icon(Icons.person, size: 40, color: Colors.grey) : null,
          ),
          const SizedBox(height: 16),
          Text(
            user.displayName ?? 'VibeTune User',
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            user.email ?? '',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              await AuthService().signOut();
              await _settingsService.setGuest(false, name: ''); // Ensure no residual guest state
              if (mounted) {
                VibeTuneSnackBar.show(
                  context,
                  message: 'Signed out successfully.',
                  type: SnackBarType.info,
                );
              }
            },
            icon: const Icon(Icons.logout, color: Colors.white),
            label: const Text('Sign Out', style: TextStyle(color: Colors.white)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white38),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(String title, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18.0),
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  void _showNotImplemented(BuildContext context) {
    VibeTuneSnackBar.show(
      context,
      message: 'This feature is coming soon! ✨',
      type: SnackBarType.info,
    );
  }

  void _showPlaybackSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF282828),
      builder: (context) {
         return StatefulBuilder(
           builder: (context, setModalState) {
             return Column(
               mainAxisSize: MainAxisSize.min,
               children: [
                 const Padding(
                   padding: EdgeInsets.all(16.0),
                   child: Text(
                     'Playback',
                     style: TextStyle(
                       color: Colors.white,
                       fontSize: 18,
                       fontWeight: FontWeight.bold,
                     ),
                   ),
                 ),
                 SwitchListTile(
                   title: const Text('High Quality on Mobile Network', style: TextStyle(color: Colors.white)),
                   value: _settingsService.highQualityPlayback,
                   activeThumbColor: Colors.white,
                   activeTrackColor: Colors.blue,
                   onChanged: (val) {
                     _settingsService.setHighQuality(val);
                     setModalState(() {});
                   },
                 ),
                 const SizedBox(height: 16),
               ],
             );
           }
         );
      }
    );
  }

  void _showDataSavingSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF282828),
      builder: (context) {
         return StatefulBuilder(
           builder: (context, setModalState) {
             return Column(
               mainAxisSize: MainAxisSize.min,
               children: [
                 const Padding(
                   padding: EdgeInsets.all(16.0),
                   child: Text(
                     'Data Saving',
                     style: TextStyle(
                       color: Colors.white,
                       fontSize: 18,
                       fontWeight: FontWeight.bold,
                     ),
                   ),
                 ),
                 SwitchListTile(
                   title: const Text('Data saver', style: TextStyle(color: Colors.white)),
                   subtitle: const Text('Lowers audio quality to save data', style: TextStyle(color: Colors.white70)),
                   value: _settingsService.dataSaverEnabled,
                   activeThumbColor: Colors.white,
                   activeTrackColor: Colors.blue,
                   onChanged: (val) {
                     _settingsService.setDataSaver(val);
                     setModalState(() {});
                   },
                 ),
                 const SizedBox(height: 16),
               ],
             );
           }
         );
      }
    );
  }

  void _showDownloadSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF282828),
      builder: (context) {
         return StatefulBuilder(
           builder: (context, setModalState) {
             return Column(
               mainAxisSize: MainAxisSize.min,
               children: [
                 const Padding(
                   padding: EdgeInsets.all(16.0),
                   child: Text(
                     'Downloads and storage',
                     style: TextStyle(
                       color: Colors.white,
                       fontSize: 18,
                       fontWeight: FontWeight.bold,
                     ),
                   ),
                 ),
                 SwitchListTile(
                   title: const Text('Download over Wi-Fi only', style: TextStyle(color: Colors.white)),
                   value: _settingsService.downloadWifiOnly,
                   activeThumbColor: Colors.white,
                   activeTrackColor: Colors.blue,
                   onChanged: (val) {
                     _settingsService.setDownloadWifiOnly(val);
                     setModalState(() {});
                   },
                 ),
                 const SizedBox(height: 16),
               ],
             );
           }
         );
      }
    );
  }
  
  void _showNotificationSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF282828),
      builder: (context) {
         return StatefulBuilder(
           builder: (context, setModalState) {
             return Column(
               mainAxisSize: MainAxisSize.min,
               children: [
                 const Padding(
                   padding: EdgeInsets.all(16.0),
                   child: Text(
                     'Notifications',
                     style: TextStyle(
                       color: Colors.white,
                       fontSize: 18,
                       fontWeight: FontWeight.bold,
                     ),
                   ),
                 ),
                 SwitchListTile(
                   title: const Text('Allow notifications', style: TextStyle(color: Colors.white)),
                   value: _settingsService.notificationsEnabled,
                   activeThumbColor: Colors.white,
                   activeTrackColor: Colors.blue,
                   onChanged: (val) {
                     _settingsService.setNotificationsEnabled(val);
                     setModalState(() {});
                   },
                 ),
                 const SizedBox(height: 16),
               ],
             );
           }
         );
      }
    );
  }
}
