import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PlannerSettings {
  int availableStartHour; // e.g. 8
  int availableEndHour; // e.g. 22
  int dailyMealMinutes; // total minutes reserved for meals
  int sleepHours; // typical sleep hours
  String?
      aiServerUrl; // optional override for AI server (e.g. http://localhost:3000)

  PlannerSettings({
    this.availableStartHour = 8,
    this.availableEndHour = 22,
    this.dailyMealMinutes = 90,
    this.sleepHours = 8,
    this.aiServerUrl,
  });

  Map<String, dynamic> toJson() => {
        'availableStartHour': availableStartHour,
        'availableEndHour': availableEndHour,
        'dailyMealMinutes': dailyMealMinutes,
        'sleepHours': sleepHours,
        'aiServerUrl': aiServerUrl,
      };

  factory PlannerSettings.fromJson(Map<String, dynamic> j) => PlannerSettings(
        availableStartHour: j['availableStartHour'] ?? 8,
        availableEndHour: j['availableEndHour'] ?? 22,
        dailyMealMinutes: j['dailyMealMinutes'] ?? 90,
        sleepHours: j['sleepHours'] ?? 8,
        aiServerUrl: j['aiServerUrl'],
      );
}

class SettingsService {
  static const _key = 'taskflow_settings_v1';
  final SharedPreferences _prefs;
  PlannerSettings settings;

  SettingsService._(this._prefs, this.settings);

  static SettingsService? _instance;

  static SettingsService? get instance => _instance;

  static Future<SettingsService> create() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    PlannerSettings s;
    if (raw == null || raw.isEmpty) {
      s = PlannerSettings();
      await prefs.setString(_key, jsonEncode(s.toJson()));
    } else {
      try {
        final Map<String, dynamic> j = jsonDecode(raw) as Map<String, dynamic>;
        s = PlannerSettings.fromJson(j);
      } catch (_) {
        s = PlannerSettings();
        await prefs.setString(_key, jsonEncode(s.toJson()));
      }
    }
    _instance = SettingsService._(prefs, s);
    return _instance!;
  }

  Future<void> save() async {
    await _prefs.setString(_key, jsonEncode(settings.toJson()));
  }
}
