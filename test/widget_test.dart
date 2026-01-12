// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow_ai_example/main.dart';
import 'package:taskflow_ai_example/models/task_model.dart';

class _FakeStorage implements TaskStorageInterface {
  final List<Map<String, dynamic>> _data = [];
  @override
  Future<List<Map<String, dynamic>>> readTasks() async => _data;
  @override
  Future<void> saveTasks(List<Map<String, dynamic>> tasks) async {
    _data
      ..clear()
      ..addAll(tasks);
  }
}

void main() {
  testWidgets('App builds', (WidgetTester tester) async {
    final storage = _FakeStorage();
    await tester.pumpWidget(TaskFlowApp(storage: storage));
    expect(find.text('TaskFlow'), findsOneWidget);
  });
}
