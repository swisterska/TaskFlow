import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/task_model.dart';
import '../utils/tag_presets.dart';

class AddTaskPage extends StatefulWidget {
  final TaskItem? editing;
  AddTaskPage({this.editing});

  @override
  _AddTaskPageState createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();
  late String _title;
  String? _description;
  Priority _priority = Priority.medium;
  int _minutes = 60;
  int? _pages;
  int _pagesPerHour = 30;
  DateTime? _dueDate;
  final TextEditingController _tagController = TextEditingController();
  Set<String> _selectedTags = {};

  @override
  void initState() {
    super.initState();
    if (widget.editing != null) {
      _title = widget.editing!.title;
      _description = widget.editing!.description;
      _priority = widget.editing!.priority;
      _minutes = widget.editing!.totalMinutes;
      _pages = widget.editing!.pages;
      _pagesPerHour = (widget.editing!.pagesPerHour as int?) ?? 30;
      _dueDate = widget.editing!.dueDate;
  _selectedTags = Set.from(widget.editing!.tags);
    } else {
      _title = '';
    }
  }

  @override
  void dispose() {
    _tagController.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final model = Provider.of<TaskModel>(context, listen: false);
    if (widget.editing != null) {
      final updated = TaskItem(
        id: widget.editing!.id,
        title: _title,
        description: _description,
        priority: _priority,
        totalMinutes: _minutes,
        pages: _pages,
        pagesPerHour: _pagesPerHour,
        dueDate: _dueDate,
        tags: _selectedTags.toList(),
      );
      await model.updateTask(updated);
    } else {
      final id = Uuid().v4();
      final t = TaskItem(
        id: id,
        title: _title,
        description: _description,
        priority: _priority,
        totalMinutes: _minutes,
        pages: _pages,
        pagesPerHour: _pagesPerHour,
        dueDate: _dueDate,
        tags: _selectedTags.toList(),
      );
      await model.addTask(t);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.editing != null ? 'Edit Task' : 'Add Task')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                initialValue: _title,
                decoration: InputDecoration(labelText: 'Title'),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                onSaved: (v) => _title = v!,
              ),
              TextFormField(
                initialValue: _description,
                decoration: InputDecoration(labelText: 'Description'),
                onSaved: (v) => _description = v,
              ),
              DropdownButtonFormField<Priority>(
                value: _priority,
                items: Priority.values
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _priority = v ?? Priority.medium),
                decoration: InputDecoration(labelText: 'Priority'),
              ),
              TextFormField(
                initialValue: _minutes.toString(),
                decoration: InputDecoration(labelText: 'Estimated minutes'),
                keyboardType: TextInputType.number,
                validator: (v) => (v == null || int.tryParse(v) == null)
                    ? 'Enter minutes'
                    : null,
                onSaved: (v) => _minutes = int.parse(v!),
              ),
              SizedBox(height: 12),
              // Tags picker
              Text('Tags', style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: presetTags.map((tag) {
                  final sel = _selectedTags.contains(tag);
                  return ChoiceChip(
                    label: Text(tag),
                    selected: sel,
                    onSelected: (v) => setState(() {
                      if (v)
                        _selectedTags.add(tag);
                      else
                        _selectedTags.remove(tag);
                    }),
                  );
                }).toList(),
              ),
              SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _tagController,
                    decoration: InputDecoration(hintText: 'Add custom tag'),
                    onFieldSubmitted: (v) {
                      final t = v.trim();
                      if (t.isNotEmpty) {
                        setState(() {
                          _selectedTags.add(t);
                          _tagController.clear();
                        });
                      }
                    },
                  ),
                ),
                IconButton(
                    onPressed: () {
                      final t = _tagController.text.trim();
                      if (t.isNotEmpty) {
                        setState(() {
                          _selectedTags.add(t);
                          _tagController.clear();
                        });
                      }
                    },
                    icon: Icon(Icons.add))
              ]),
              TextFormField(
                initialValue: _pages?.toString(),
                decoration: InputDecoration(labelText: 'Pages (optional)'),
                keyboardType: TextInputType.number,
                validator: (v) =>
                    (v != null && v.isNotEmpty && int.tryParse(v) == null)
                        ? 'Enter pages as number'
                        : null,
                onSaved: (v) =>
                    _pages = (v == null || v.isEmpty) ? null : int.parse(v),
              ),
              TextFormField(
                initialValue: _pagesPerHour.toString(),
                decoration:
                    InputDecoration(labelText: 'Reading speed (pages/hour)'),
                keyboardType: TextInputType.number,
                validator: (v) => (v == null || int.tryParse(v) == null)
                    ? 'Enter number'
                    : null,
                onSaved: (v) => _pagesPerHour = int.parse(v!),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(_dueDate == null
                        ? 'No deadline'
                        : 'Deadline: ${_dueDate!.toLocal().toString().split(' ')[0]}'),
                  ),
                  TextButton(
                      onPressed: () async {
                        final dt = await showDatePicker(
                            context: context,
                            initialDate: _dueDate ?? DateTime.now(),
                            firstDate:
                                DateTime.now().subtract(Duration(days: 365)),
                            lastDate: DateTime.now().add(Duration(days: 3650)));
                        if (dt != null) setState(() => _dueDate = dt);
                      },
                      child: Text('Pick deadline'))
                ],
              ),
              SizedBox(height: 20),
              ElevatedButton(onPressed: _save, child: Text('Save'))
            ],
          ),
        ),
      ),
    );
  }
}
