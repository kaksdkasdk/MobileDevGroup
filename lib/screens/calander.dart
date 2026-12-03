import 'package:flutter/material.dart';
import '../classes/app_data.dart';
import '../classes/format.dart';
import '../classes/task_object.dart';
import 'new_task.dart';
import 'task_details.dart';
import 'timeline.dart';

// ===== CALENDAR SCREEN =====
// A month calendar. Days with tasks have a dot. Tap a day to see its tasks,
// open its Timeline, or add a task for that day.
class CalenderScreen extends StatefulWidget {
  const CalenderScreen({super.key});

  @override
  State<CalenderScreen> createState() => _CalenderScreenState();
}

class _CalenderScreenState extends State<CalenderScreen> {
  late DateTime _month; // first day of the month being shown
  late DateTime _selected; // the day the user picked

  static const List<String> _weekdayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months));
  }

  Future<void> _openTask(TaskObject task) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TaskDetailsScreen(task: task)),
    );
    setState(() {});
  }

  Future<void> _openTimeline() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
          builder: (_) => TimelineScreen(initialDay: _selected)),
    );
    setState(() {});
  }

  Future<void> _addTask() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NewTask(initialDay: _selected)),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final List<TaskObject> dayTasks = AppData.tasksOn(_selected);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ----- Month picker: < November 2026 > -----
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _changeMonth(-1),
                  ),
                  Expanded(
                    child: Text(
                      '${kMonthsLong[_month.month - 1]} ${_month.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _changeMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ----- Weekday letters -----
              Row(
                children: [
                  for (final letter in _weekdayLetters)
                    Expanded(
                      child: Text(letter,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.grey)),
                    ),
                ],
              ),
              const SizedBox(height: 4),

              // ----- The days -----
              _monthGrid(),
              const SizedBox(height: 16),

              // ----- Tasks for the picked day -----
              Text(
                formatDateLong(_selected).toUpperCase(),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              const SizedBox(height: 8),
              // Fades between days when a new day is picked
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Column(
                  key: ValueKey(_selected),
                  children: dayTasks.isEmpty
                      ? [
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No tasks on this day',
                                style: TextStyle(color: Colors.grey)),
                          ),
                        ]
                      : [for (final task in dayTasks) _taskTile(task)],
                ),
              ),
              const SizedBox(height: 12),

              // ----- Buttons -----
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openTimeline,
                      icon: const Icon(Icons.timeline),
                      label: const Text('Timeline'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _addTask,
                      icon: const Icon(Icons.add),
                      label: const Text('Add task for this day'),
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

  // Builds the grid of days for the month
  Widget _monthGrid() {
    final int daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    // How many empty boxes before day 1 (weeks start on Sunday)
    final int emptyBoxes = DateTime(_month.year, _month.month, 1).weekday % 7;

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (int i = 0; i < emptyBoxes; i++) const SizedBox.shrink(),
        for (int d = 1; d <= daysInMonth; d++)
          _dayCell(DateTime(_month.year, _month.month, d)),
      ],
    );
  }

  // One day in the grid
  Widget _dayCell(DateTime day) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isSelected = sameDay(day, _selected);
    final bool isToday = sameDay(day, DateTime.now());
    final bool hasTasks = AppData.tasksOn(day).isNotEmpty;

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() => _selected = day),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? colors.primary : Colors.transparent,
          border: isToday && !isSelected
              ? Border.all(color: colors.primary, width: 2)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: TextStyle(
                fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? colors.onPrimary : null,
              ),
            ),
            // Dot when the day has tasks
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasTasks
                    ? (isSelected ? colors.onPrimary : colors.primary)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // One task in the list under the calendar
  Widget _taskTile(TaskObject task) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _openTask(task),
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: task.done ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text('${formatTime(taskStart(task))} · '
            '${formatMinutes(task.timeAllocated)}'
            '${task.type.isEmpty ? '' : ' · ${task.type}'}'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
