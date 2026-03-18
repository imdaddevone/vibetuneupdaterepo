import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateService {
  // GitHub Repository details
  static const String _owner = 'imdaddevone';
  static const String _repo = 'vibetuneupdaterepo';

  /// Check for updates and show dialog if one is available
  static Future<void> checkForUpdates(BuildContext context) async {
    try {
      // 1. Get current app version
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = _parseVersion(packageInfo.version);

      // 2. Fetch latest release from GitHub API
      final response = await http.get(
        Uri.parse('https://api.github.com/repos/$_owner/$_repo/releases/latest'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final latestTag = data['tag_name'] as String;
        final releaseNotes = data['body'] as String? ?? 'A new version is available!';
        final htmlUrl = data['html_url'] as String;
        
        // Find APK download link if available in assets
        String? apkUrl;
        final assets = data['assets'] as List<dynamic>?;
        if (assets != null) {
          for (var asset in assets) {
            final name = asset['name'] as String;
            if (name.toLowerCase().endsWith('.apk')) {
              apkUrl = asset['browser_download_url'] as String;
              break;
            }
          }
        }

        // Default to the GitHub release page if no direct APK link
        final downloadUrl = apkUrl ?? htmlUrl;

        final latestVersion = _parseVersion(latestTag);

        // 3. Compare versions
        if (_isNewerVersion(currentVersion, latestVersion)) {
          if (context.mounted) {
            _showUpdateDialog(context, latestTag, releaseNotes, downloadUrl);
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking for updates: $e');
    }
  }

  /// Convert 'v1.2.0' or '1.2.0' to a list of integers [1, 2, 0]
  static List<int> _parseVersion(String versionString) {
    String cleanStr = versionString.replaceAll(RegExp(r'[^0-9.]'), '');
    List<String> parts = cleanStr.split('.');
    
    // Ensure we have at least 3 parts (major.minor.patch)
    while (parts.length < 3) {
      parts.add('0');
    }
    
    return parts.map((e) => int.tryParse(e) ?? 0).toList();
  }

  /// Returns true if [latest] is strictly greater than [current]
  static bool _isNewerVersion(List<int> current, List<int> latest) {
    for (int i = 0; i < 3; i++) {
      if (latest[i] > current[i]) return true;
      if (latest[i] < current[i]) return false;
    }
    return false; // They are equal
  }

  /// Display a sleek Dialog prompting the user to update
  static void _showUpdateDialog(BuildContext context, String newVersion, String releaseNotes, String downloadUrl) {
    showDialog(
      context: context,
      barrierDismissible: false, // Force user to choose
      barrierColor: Colors.black87,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.system_update_rounded, color: Color(0xFF6C63FF), size: 28),
            const SizedBox(width: 10),
            Text(
              'Update Available',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'New version: $newVersion',
              style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  releaseNotes,
                  style: const TextStyle(color: Color(0xFFB0B0C0), fontSize: 14),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () async {
              final url = Uri.parse(downloadUrl);
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
              if (context.mounted) {
                 Navigator.of(context).pop();
              }
            },
            child: const Text('Update Now', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
