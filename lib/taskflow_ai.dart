// Minimal Dart helper to call the TaskFlow AI scheduling endpoint.
// Usage: TaskFlowAI.generateSchedule(apiUrl, apiKey, payload)

import 'dart:convert';
import 'package:http/http.dart' as http;

class TaskFlowAI {
  final String apiUrl;
  final String apiKey;

  TaskFlowAI({required this.apiUrl, required this.apiKey});

  /// payload should follow the schema described in prompt/taskflow_prompt.md
  Future<Map<String, dynamic>> generateSchedule(
      Map<String, dynamic> payload) async {
    final uri = Uri.parse(apiUrl + '/generate-schedule');
    final resp = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        // If you're using a bearer token, change accordingly
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode(payload),
    );

    if (resp.statusCode != 200) {
      throw Exception('API error ${resp.statusCode}: ${resp.body}');
    }

    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    return json;
  }

  /// Helper that builds a minimal payload from simpler inputs (convenience)
  static Map<String, dynamic> buildPayload({
    required List<Map<String, dynamic>> tasks,
    List<Map<String, dynamic>>? calendarEvents,
    List<Map<String, dynamic>>? availability,
    Map<String, dynamic>? userPreferences,
  }) {
    return {
      'tasks': tasks,
      'calendarEvents': calendarEvents ?? [],
      'availability': availability ?? [],
      'userPreferences': userPreferences ?? {},
    };
  }
}
