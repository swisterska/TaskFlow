import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/task_model.dart';

class TaskStorage implements TaskStorageInterface {
  static const _key = 'taskflow_tasks_v1';
  final SharedPreferences _prefs;

  TaskStorage._(this._prefs);

  static Future<TaskStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    final ts = TaskStorage._(prefs);
    // Seed example tasks if storage empty to make the demo nicer
    final existing = await ts.readTasks();
    if (existing.isEmpty) {
      final sample = [
        {
          'id': 'sample-1',
          'title': 'Read 50 pages — Exam prep',
          'description': 'Daily reading to finish book before the exam',
          'priority': 'high',
          'totalMinutes': 120,
          'completed': false
        },
        {
          'id': 'sample-2',
          'title': 'Workout',
          'description': '30 minutes cardio',
          'priority': 'medium',
          'totalMinutes': 30,
          'completed': false
        },
        {
          'id': 'sample-3',
          'title': 'Grocery shopping',
          'description': 'Buy ingredients for the week',
          'priority': 'low',
          'totalMinutes': 60,
          'completed': false
        }
      ];
      await ts.saveTasks(sample);
    }
    return ts;
  }

  @override
  Future<List<Map<String, dynamic>>> readTasks() async {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> parsed = jsonDecode(raw) as List<dynamic>;
    return parsed.cast<Map<String, dynamic>>();
  }

  @override
  Future<void> saveTasks(List<Map<String, dynamic>> tasks) async {
    final raw = jsonEncode(tasks);
    await _prefs.setString(_key, raw);
  }
}

// Adapter so TaskModel can receive either TaskStorage or any other implementation
class TaskStorageAdapter implements TaskStorageInterface {
  final TaskStorage _impl;
  TaskStorageAdapter(this._impl);

  @override
  Future<List<Map<String, dynamic>>> readTasks() => _impl.readTasks();

  @override
  Future<void> saveTasks(List<Map<String, dynamic>> tasks) =>
      _impl.saveTasks(tasks);
}
