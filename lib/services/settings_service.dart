import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  late SharedPreferences _prefs;

  // Keys
  static const String _keyDataSaver = 'data_saver';
  static const String _keyHighQuality = 'high_quality_playback';
  static const String _keyDownloadWifi = 'download_wifi_only';
  static const String _keyNotifications = 'push_notifications';
  static const String _keyIsGuest = 'is_guest';
  static const String _keyGuestName = 'guest_name';

  // State
  bool _dataSaverEnabled = false;
  bool _highQualityPlayback = true;
  bool _downloadWifiOnly = true;
  bool _notificationsEnabled = true;
  bool _isGuest = false;
  String _guestName = '';

  bool get dataSaverEnabled => _dataSaverEnabled;
  bool get highQualityPlayback => _highQualityPlayback;
  bool get downloadWifiOnly => _downloadWifiOnly;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get isGuest => _isGuest;
  String get guestName => _guestName;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _dataSaverEnabled = _prefs.getBool(_keyDataSaver) ?? false;
    _highQualityPlayback = _prefs.getBool(_keyHighQuality) ?? true;
    _downloadWifiOnly = _prefs.getBool(_keyDownloadWifi) ?? true;
    _notificationsEnabled = _prefs.getBool(_keyNotifications) ?? true;
    _isGuest = _prefs.getBool(_keyIsGuest) ?? false;
    _guestName = _prefs.getString(_keyGuestName) ?? '';
    notifyListeners();
  }

  Future<void> setGuest(bool value, {String name = ''}) async {
    _isGuest = value;
    _guestName = name;
    await _prefs.setBool(_keyIsGuest, value);
    await _prefs.setString(_keyGuestName, name);
    notifyListeners();
  }

  Future<void> setDataSaver(bool value) async {
    _dataSaverEnabled = value;
    await _prefs.setBool(_keyDataSaver, value);
    notifyListeners();
  }

  Future<void> setHighQuality(bool value) async {
    _highQualityPlayback = value;
    await _prefs.setBool(_keyHighQuality, value);
    notifyListeners();
  }

  Future<void> setDownloadWifiOnly(bool value) async {
    _downloadWifiOnly = value;
    await _prefs.setBool(_keyDownloadWifi, value);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    await _prefs.setBool(_keyNotifications, value);
    notifyListeners();
  }
}
