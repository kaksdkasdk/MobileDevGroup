import 'package:flutter/material.dart';
import '../classes/app_data.dart';
import '../classes/format.dart';
import '../classes/task_object.dart';
import '../widgets/animated_progress.dart';
import 'new_task.dart';
import 'task_details.dart';

// ===== TODAY'S SCHEDULE SCREEN =====
// Lists today's tasks in order. Tick a task to mark it done,
// tap it to see its details.
class TodaySchedule extends StatefulWidget {
  const TodaySchedule({super.key});

  @override
  State<TodaySchedule> createState() => _TodayScheduleState();
}

class _TodayScheduleState extends State<TodaySchedule> {
  Future<void> _openTask(TaskObject task) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TaskDetailsScreen(task: task)),
    );
    setState(() {}); // redraw in case it changed
  }

  Future<void> _addTask() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
          builder: (_) => NewTask(initialDay: DateTime.now())),
    );
    setState(() {});
  }

  void _toggleDone(TaskObject task, bool? value) {
    setState(() => task.done = value ?? false);
    AppData.saveTask(task);
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final List<TaskObject> tasks = AppData.tasksOn(now);
    final int doneCount = tasks.where((t) => t.done).length;
    final int plannedMinutes = tasks.fold(0, (sum, t) => sum + t.timeAllocated);

    return Scaffold(
      appBar: AppBar(title: const Text("Today's Schedule")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              // Summary at the top
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatDateLong(now),
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(tasks.isEmpty
                          ? 'Nothing planned yet'
                          : '$doneCount of ${tasks.length} done · '
                              '${formatMinutes(plannedMinutes)} planned'),
                      const SizedBox(height: 10),
                      AnimatedProgressBar(
                          value: tasks.isEmpty ? 0.0 : doneCount / tasks.length),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (tasks.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.event_available, size: 64, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('No tasks today. Tap "Add task" to plan your day.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),

              // One card per task
              for (final task in tasks) _taskCard(task, now),
            ],
          ),
        ),
      ),
    );
  }

  Widget _taskCard(TaskObject task, DateTime now) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DateTime start = taskStart(task);
    final DateTime end = taskEnd(task);
    final bool happeningNow =
        !task.done && !now.isBefore(start) && now.isBefore(end);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _openTask(task),
        leading: Checkbox(
          value: task.done,
          onChanged: (value) => _toggleDone(task, value),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: task.done ? TextDecoration.lineThrough : null,
            color: task.done ? Colors.grey : null,
          ),
        ),
        subtitle: Text(
          '${formatTime(start)} – ${formatTime(end)}'
          '${task.type.isEmpty ? '' : ' · ${task.type}'}'
          '${task.progrssBar ? ' · ${task.progress}%' : ''}',
        ),
        trailing: happeningNow
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('NOW',
                    style: TextStyle(
                        color: colors.onError,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}
