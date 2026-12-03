import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/calander.dart';
import 'screens/new_task.dart';
import 'screens/todays_schedule.dart';
import 'screens/login.dart';
import 'screens/settings.dart';
import 'screens/timeline.dart';
import 'screens/todo.dart';
import 'classes/app_data.dart';
import 'classes/format.dart';
import 'classes/task_object.dart';
import 'screens/task_details.dart';
import 'widgets/animated_progress.dart';

Future<void> main() async {
  // Connect to Firebase before the app starts
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );


  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(
      seedColor: Colors.deepPurple,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // Lets AppData show "couldn't save" messages on any screen
      scaffoldMessengerKey: AppData.messengerKey,
      title: 'DC Planner',
      theme: ThemeData(
        colorScheme: colors,
        appBarTheme: AppBarTheme(
          backgroundColor: colors.inversePrimary,
        
        ),
      ),
      // AuthGate shows the login page, or the app if someone is logged in
      home: const AuthGate(),
    );
  }
}

// Decides what to show:
//   nobody logged in  -> Login page
//   someone logged in -> load their data, then the home page
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }
        final User? user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }
        // The key makes it reload when a different user logs in
        return _LoadDataThenHome(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

// Loads the user's data from Firestore, then shows the home page
class _LoadDataThenHome extends StatefulWidget {
  final String uid;

  const _LoadDataThenHome({super.key, required this.uid});

  @override
  State<_LoadDataThenHome> createState() => _LoadDataThenHomeState();
}

class _LoadDataThenHomeState extends State<_LoadDataThenHome> {
  late final Future<void> _loading = AppData.load(widget.uid);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingScreen();
        }
        return const MyHomePage(title: 'DC Planner');
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});


  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  Timer? _timer; // checks reminders and refreshes "Happening now"
  final Set<String> _reminded = {}; // reminders already shown

  @override
  void initState() {
    super.initState();
    // Check right away, then every 30 seconds
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkReminders());
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkReminders();
      if (mounted) setState(() {}); // keeps "Happening now" up to date
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ===== REMINDERS =====
  // Shows a pop-up message when a task's reminder time comes
  // (for example "Gym starts in 10 min").
  void _checkReminders() {
    if (!AppData.notificationsEnabled) return;
    final DateTime now = DateTime.now();

    for (final TaskObject task in AppData.tasksOn(now)) {
      if (task.done || !task.notification) continue;

      final DateTime start = taskStart(task);
      final DateTime remindAt =
          start.subtract(Duration(minutes: task.notificationTime));
      final bool timeToRemind = !now.isBefore(remindAt) &&
          now.isBefore(start.add(const Duration(minutes: 5)));
      if (!timeToRemind) continue;

      // Only remind once per task (per start time)
      final String key = '${identityHashCode(task)}-$start';
      if (_reminded.contains(key)) continue;
      _reminded.add(key);

      final int minutesLeft = start.difference(now).inMinutes;
      final String message = minutesLeft <= 0
          ? '${task.title} is starting now'
          : '${task.title} starts in $minutesLeft min (${formatTime(start)})';

      AppData.messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.notifications_active, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(label: 'Open', onPressed: () => _open(
              TaskDetailsScreen(task: task))),
        ),
      );
    }
  }

  // Opens a screen, then redraws the home page when coming back
  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) setState(() {});
  }

  void _postpone(TaskObject task) {
    final DateTime newStart = AppData.postponeTask(task);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('${task.title} moved to ${formatTime(newStart)}')),
    );
  }

  void _toggleNotification(TaskObject task) {
    setState(() => task.notification = !task.notification);
    AppData.saveTask(task);
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final List<TaskObject> today =
        AppData.tasksOn(now).where((t) => !t.done).toList();

    // Tasks going on right now
    final List<TaskObject> happening = today
        .where((t) => !now.isBefore(taskStart(t)) && now.isBefore(taskEnd(t)))
        .toList();
    // Tasks later today
    final List<TaskObject> upcoming =
        today.where((t) => taskStart(t).isAfter(now)).toList();
    // Long projects that aren't finished
    final List<TaskObject> longProjects =
        AppData.tasks.where((t) => t.progrssBar && !t.done).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'To-do',
            icon: const Icon(Icons.checklist),
            onPressed: () => _open(const TodoScreen()),
          ),
          IconButton(
            tooltip: 'Timeline',
            icon: const Icon(Icons.timeline),
            onPressed: () => _open(const TimelineScreen()),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => _open(const SettingsScreen()),
          ),
        ],
      ),
      body: Column(
        children: [
          // Shows a warning with a Retry button if the database couldn't load
          ValueListenableBuilder<String?>(
            valueListenable: AppData.loadProblem,
            builder: (context, problem, _) {
              if (problem == null) return const SizedBox.shrink();
              return MaterialBanner(
                leading: const Icon(Icons.cloud_off),
                content: Text(problem),
                actions: [
                  TextButton(
                    onPressed: () async {
                      await AppData.reload();
                      if (mounted) setState(() {});
                    },
                    child: const Text('Retry'),
                  ),
                ],
              );
            },
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(formatDateLong(now),
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    Text(
                      today.isEmpty
                          ? 'Nothing left to do today 🎉'
                          : '${today.length} task${today.length == 1 ? '' : 's'} left today',
                      style: const TextStyle(color: Colors.grey),
                    ),

                    // ----- HAPPENING NOW -----
                    _sectionTitle('HAPPENING NOW'),
                    if (happening.isEmpty)
                      _emptyCard('Nothing happening right now')
                    else
                      for (final task in happening) _happeningCard(task, now),

                    // ----- UPCOMING -----
                    _sectionTitle('UPCOMING'),
                    if (upcoming.isEmpty)
                      _emptyCard('No more tasks today')
                    else
                      for (final task in upcoming) _upcomingCard(task),

                    // ----- LONG PROJECTS -----
                    if (longProjects.isNotEmpty) ...[
                      _sectionTitle('LONG PROJECTS'),
                      for (final task in longProjects) _projectCard(task),
                    ],

                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => _open(const SettingsScreen()),
                      icon: const Icon(Icons.notifications_outlined),
                      label: const Text('Manage notifications'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),

      // Main buttons at the bottom
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _open(const TodaySchedule()),
                  icon: const Icon(Icons.today),
                  label: const Text('Today'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _open(const CalenderScreen()),
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Calendar'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _open(const NewTask()),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===== SMALL BUILDING BLOCKS =====

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(text,
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
    );
  }

  Widget _emptyCard(String text) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }

  Widget _typeChip(String type) {
    if (type.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(type, style: const TextStyle(fontSize: 12)),
    );
  }

  // The task going on right now, with how much of its time has passed
  Widget _happeningCard(TaskObject task, DateTime now) {
    final DateTime start = taskStart(task);
    final DateTime end = taskEnd(task);
    final int total = end.difference(start).inMinutes;
    final int passed = now.difference(start).inMinutes;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(TaskDetailsScreen(task: task)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(task.title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  _typeChip(task.type),
                ],
              ),
              const SizedBox(height: 4),
              Text('${formatTime(start)} – ${formatTime(end)}'
                  '${task.notification ? ' · notification on' : ''}'),
              const SizedBox(height: 10),
              AnimatedProgressBar(value: total == 0 ? 1.0 : passed / total),
            ],
          ),
        ),
      ),
    );
  }

  // A task later today, with a bell to turn its reminder on/off and Postpone
  Widget _upcomingCard(TaskObject task) {
    final DateTime start = taskStart(task);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(TaskDetailsScreen(task: task)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(task.title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  _typeChip(task.type),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${formatTime(start)} · '
                '${task.notification ? 'reminder ${reminderText(task.notificationTime).toLowerCase()}' : 'no reminder'}',
                style: const TextStyle(color: Colors.grey),
              ),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _toggleNotification(task),
                    icon: Icon(task.notification
                        ? Icons.notifications_active
                        : Icons.notifications_off_outlined),
                    label: Text(task.notification
                        ? 'Notification set'
                        : 'Notification off'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _postpone(task),
                    child: const Text('Postpone'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // A long project with its progress bar
  Widget _projectCard(TaskObject task) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(TaskDetailsScreen(task: task)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(task.title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  Text('${task.progress}%',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 10),
              AnimatedProgressBar(value: task.progress / 100),
            ],
          ),
        ),
      ),
    );
  }
}
