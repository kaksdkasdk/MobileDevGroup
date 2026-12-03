import 'package:flutter/material.dart';
import '../classes/app_data.dart';
import '../classes/task_object.dart';
import 'new_task.dart';
import 'task_details.dart';

// ===== TIMELINE SCREEN =====
// Shows one day's tasks as blocks on an hour-by-hour timeline.
// Open it for today:      const TimelineScreen()
// Open it for a set day:  TimelineScreen(initialDay: someDate)
class TimelineScreen extends StatefulWidget {
  final DateTime? initialDay;

  const TimelineScreen({super.key, this.initialDay});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  static const double _hourHeight = 70; // how tall one hour is on screen
  static const double _timeColumnWidth = 56; // width of the "9:00" labels

  static const List<String> _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday'
  ];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final DateTime start = widget.initialDay ?? DateTime.now();
    _day = DateTime(start.year, start.month, start.day); // date only
  }

  // ----- Changing the day -----
  void _changeDay(int days) {
    setState(() => _day = DateTime(_day.year, _day.month, _day.day + days));
  }

  Future<void> _pickDay() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _day = DateTime(picked.year, picked.month, picked.day));
    }
  }

  // ----- Opening other screens -----
  Future<void> _openTask(TaskObject task) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TaskDetailsScreen(task: task)),
    );
    setState(() {}); // redraw in case the task was changed or postponed
  }

  Future<void> _addTask() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NewTask(initialDay: _day)),
    );
    setState(() {}); // redraw in case a task was added
  }

  // ----- Text helpers -----
  String _dayTitle(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

  String _time(int hour, int minute) =>
      '$hour:${minute.toString().padLeft(2, '0')}';

  String _hoursAndMinutes(int totalMinutes) {
    final int h = totalMinutes ~/ 60;
    final int m = totalMinutes % 60;
    if (h == 0) return '$m min';
    if (m == 0) return '$h h';
    return '$h h $m min';
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<TaskObject> dayTasks = AppData.tasksOn(_day);

    // How much of the day is planned vs. the daily goal from Settings
    final int plannedMinutes =
        dayTasks.fold(0, (sum, t) => sum + t.timeAllocated);
    final int goalMinutes = (AppData.dailyPlanHours * 60).round();
    final double progress =
        goalMinutes == 0 ? 0.0 : (plannedMinutes / goalMinutes).clamp(0.0, 1.0).toDouble();

    // Which hours to show: at least 8:00 - 18:00, wider if tasks go outside
    int firstHour = 8;
    int lastHour = 18;
    for (final task in dayTasks) {
      final int endMinutes = task.hour * 60 + task.minute + task.timeAllocated;
      if (task.hour < firstHour) firstHour = task.hour;
      final int endHour = (endMinutes / 60).ceil();
      if (endHour > lastHour) lastHour = endHour;
    }
    if (lastHour > 24) lastHour = 24;
    final int hourCount = lastHour - firstHour;

    return Scaffold(
      appBar: AppBar(title: const Text('Timeline')),
      body: Column(
        children: [
          // ----- Day picker: < Thursday, Nov 19 > -----
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous day',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _changeDay(-1),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: _pickDay,
                    child: Text(
                      _dayTitle(_day),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next day',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _changeDay(1),
                ),
              ],
            ),
          ),

          // ----- Planned 3 h 15 min of 8 h -----
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Planned ${_hoursAndMinutes(plannedMinutes)} '
                  'of ${_hoursAndMinutes(goalMinutes)}',
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),

          if (dayTasks.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('No tasks planned for this day',
                  style: TextStyle(color: Colors.grey)),
            ),

          // ----- The hour-by-hour timeline -----
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 24),
              child: SizedBox(
                height: hourCount * _hourHeight + 12,
                child: Stack(
                  children: [
                    // Hour lines with labels
                    for (int i = 0; i <= hourCount; i++)
                      Positioned(
                        top: i * _hourHeight,
                        left: 0,
                        right: 0,
                        child: Row(
                          children: [
                            SizedBox(
                              width: _timeColumnWidth,
                              child: Text(
                                '${firstHour + i}:00',
                                style: TextStyle(
                                    fontSize: 12, color: colors.outline),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                  height: 1, color: colors.outlineVariant),
                            ),
                          ],
                        ),
                      ),

                    // Red "now" line (only on today)
                    if (_isToday) _nowLine(firstHour, lastHour),

                    // Task blocks
                    for (final task in dayTasks)
                      _taskBlock(task, firstHour, colors),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),

      // ----- Add task button -----
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
    );
  }

  bool get _isToday {
    final DateTime now = DateTime.now();
    return now.year == _day.year &&
        now.month == _day.month &&
        now.day == _day.day;
  }

  // A thin red line at the current time
  Widget _nowLine(int firstHour, int lastHour) {
    final DateTime now = DateTime.now();
    final double hoursFromTop = now.hour + now.minute / 60 - firstHour;
    if (hoursFromTop < 0 || now.hour >= lastHour) {
      return const SizedBox.shrink();
    }
    return Positioned(
      top: hoursFromTop * _hourHeight,
      left: _timeColumnWidth - 6,
      right: 0,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration:
                const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
          ),
          Expanded(child: Container(height: 2, color: Colors.red)),
        ],
      ),
    );
  }

  // One task drawn as a block at its time
  Widget _taskBlock(TaskObject task, int firstHour, ColorScheme colors) {
    final double hoursFromTop = task.hour + task.minute / 60 - firstHour;
    double height = task.timeAllocated / 60 * _hourHeight;
    if (height < 36) height = 36; // so short tasks are still readable

    return Positioned(
      top: hoursFromTop * _hourHeight + 1,
      left: _timeColumnWidth,
      right: 0,
      height: height - 2,
      child: Material(
        color: task.done
            ? colors.surfaceContainerHighest
            : colors.primaryContainer,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openTask(task),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Colored bar on the left side of the block
              Container(width: 4, color: colors.primary),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colors.onPrimaryContainer,
                          decoration:
                              task.done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (height >= 50)
                        Text(
                          '${_time(task.hour, task.minute)} · ${task.timeAllocated} min',
                          maxLines: 1,
                          style: TextStyle(
                              fontSize: 12, color: colors.onPrimaryContainer),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
