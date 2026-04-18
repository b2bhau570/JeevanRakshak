import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

class AppController extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;
  bool _notificationsEnabled = true;
  bool _autoRefresh = true;
  bool _privacyMode = false;
  String _languageCode = 'en';
  bool _isInitializing = true;
  bool _firebaseReady = false;
  String? _firebaseError;
  SharedPreferences? _prefs;

  ThemeMode get themeMode => _themeMode;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get autoRefresh => _autoRefresh;
  bool get privacyMode => _privacyMode;
  String get languageCode => _languageCode;
  bool get isInitializing => _isInitializing;
  bool get firebaseReady => _firebaseReady;
  String? get firebaseError => _firebaseError;

  Locale get locale => Locale(_languageCode);

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    _prefs = await SharedPreferences.getInstance();
    _themeMode = ThemeMode.values[_prefs?.getInt('themeMode') ?? 1];
    _notificationsEnabled = _prefs?.getBool('notificationsEnabled') ?? true;
    _autoRefresh = _prefs?.getBool('autoRefresh') ?? true;
    _privacyMode = _prefs?.getBool('privacyMode') ?? false;
    _languageCode = _prefs?.getString('languageCode') ?? 'en';

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _firebaseReady = true;
      _firebaseError = null;
    } catch (error) {
      _firebaseReady = false;
      _firebaseError = error.toString();
    }

    _isInitializing = false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await _prefs?.setInt('themeMode', _themeMode.index);
    notifyListeners();
  }

  Future<void> setNotifications(bool value) async {
    _notificationsEnabled = value;
    await _prefs?.setBool('notificationsEnabled', value);
    notifyListeners();
  }

  Future<void> setAutoRefresh(bool value) async {
    _autoRefresh = value;
    await _prefs?.setBool('autoRefresh', value);
    notifyListeners();
  }

  Future<void> setPrivacyMode(bool value) async {
    _privacyMode = value;
    await _prefs?.setBool('privacyMode', value);
    notifyListeners();
  }

  Future<void> setLanguageCode(String value) async {
    _languageCode = value;
    await _prefs?.setString('languageCode', value);
    notifyListeners();
  }
}
