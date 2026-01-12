import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task_model.dart';
import '../services/scheduler.dart';

class SchedulePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = Provider.of<TaskModel>(context);
    final sessions = SimpleScheduler.schedule(model.tasks);

    return Scaffold(
      appBar: AppBar(title: Text('Schedule')),
      body: sessions.isEmpty
          ? Center(child: Text('No sessions scheduled yet'))
          : ListView.separated(
              itemCount: sessions.length,
              separatorBuilder: (_, __) => Divider(height: 1),
              itemBuilder: (context, i) {
                final s = sessions[i];
                final task = model.tasks.firstWhere((t) => t.id == s.taskId,
                    orElse: () => TaskItem(id: s.taskId, title: s.taskId));
                return ListTile(
                  title: Text(task.title),
                  subtitle: Text(SimpleScheduler.prettySession(s)),
                );
              },
            ),
    );
  }
}
