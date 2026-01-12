import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task_model.dart';
import '../services/scheduler.dart';

class DayViewPage extends StatefulWidget {
  final DateTime? selected;
  DayViewPage({this.selected});

  @override
  _DayViewPageState createState() => _DayViewPageState();
}

class _DayViewPageState extends State<DayViewPage> {
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected ?? DateTime.now();
  }

  void _prev() =>
      setState(() => _selected = _selected.subtract(Duration(days: 1)));
  void _next() => setState(() => _selected = _selected.add(Duration(days: 1)));

  @override
  Widget build(BuildContext context) {
    final model = Provider.of<TaskModel>(context);
    // schedule for 1 day starting at selected day
    final sessions = SimpleScheduler.schedule(model.tasks, days: 1);
    final daySessions = sessions
        .where((s) =>
            s.start.day == _selected.day &&
            s.start.month == _selected.month &&
            s.start.year == _selected.year)
        .toList();

    return Scaffold(
      appBar: AppBar(
          title: Text(
              'Day view — ${_selected.toLocal().toString().split(' ')[0]}')),
      body: Column(
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: Icon(Icons.chevron_left), onPressed: _prev),
                Text(
                    '${_selected.year}-${_selected.month.toString().padLeft(2, '0')}-${_selected.day.toString().padLeft(2, '0')}',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                IconButton(icon: Icon(Icons.chevron_right), onPressed: _next),
              ],
            ),
          ),
          Expanded(
            child: daySessions.isEmpty
                ? Center(child: Text('No sessions scheduled for this day'))
                : ListView.separated(
                    itemCount: daySessions.length,
                    separatorBuilder: (_, __) => Divider(height: 1),
                    itemBuilder: (context, i) {
                      final s = daySessions[i];
                      final t = model.tasks.firstWhere((x) => x.id == s.taskId,
                          orElse: () =>
                              TaskItem(id: s.taskId, title: s.taskId));
                      return ListTile(
                        title: Text(t.title),
                        subtitle: Text(SimpleScheduler.prettySession(s)),
                        leading: Icon(Icons.timer),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
