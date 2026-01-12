import 'package:intl/intl.dart';
import '../models/task_model.dart';
import 'settings_service.dart';

class Session {
  final String taskId;
  final DateTime start;
  final DateTime end;
  Session({required this.taskId, required this.start, required this.end});
}

/// Simple non-AI scheduler: orders tasks by priority and dueDate and
/// splits them into 60-minute sessions over the next N days using a
/// default daily availability window (evenings by default).
class SimpleScheduler {
  static List<Session> schedule(List<TaskItem> tasks,
      {int days = 7, int sessionMinutes = 60}) {
    final List<TaskItem> todo = List.from(tasks.where((t) => !t.completed));

    // Sorting by priority (high first), then by due date (earlier first)
    todo.sort((a, b) {
      final p = a.priority.index.compareTo(b.priority.index);
      if (p != 0) return p;
      final da = a.dueDate?.millisecondsSinceEpoch ?? 9999999999999;
      final db = b.dueDate?.millisecondsSinceEpoch ?? 9999999999999;
      return da.compareTo(db);
    });

    final now = DateTime.now();
    final List<Session> out = [];

    // working map of remaining minutes per task (don't mutate original objects)
    final Map<String, int> remaining = {};
    for (final t in todo) {
      int estimated = t.totalMinutes;
      if ((t.pages ?? 0) > 0) {
        // estimate minutes from pages using pagesPerHour
        final pages = t.pages!;
        final pph = t.pagesPerHour > 0 ? t.pagesPerHour : 30;
        final estFromPages = (pages / pph * 60).ceil();
        // prefer larger estimate so pages-based tasks get enough time
        estimated = estimated > 0
            ? (estimated >= estFromPages ? estimated : estFromPages)
            : estFromPages;
      }
      remaining[t.id] = estimated;
    }

    for (var d = 0; d < days; d++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: d));
      // availability window from settings if provided
      final s = SettingsService.instance?.settings;
      final startHour = s?.availableStartHour ?? 18;
      final endHour = s?.availableEndHour ?? 22;
      final startWindow = DateTime(day.year, day.month, day.day, startHour);
      final endWindow = DateTime(day.year, day.month, day.day, endHour);
      DateTime cursor = startWindow;
      final dailyAvailableMinutes =
          ((endHour - startHour) * 60) - (s?.dailyMealMinutes ?? 0);
      int scheduledToday = 0;

      while (cursor
          .add(Duration(minutes: sessionMinutes))
          .isBefore(endWindow.add(Duration(seconds: 1)))) {
        if (scheduledToday >= dailyAvailableMinutes) break;
        // find next task that still has minutes left
        final idx = todo.indexWhere((t) {
          final rem = remaining[t.id] ?? 0;
          return rem > 0 &&
              (t.earliestStart == null || !t.earliestStart!.isAfter(cursor));
        });
        if (idx == -1) break;
        final t = todo[idx];
        final rem = remaining[t.id] ?? 0;
        final take = sessionMinutes <= rem ? sessionMinutes : rem;
        final sessionEnd = cursor.add(Duration(minutes: take));
        out.add(Session(taskId: t.id, start: cursor, end: sessionEnd));
        remaining[t.id] = rem - take;
        scheduledToday += take;
        cursor = sessionEnd.add(Duration(minutes: 10)); // 10m break
      }
    }

    return out;
  }

  static String prettySession(Session s) {
    final fmt = DateFormat('yyyy-MM-dd HH:mm');
    return '${s.taskId}: ${fmt.format(s.start)} - ${fmt.format(s.end)}';
  }
}
