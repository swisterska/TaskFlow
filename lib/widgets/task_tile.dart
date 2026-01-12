import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../utils/tag_presets.dart';

class TaskTile extends StatelessWidget {
  final TaskItem task;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  const TaskTile({required this.task, this.onDelete, this.onTap, super.key});

  Color _colorForPriority(Priority p, BuildContext context) {
    switch (p) {
      case Priority.high:
        return Colors.redAccent.shade400;
      case Priority.medium:
        return Colors.orangeAccent.shade400;
      case Priority.low:
      default:
        return Colors.teal.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorForPriority(task.priority, context);
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color,
                child: Text(
                  task.title.isNotEmpty ? task.title[0].toUpperCase() : '?',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(task.title,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 16)),
                        ),
                        if (task.completed)
                          Icon(Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary,
                              size: 18),
                      ],
                    ),
                    if ((task.description ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6.0),
                        child: Text(task.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.grey[700])),
                      ),
                    SizedBox(height: 8),
                    // use Wrap so small screens don't overflow the Row
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('${task.totalMinutes} min',
                              style: TextStyle(fontSize: 12, color: color)),
                        ),
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(task.priority.name.toUpperCase(),
                              style: TextStyle(fontSize: 12, color: color)),
                        ),
                        if (task.dueDate != null)
                          Text(
                            'due ${task.dueDate!.toLocal().toString().split(' ')[0]}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                          ),
                        // Render tags as small chips
                        ...task.tags.map((tag) => Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: colorForTag(tag).withOpacity(0.25),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(tag,
                                  style: TextStyle(fontSize: 12, color: Colors.black87)),
                            ))
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                  icon: Icon(Icons.delete_outline),
                  onPressed: onDelete,
                  color: Colors.grey[700]),
            ],
          ),
        ),
      ),
    );
  }
}
