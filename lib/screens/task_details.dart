import 'package:flutter/material.dart';
import '../classes/app_data.dart';
import '../classes/format.dart';
import '../classes/task_object.dart';
import '../widgets/animated_progress.dart';
import 'new_task.dart';

// ===== TASK SCREEN =====
// Shows one task's details. The user can mark it done, edit it, postpone it,
// update the progress of a long project, or delete it.
// Open it with:
//   Navigator.push(context, MaterialPageRoute(
//       builder: (_) => TaskDetailsScreen(task: myTask)));
class TaskDetailsScreen extends StatefulWidget {
  final TaskObject task;

  const TaskDetailsScreen({super.key, required this.task});

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  TaskObject get task => widget.task;

  String get _notificationText =>
      task.notification ? reminderText(task.notificationTime) : 'Off';

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Mark done / not done
  void _toggleDone() {
    setState(() {
      task.done = !task.done;
      if (task.done && task.progrssBar) task.progress = 100;
    });
    AppData.saveTask(task);
    _showMessage(task.done ? 'Marked as done' : 'Marked as not done');
  }

  // Move the task later by the default postpone length from Settings
  void _postpone() {
    final DateTime newStart = AppData.postponeTask(task);
    setState(() {});
    _showMessage(
        'Postponed ${AppData.defaultPostponeMinutes} min to ${formatTime(newStart)}');
  }

  // Opens the full editor (the New Task screen in edit mode)
  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NewTask(task: task)),
    );
    if (mounted) setState(() {});
  }

  // Asks first, then deletes the task
  Future<void> _delete() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    AppData.deleteTask(task);
    _showMessage('Task deleted');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DateTime start = taskStart(task);
    final DateTime end = taskEnd(task);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task'),
        actions: [
          IconButton(
            tooltip: 'Delete task',
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title and type tag
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                decoration: task.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          Chip(
                              label:
                                  Text(task.type.isEmpty ? 'Task' : task.type)),
                        ],
                      ),
                      if (task.done)
                        Text('Done ✓',
                            style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.bold)),
                      const Divider(height: 24),
                      _infoRow('Date', formatDateShort(start)),
                      _infoRow('Time', '${formatTime(start)} – ${formatTime(end)}'),
                      _infoRow('Allocated', formatMinutes(task.timeAllocated)),
                      _infoRow('Notification', _notificationText),
                    ],
                  ),
                ),
              ),

              // Progress (only for long projects)
              if (task.progrssBar) ...[
                const SizedBox(height: 20),
                Text('PROGRESS: ${task.progress}%',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        AnimatedProgressBar(value: task.progress / 100),
                        Slider(
                          value: task.progress.toDouble(),
                          min: 0,
                          max: 100,
                          divisions: 20,
                          label: '${task.progress}%',
                          onChanged: (value) =>
                              setState(() => task.progress = value.round()),
                          // Save when the user lets go
                          onChangeEnd: (_) => AppData.saveTask(task),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
              const Text('NOTES',
                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(task.notes.isEmpty ? 'No notes' : task.notes),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // Buttons at the bottom
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _toggleDone,
                  child: Text(task.done ? 'Mark not done' : 'Mark done'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _edit,
                      child: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _postpone,
                      child: const Text('Postpone'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // One line of info: label on the left, value on the right
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
