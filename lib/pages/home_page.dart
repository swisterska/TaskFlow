import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import '../models/task_model.dart';
import 'add_task_page.dart';
import '../widgets/task_tile.dart';
import '../services/scheduler.dart';
import '../services/settings_service.dart';
import '../services/ai_service.dart';
import 'settings_page.dart';
import 'calendar_page.dart';
import 'schedule_page.dart';
import 'day_view_page.dart';
import '../utils/tag_presets.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _quickTitleController = TextEditingController();
  Set<String> _activeTagFilters = {};

  @override
  void dispose() {
    _quickTitleController.dispose();
    super.dispose();
  }

  void _performQuickAdd(TaskModel model) {
    final title = _quickTitleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Please enter a task title')));
      return;
    }

    final t = TaskItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        totalMinutes: 30);
    model.addTask(t);
    _quickTitleController.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Added "${t.title}"')));
  }

  Future<void> _onAIPlan(BuildContext context, TaskModel model) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(child: CircularProgressIndicator()));

    try {
      final st = SettingsService.instance?.settings ?? PlannerSettings();
      final computedMaxDaily =
          ((st.availableEndHour - st.availableStartHour) * 60) -
              st.dailyMealMinutes;
      final payload = {
        'tasks': model.tasks.map((t) => t.toJson()).toList(),
        'availability': [],
        'userPreferences': {
          'maxDailyWorkMinutes': (computedMaxDaily > 0) ? computedMaxDaily : 240
        }
      };

      final result = await AiService.generateSchedule(payload);
      Navigator.of(context).pop(); // close progress

      if (result.containsKey('parsed')) {
        final parsed = result['parsed'] as Map<String, dynamic>;
        final schedule = (parsed['schedule'] as List?) ?? [];
        final summary = parsed['summary'] as Map<String, dynamic>?;
        final warnings = (summary != null && summary['warnings'] is List)
            ? List<String>.from(summary['warnings'])
            : <String>[];

        showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) {
              final h = MediaQuery.of(context).size.height * 0.75;
              return SizedBox(
                  height: h,
                  child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('AI plan',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800)),
                            Row(children: [
                              IconButton(
                                  tooltip: 'Copy JSON',
                                  icon: Icon(Icons.copy),
                                  onPressed: () async {
                                    await Clipboard.setData(ClipboardData(
                                        text: JsonEncoder.withIndent('  ').convert(parsed)));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Copied JSON to clipboard')));
                                  }),
                              TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                        content: Text('Applied plan (prototype)')));
                                    // TODO: implement applying sessions into app schedule
                                  },
                                  child: Text('Apply'))
                            ])
                          ],
                        ),
                        SizedBox(height: 8),
                        if (summary != null) ...[
                          Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Total scheduled',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700)),
                                Text('${summary['totalScheduledMinutes'] ?? 0} min')
                              ]),
                          if (warnings.isNotEmpty)
                            Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: warnings
                                        .map((w) => Text('⚠ $w',
                                            style:
                                                TextStyle(color: Colors.orange)))
                                        .toList())),
                          Divider()
                        ],
                        Expanded(
                            child: ListView.separated(
                                itemBuilder: (c, i) {
                                  final s = schedule[i] as Map<String, dynamic>;
                                  final tid = s['taskId']?.toString() ?? 'task';
                                  final tObj = model.tasks.firstWhere(
                                      (x) => x.id == tid,
                                      orElse: () => TaskItem(id: tid, title: tid));
                                  final start = DateTime.tryParse(s['start'] ?? '') ;
                                  final end = DateTime.tryParse(s['end'] ?? '');
                                  final fmt = DateFormat('yyyy-MM-dd HH:mm');
                                  return ListTile(
                                    leading: Icon(Icons.schedule),
                                    title: Text(tObj.title),
                                    subtitle: Text(
                                      '${start != null ? fmt.format(start) : s['start']} → ${end != null ? fmt.format(end) : s['end']}',
                                    ),
                                    trailing: Text('${s['minutes'] ?? ''}m'),
                                  );
                                },
                                separatorBuilder: (_, __) => Divider(),
                                itemCount: schedule.length)),
                        SizedBox(height: 8)
                      ])));
            });
      } else {
        String message;
        if (result.containsKey('raw')) {
          message = result['raw'].toString();
        } else if (result.containsKey('error')) {
          message = 'AI server returned error: ${result['error']}';
        } else {
          message = 'No usable response from AI server.';
        }
        showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) {
              final h = MediaQuery.of(context).size.height * 0.6;
              return SizedBox(
                  height: h,
                  child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: SingleChildScrollView(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('AI plan',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                        SizedBox(height: 12),
                        Text(message),
                        SizedBox(height: 12),
                        Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: Text('Close')))
                      ]))));
            });
      }
    } catch (e) {
      Navigator.of(context).pop();
      final err = e.toString();
      // Show a detailed bottom sheet with troubleshooting tips instead of a short snackbar
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
      final h = MediaQuery.of(context).size.height * 0.6;
      return SizedBox(
        height: h,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('AI error',
              style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800)),
            SizedBox(height: 8),
            Text(err, style: TextStyle(color: Colors.redAccent)),
            SizedBox(height: 12),
            Text('Suggested steps:', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            Text('• Make sure you started the server in the `server/` folder (npm start).'),
            Text('• Ensure OPENAI_API_KEY is set in the server environment when using a real key.'),
            Text('• If testing on Android emulator, use 10.0.2.2:3000; on iOS/macOS use localhost:3000.'),
            SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Close')))
          ]),
          ),
        ));
      });
    }
  }

  void _showAISuggestions(BuildContext context, List tasks) {
    final suggestions = <String>[];
    if (tasks.isEmpty)
      suggestions.add('No tasks yet — add one to get suggestions.');
    for (final t in tasks.cast<TaskItem>()) {
      if ((t.pages ?? 0) > 0)
        suggestions.add('Split "${t.title}" into 30–45min reading sessions.');
      if (t.totalMinutes >= 120)
        suggestions
            .add('Consider breaking "${t.title}" into smaller milestones.');
    }

    showModalBottomSheet(
        context: context,
        builder: (_) => Container(
              padding: EdgeInsets.all(16),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AI suggestions',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    ...suggestions.map((s) => Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text('• $s'))),
                    SizedBox(height: 8),
                    Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text('Close')))
                  ]),
            ));
  }

  @override
  Widget build(BuildContext context) {
    final model = Provider.of<TaskModel>(context);
    final settings = SettingsService.instance?.settings ?? PlannerSettings();

    final sessions = SimpleScheduler.schedule(model.tasks, days: 3);
    final today = DateTime.now();
    final todaysSessions = sessions
        .where((s) =>
            s.start.year == today.year &&
            s.start.month == today.month &&
            s.start.day == today.day)
        .toList();
    final scheduledMinutesToday = todaysSessions.fold<int>(
        0, (acc, s) => acc + s.end.difference(s.start).inMinutes);
    final availableMinutes =
        ((settings.availableEndHour - settings.availableStartHour) * 60) -
            settings.dailyMealMinutes;

    final upcomingTasks = model.tasks.where((t) => !t.completed).toList()
      ..sort((a, b) {
        final da = a.dueDate?.millisecondsSinceEpoch ?? 9999999999999;
        final db = b.dueDate?.millisecondsSinceEpoch ?? 9999999999999;
        return da.compareTo(db);
      });

    // apply tag filters if any selected
    final filteredUpcoming = (_activeTagFilters.isEmpty)
        ? upcomingTasks
        : upcomingTasks.where((t) => t.tags.any((tg) => _activeTagFilters.contains(tg))).toList();

    final theme = Theme.of(context);

    // pastel gradients for friendly look
    final pastelGradients = [
      [Color(0xFFFFF0F5), Color(0xFFFFE6F0)], // pink
      [Color(0xFFE8F7FF), Color(0xFFDFF4FF)], // light blue
      [Color(0xFFEFF9E6), Color(0xFFF3FDEB)], // pale green
      [Color(0xFFFFF7E6), Color(0xFFFFF0D9)], // soft peach
      [Color(0xFFF5E8FF), Color(0xFFF0E6FF)], // lavender
    ];

    Widget tile(String label, IconData icon, VoidCallback onTap,
        {VoidCallback? onLongPress,
        int index = 0,
        Color? color,
        double iconSize = 20.0,
        double fontSize = 12.0}) {
      final g = pastelGradients[index % pastelGradients.length];
      final gradient = color != null
          ? LinearGradient(
              colors: [color.withOpacity(0.14), color.withOpacity(0.06)])
          : LinearGradient(
              colors: [g[0], g[1]],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight);
      return InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))
            ],
          ),
          padding: EdgeInsets.all(10),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: iconSize, color: theme.colorScheme.primary),
            SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontWeight: FontWeight.w700, fontSize: fontSize))
          ]),
        ),
      );
    }

    final maxWidth = MediaQuery.of(context).size.width - 24;
    // target tile max size
    final targetTile = 110.0;
    int desiredCols = (maxWidth / targetTile).floor();
    if (desiredCols < 2) desiredCols = 2;
    if (desiredCols > 4) desiredCols = 4;
    final crossCount = desiredCols;
    final spacing = 12.0;
    final itemWidth = (maxWidth - (crossCount - 1) * spacing) / crossCount;
    final tileSize = itemWidth.clamp(72.0, targetTile);

    // calendar badge: count sessions in next 7 days
    final next7 =
        DateTime(today.year, today.month, today.day).add(Duration(days: 7));
    final calendarBadge = sessions
        .where((s) =>
            s.start.isAfter(today.subtract(Duration(seconds: 1))) &&
            s.start.isBefore(next7))
        .length;

    final tiles = [
      tile(
          'Today',
          Icons.today_rounded,
          () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => DayViewPage(selected: DateTime.now()))),
          iconSize: 20,
          fontSize: 12),
      // calendar tile with small circular badge when there are upcoming sessions
      Builder(builder: (_) {
        final cal = tile(
            'Calendar',
            Icons.calendar_month_rounded,
            () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => CalendarPage())),
            iconSize: 20,
            fontSize: 12);
        if (calendarBadge > 0) {
          return Stack(children: [
            cal,
            Positioned(
                right: 8,
                top: 8,
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text('$calendarBadge',
                      style: TextStyle(color: Colors.white, fontSize: 11)),
                ))
          ]);
        }
        return cal;
      }),
      tile(
          'Schedule',
          Icons.schedule_rounded,
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => SchedulePage())),
          iconSize: 20,
          fontSize: 12),
      tile('AI', Icons.auto_fix_high_rounded, () => _onAIPlan(context, model),
          onLongPress: () => _showAISuggestions(context, model.tasks),
          iconSize: 20,
          fontSize: 12),
      tile(
          'Settings',
          Icons.settings_rounded,
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => SettingsPage())),
          iconSize: 20,
          fontSize: 12),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('TaskFlow')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: SingleChildScrollView(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
              Text('Hi! 🌟',
                style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w800)),
              SizedBox(height: 6),
              Text('You have a few plans for today — good luck!',
                style: TextStyle(color: Colors.grey[700]),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              )
                      ]),
                ),
              CircleAvatar(
                  radius: 22,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text('T',
                      style: TextStyle(
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.w700))),
            ]),
            SizedBox(height: 12),
            Text('Dashboard',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(children: [
                  Expanded(
                      child: TextField(
                          controller: _quickTitleController,
                          decoration: InputDecoration(
                              hintText: 'Quick add task title',
                              border: InputBorder.none),
                          onSubmitted: (_) => _performQuickAdd(model))),
                  SizedBox(width: 8),
                  ElevatedButton.icon(
                      icon: Icon(Icons.add_rounded),
                      label: Text('Add'),
                      onPressed: () => _performQuickAdd(model))
                ]),
              ),
            ),
            SizedBox(height: 12),
            Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: tiles
                    .map((w) =>
                        SizedBox(width: tileSize, height: tileSize, child: w))
                    .toList()),
            SizedBox(height: 16),
            Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(children: [
                      SizedBox(
                          width: 72,
                          height: 72,
                          child: Stack(alignment: Alignment.center, children: [
                            CircularProgressIndicator(
                                value: availableMinutes > 0
                                    ? (scheduledMinutesToday / availableMinutes)
                                        .clamp(0.0, 1.0)
                                    : 0.0,
                                strokeWidth: 8,
                                color: theme.colorScheme.primary),
                            Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                      '${(availableMinutes > 0 ? ((scheduledMinutesToday / availableMinutes) * 100).round() : 0)}%',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  Text('today',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[700]))
                                ])
                          ])),
                      SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
              Text(
                'Today — ${DateTime.now().toLocal().toString().split(' ')[0]}',
                style: TextStyle(fontWeight: FontWeight.w800),
                overflow: TextOverflow.ellipsis,
                maxLines: 1),
                            SizedBox(height: 6),
              Text(
                '$scheduledMinutesToday min scheduled • ${availableMinutes ~/ 60}h ${availableMinutes % 60}m available',
                style: TextStyle(color: Colors.grey[700]),
                overflow: TextOverflow.ellipsis,
                maxLines: 1),
                            SizedBox(height: 8),
                            if (todaysSessions.isEmpty)
                              Text('No sessions scheduled for today')
                            else
                              ...todaysSessions.take(3).map((s) {
                                final t = model.tasks.firstWhere(
                                    (x) => x.id == s.taskId,
                                    orElse: () => TaskItem(
                                        id: s.taskId, title: s.taskId));
                                return Padding(
                                    padding: const EdgeInsets.only(top: 6.0),
                                    child: Row(children: [
                                      Icon(Icons.play_arrow,
                                          size: 16,
                                          color: theme.colorScheme.primary),
                                      SizedBox(width: 8),
                                      Expanded(
                                          child: Text(t.title,
                                              overflow: TextOverflow.ellipsis)),
                                      Text(
                                          SimpleScheduler.prettySession(s)
                                              .split(' ')
                                              .sublist(1)
                                              .join(' '),
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600]))
                                    ]));
                              })
                          ])),
                    ]))),
            SizedBox(height: 12),
            Text('Upcoming tasks', style: TextStyle(fontWeight: FontWeight.w800)),
            SizedBox(height: 8),
            // Tag filter chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: presetTags.map((tag) {
                final active = _activeTagFilters.contains(tag);
                return FilterChip(
                  label: Text(tag),
                  selected: active,
                  onSelected: (v) => setState(() {
                    if (v)
                      _activeTagFilters.add(tag);
                    else
                      _activeTagFilters.remove(tag);
                  }),
                );
              }).toList(),
            ),
            SizedBox(height: 8),
            if (filteredUpcoming.isEmpty)
              Text('No upcoming tasks')
            else
              ...filteredUpcoming.take(8).map((t) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: TaskTile(
                      task: t,
                      onDelete: () => model.removeTask(t.id),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => AddTaskPage(editing: t)));
                      }))),
            SizedBox(height: 24),
          ]),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'home-fab',
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => AddTaskPage())),
        child: Icon(Icons.add),
      ),
    );
  }
}
