import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  bool _isBoldText = true;
  bool _isLoaded = false;

  ThemeMode get themeMode => _themeMode;
  bool get isBoldText => _isBoldText;
  bool get isLoaded => _isLoaded;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    final themeIndex = prefs.getInt('themeMode');
    if (themeIndex != null && themeIndex >= 0 && themeIndex < ThemeMode.values.length) {
      _themeMode = ThemeMode.values[themeIndex];
    }
    
    final isBold = prefs.getBool('isBoldText');
    if (isBold != null) {
      _isBoldText = isBold;
    }

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', mode.index);
  }

  Future<void> setBoldText(bool isBold) async {
    if (_isBoldText == isBold) return;
    _isBoldText = isBold;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isBoldText', isBold);
  }
}
