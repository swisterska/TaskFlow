import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../services/scheduler.dart';
import 'day_view_page.dart';

class CalendarPage extends StatefulWidget {
  @override
  _CalendarPageState createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _visible = DateTime.now();
  DateTime? _selectedDay = DateTime.now();
  // scale state not required; InteractiveViewer handles it

  void _prevMonth() {
    setState(() => _visible = DateTime(_visible.year, _visible.month - 1, 1));
  }

  void _nextMonth() {
    setState(() => _visible = DateTime(_visible.year, _visible.month + 1, 1));
  }

  @override
  Widget build(BuildContext context) {
    final model = Provider.of<TaskModel>(context);
    final tasks = model.tasks;

    final first = DateTime(_visible.year, _visible.month, 1);
    final daysInMonth = DateTime(_visible.year, _visible.month + 1, 0).day;
    final startWeekday = first.weekday; // 1=Mon..7=Sun

    // compute set of days that have tasks (dueDate or earliestStart)
    final Set<int> marked = {};
    for (final t in tasks) {
      final d = t.dueDate;
      if (d != null && d.year == _visible.year && d.month == _visible.month) {
        marked.add(d.day);
      }
      final es = t.earliestStart;
      if (es != null &&
          es.year == _visible.year &&
          es.month == _visible.month) {
        marked.add(es.day);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
            '${_visible.year} - ${_visible.month.toString().padLeft(2, '0')}'),
        actions: [
          IconButton(icon: Icon(Icons.chevron_left), onPressed: _prevMonth),
          IconButton(icon: Icon(Icons.chevron_right), onPressed: _nextMonth),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text('Pinch to zoom the month view',
                style: TextStyle(color: Colors.grey[600])),
          ),
          Expanded(
            child: InteractiveViewer(
              panEnabled: true,
              scaleEnabled: true,
              minScale: 0.8,
              maxScale: 2.2,
              child: _buildGrid(context, startWeekday, daysInMonth, marked),
            ),
          ),
          // selected day details panel
          if (_selectedDay != null) _buildSelectedDayPanel(context, _selectedDay!, tasks),
        ],
      ),
    );
  }

  Widget _buildSelectedDayPanel(BuildContext context, DateTime day, List tasks) {
    // compute sessions covering next 30 days and filter by selected day
    final sess = SimpleScheduler.schedule(tasks.cast<TaskItem>(), days: 30);
    final sessionsForDay = sess.where((s) =>
        s.start.year == day.year && s.start.month == day.month && s.start.day == day.day).toList();

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Schedule for ${day.toLocal().toString().split(' ')[0]}', style: TextStyle(fontWeight: FontWeight.w800)),
            TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DayViewPage(selected: day))), child: Text('Show full day'))
          ]),
          SizedBox(height: 8),
          if (sessionsForDay.isEmpty)
            Text('No scheduled sessions for this day')
          else
            ...sessionsForDay.map((s) {
              final t = tasks.cast<TaskItem>().firstWhere((x) => x.id == s.taskId, orElse: () => TaskItem(id: s.taskId, title: s.taskId));
              final start = s.start;
              final end = s.end;
              final fmt = DateFormat('HH:mm');
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(children: [
                  Icon(Icons.play_arrow, size: 18, color: Theme.of(context).colorScheme.primary),
                  SizedBox(width: 8),
                  Expanded(child: Text(t.title)),
                  Text('${fmt.format(start)} - ${fmt.format(end)}', style: TextStyle(color: Colors.grey[600]))
                ]),
              );
            }).take(8).toList(),
        ]),
      ),
    );
  }

  Widget _buildGrid(BuildContext context, int startWeekday, int daysInMonth,
      Set<int> marked) {
    // build a 7-column grid with leading blanks for startWeekday
    // rows computed implicitly

    List<Widget> cells = [];
    // weekday headers
    final headers = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (final h in headers)
      cells.add(Center(
          child: Text(h, style: TextStyle(fontWeight: FontWeight.w600))));

    // leading blanks
    for (var i = 0; i < startWeekday - 1; i++) cells.add(Container());

    for (var d = 1; d <= daysInMonth; d++) {
      final has = marked.contains(d);
      cells.add(_dayCell(context, d, has));
    }

    // pad end
    while (cells.length % 7 != 0) cells.add(Container());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: GridView.count(
        crossAxisCount: 7,
        childAspectRatio: 1.2,
        physics: NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        children: cells,
      ),
    );
  }

  Widget _dayCell(BuildContext context, int day, bool marked) {
    final date = DateTime(_visible.year, _visible.month, day);
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => DayViewPage(selected: date))),
      child: Container(
        margin: EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: marked
              ? Theme.of(context).colorScheme.primary.withOpacity(0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          children: [
            Center(
                child: Text(day.toString(),
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
            if (marked)
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
