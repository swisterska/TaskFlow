import 'package:flutter/foundation.dart';

enum Priority { high, medium, low }

class TaskItem {
  String id;
  String title;
  String? description;
  Priority priority;
  int totalMinutes;
  int? pages; // optional: total pages to read for reading-type tasks
  int pagesPerHour; // estimated reading speed (pages/hour)
  DateTime? dueDate;
  DateTime? earliestStart;
  List<String> tags;
  bool completed;

  TaskItem({
    required this.id,
    required this.title,
    this.description,
    this.priority = Priority.medium,
    this.totalMinutes = 60,
    this.pages,
    this.pagesPerHour = 30,
    this.dueDate,
    this.earliestStart,
    this.tags = const [],
    this.completed = false,
  });

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        priority: Priority.values.firstWhere(
            (e) => describeEnum(e) == (json['priority'] ?? 'medium')),
        totalMinutes: json['totalMinutes'] ?? 60,
        pages: json['pages'] != null ? (json['pages'] as int) : null,
        pagesPerHour: json['pagesPerHour'] ?? 30,
        dueDate:
            json['dueDate'] != null ? DateTime.parse(json['dueDate']) : null,
        earliestStart: json['earliestStart'] != null
            ? DateTime.parse(json['earliestStart'])
            : null,
        tags: (json['tags'] as List?)?.map((e) => e as String).toList() ?? [],
        completed: json['completed'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'priority': describeEnum(priority),
        'totalMinutes': totalMinutes,
        'pages': pages,
        'pagesPerHour': pagesPerHour,
        'dueDate': dueDate?.toIso8601String(),
        'earliestStart': earliestStart?.toIso8601String(),
        'tags': tags,
        'completed': completed,
      };
}

abstract class TaskStorageInterface {
  Future<List<Map<String, dynamic>>> readTasks();
  Future<void> saveTasks(List<Map<String, dynamic>> tasks);
}

class TaskModel extends ChangeNotifier {
  final List<TaskItem> _tasks = [];
  final TaskStorageInterface storage;

  TaskModel(this.storage) {
    _load();
  }

  List<TaskItem> get tasks => List.unmodifiable(_tasks);

  Future<void> _load() async {
    final raw = await storage.readTasks();
    _tasks.clear();
    _tasks.addAll(raw.map((e) => TaskItem.fromJson(e)));
    notifyListeners();
  }

  Future<void> addTask(TaskItem t) async {
    _tasks.add(t);
    await storage.saveTasks(_tasks.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  Future<void> updateTask(TaskItem t) async {
    final idx = _tasks.indexWhere((e) => e.id == t.id);
    if (idx != -1) {
      _tasks[idx] = t;
      await storage.saveTasks(_tasks.map((e) => e.toJson()).toList());
      notifyListeners();
    }
  }

  Future<void> removeTask(String id) async {
    _tasks.removeWhere((e) => e.id == id);
    await storage.saveTasks(_tasks.map((e) => e.toJson()).toList());
    notifyListeners();
  }
}
