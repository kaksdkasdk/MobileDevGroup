import 'package:flutter/material.dart';
import '../classes/app_data.dart';
import '../classes/format.dart';
import '../classes/task_object.dart';

// ===== NEW TASK SCREEN =====
// Add a new task, or edit one that already exists.
//   New task:              const NewTask()
//   New task on a day:     NewTask(initialDay: someDate)
//   Edit a task:           NewTask(task: someTask)
class NewTask extends StatefulWidget {
  final DateTime? initialDay;
  final TaskObject? task;

  const NewTask({super.key, this.initialDay, this.task});

  @override
  State<NewTask> createState() => _NewTaskState();
}

class _NewTaskState extends State<NewTask> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;

  static const List<String> _defaultTypes = [
    'Meeting', 'Work', 'School', 'Personal', 'Chore', 'Other'
  ];
  static const List<int> _reminderOptions = [0, 5, 10, 15, 30, 60];

  // The type list (also keeps a custom type if the task being edited has one)
  late final List<String> _types = {
    ..._defaultTypes,
    if (widget.task != null && widget.task!.type.isNotEmpty) widget.task!.type,
  }.toList();

  late String _type;
  late DateTime _start;
  late double _minutes;
  late bool _notify;
  late int _remindBefore;
  late bool _longProject;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final TaskObject? t = widget.task;
    _titleController = TextEditingController(text: t?.title ?? '');
    _notesController = TextEditingController(text: t?.notes ?? '');

    if (t != null) {
      // Editing: fill in the task's current values
      _type = t.type.isEmpty ? 'Other' : t.type;
      _start = taskStart(t);
      _minutes = t.timeAllocated.clamp(5, 480).toDouble();
      _notify = t.notification;
      _remindBefore =
          _reminderOptions.contains(t.notificationTime) ? t.notificationTime : 10;
      _longProject = t.progrssBar;
    } else {
      // New task: start at the next full hour, use the defaults from Settings
      final DateTime day = widget.initialDay ?? DateTime.now();
      int hour = DateTime.now().hour + 1;
      if (hour > 23) hour = 23;
      _type = 'Meeting';
      _start = DateTime(day.year, day.month, day.day, hour);
      _minutes = 45;
      _notify = AppData.notificationsEnabled;
      _remindBefore = _reminderOptions.contains(AppData.defaultReminderMinutes)
          ? AppData.defaultReminderMinutes
          : 10;
      _longProject = false;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      _start = DateTime(
          picked.year, picked.month, picked.day, _start.hour, _start.minute);
    });
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    if (picked == null) return;
    setState(() {
      _start = DateTime(
          _start.year, _start.month, _start.day, picked.hour, picked.minute);
    });
  }

  // Saves the task to Firebase and closes the screen
  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final TaskObject task = widget.task ?? TaskObject();
    task
      ..title = _titleController.text.trim()
      ..type = _type
      ..year = _start.year
      ..month = _start.month
      ..day = _start.day
      ..hour = _start.hour
      ..minute = _start.minute
      ..timeAllocated = _minutes.round()
      ..notification = _notify
      ..notificationTime = _remindBefore
      ..progrssBar = _longProject
      ..notes = _notesController.text.trim();

    if (_isEditing) {
      AppData.saveTask(task);
    } else {
      AppData.addTask(task);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEditing ? 'Task updated' : 'Task added')),
    );
    Navigator.pop(context, task);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit task' : 'New task')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Task name
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Task',
                    hintText: 'e.g. Team meeting',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Please give the task a name'
                      : null,
                ),
                const SizedBox(height: 16),

                // Type
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _type,
                      isExpanded: true,
                      isDense: true,
                      items: _types
                          .map((type) => DropdownMenuItem<String>(
                                value: type,
                                child: Text(type),
                              ))
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _type = value ?? 'Other'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Date and start time
                const Text('Date and start time',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: Text(formatDateShort(_start)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.access_time, size: 18),
                        label: Text(formatTime(_start)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Time to allocate
                Text('Time to allocate: ${formatMinutes(_minutes.round())}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Slider(
                  value: _minutes,
                  min: 5,
                  max: 480,
                  divisions: 95,
                  label: formatMinutes(_minutes.round()),
                  onChanged: (value) => setState(() => _minutes = value),
                ),

                // Notify me
                SwitchListTile(
                  title: const Text('Notify me'),
                  subtitle: const Text('Shows a reminder before the task starts'),
                  value: _notify,
                  onChanged: (value) => setState(() => _notify = value),
                  contentPadding: EdgeInsets.zero,
                ),

                // Remind me
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Remind me',
                    border: OutlineInputBorder(),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _remindBefore,
                      isExpanded: true,
                      isDense: true,
                      items: _reminderOptions
                          .map((minutes) => DropdownMenuItem<int>(
                                value: minutes,
                                child: Text(reminderText(minutes)),
                              ))
                          .toList(),
                      // Turned off when "Notify me" is off
                      onChanged: _notify
                          ? (value) => setState(() => _remindBefore = value ?? 10)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Long project
                CheckboxListTile(
                  title: const Text('Long project (progress bar)'),
                  subtitle: const Text('Track how much of it is done'),
                  value: _longProject,
                  onChanged: (value) =>
                      setState(() => _longProject = value ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 8),

                // Notes
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(_isEditing ? 'Save changes' : 'Add'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
