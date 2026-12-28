import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/progress_models.dart';

class ProgressStore {
  static const String _progressKey = 'noor_tarteel_progress_v1';
  static const String _settingsKey = 'noor_tarteel_settings_v1';

  Future<ChildProgress> loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    if (raw == null || raw.isEmpty) {
      return const ChildProgress();
    }
    try {
      final map = json.decode(raw) as Map<String, dynamic>;
      return ChildProgress.fromJson(map);
    } catch (_) {
      return const ChildProgress();
    }
  }

  Future<void> saveProgress(ChildProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, json.encode(progress.toJson()));
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return const AppSettings();
    }
    try {
      final map = json.decode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(map);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, json.encode(settings.toJson()));
  }
}
