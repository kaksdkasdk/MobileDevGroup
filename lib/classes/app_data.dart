import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'task_object.dart';
import 'todo_item.dart';

// Holds the app's data while it runs, and saves it to Firebase (Firestore).
//
// Firestore layout (each user has their own data):
//   users/{userId}/tasks/{id}      one document per task
//   users/{userId}/todos/{id}      one document per to-do
//   users/{userId}/settings/app    one document with the settings
//
// How to use it from any screen:
//   AppData.tasks                 the list of tasks
//   AppData.addTask(task)         add a new task (and save it)
//   AppData.saveTask(task)        save changes to a task
//   AppData.deleteTask(task)      delete a task
class AppData {
  AppData._();

  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // The logged-in user's id. Each user gets their own data in Firestore.
  static String _uid = '';

  static DocumentReference<Map<String, dynamic>> get _userRef =>
      _db.collection('users').doc(_uid);
  static CollectionReference<Map<String, dynamic>> get _tasksRef =>
      _userRef.collection('tasks');
  static CollectionReference<Map<String, dynamic>> get _todosRef =>
      _userRef.collection('todos');
  static DocumentReference<Map<String, dynamic>> get _settingsRef =>
      _userRef.collection('settings').doc('app');

  // ----- Connection problems -----
  // Lets any screen show a message (used in main.dart's MaterialApp)
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  // Holds a message when the database couldn't be loaded (null = all good).
  // The home page shows it in a banner with a Retry button.
  static final ValueNotifier<String?> loadProblem = ValueNotifier<String?>(null);

  // Shows a short message at the bottom of whatever screen is open
  static void _showProblem(String message) {
    messengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ----- Settings -----
  static bool notificationsEnabled = true;
  static int defaultReminderMinutes = 10;
  static int defaultPostponeMinutes = 15;
  static double dailyPlanHours = 8;

  // ----- Data -----
  static final List<TaskObject> tasks = [];
  static final List<TodoItem> todos = [];

  // ===== LOAD =====
  // Called right after the user logs in (in main.dart).
  static Future<void> load(String uid) async {
    clear();
    _uid = uid;
    try {
      // Settings
      final settingsDoc =
          await _settingsRef.get().timeout(const Duration(seconds: 10));
      final Map<String, dynamic>? s = settingsDoc.data();
      if (s != null) {
        notificationsEnabled = (s['notificationsEnabled'] ?? true) as bool;
        defaultReminderMinutes =
            (s['defaultReminderMinutes'] as num?)?.toInt() ?? 10;
        defaultPostponeMinutes =
            (s['defaultPostponeMinutes'] as num?)?.toInt() ?? 15;
        dailyPlanHours = (s['dailyPlanHours'] as num?)?.toDouble() ?? 8;
      }

      // Tasks
      final taskSnap = await _tasksRef.get().timeout(const Duration(seconds: 10));
      tasks
        ..clear()
        ..addAll(taskSnap.docs.map((d) => TaskObject.fromMap(d.id, d.data())));

      // To-dos
      final todoSnap = await _todosRef.get().timeout(const Duration(seconds: 10));
      todos
        ..clear()
        ..addAll(todoSnap.docs.map((d) => TodoItem.fromMap(d.id, d.data())));

      // First time ever (database is empty): add sample data
      if (tasks.isEmpty && todos.isEmpty) {
        await _addSampleData();
      }
      loadProblem.value = null; // loaded fine
    } catch (e) {
      // If Firebase can't be reached, keep the app working with sample data
      // and tell the user (the home page shows a banner with Retry).
      debugPrint('AppData.load failed: $e');
      if (tasks.isEmpty) tasks.addAll(_sampleTasks());
      if (todos.isEmpty) todos.addAll(_sampleTodos());
      loadProblem.value =
          "Can't reach the database right now. Showing sample data, "
          'and your changes may not be saved.';
    }

    _sortTasks();
  }

  // Tries loading again (used by the Retry button on the home page)
  static Future<void> reload() async {
    if (_uid.isEmpty) return;
    await load(_uid);
  }

  // Empties everything (used when the user logs out)
  static void clear() {
    _uid = '';
    loadProblem.value = null;
    tasks.clear();
    todos.clear();
    notificationsEnabled = true;
    defaultReminderMinutes = 10;
    defaultPostponeMinutes = 15;
    dailyPlanHours = 8;
  }

  // ===== TASKS =====
  static Future<void> addTask(TaskObject task) async {
    tasks.add(task);
    _sortTasks();
    await saveTask(task);
  }

  static Future<void> saveTask(TaskObject task) async {
    _sortTasks(); // keep tasks in time order (the time may have changed)
    try {
      if (task.id.isEmpty) {
        final doc = _tasksRef.doc(); // makes a new id
        task.id = doc.id;
        await doc.set(task.toMap());
      } else {
        await _tasksRef.doc(task.id).set(task.toMap());
      }
    } catch (e) {
      debugPrint('saveTask failed: $e');
      _showProblem("Couldn't save the task. Check your internet connection.");
    }
  }

  static Future<void> deleteTask(TaskObject task) async {
    tasks.remove(task);
    if (task.id.isEmpty) return;
    try {
      await _tasksRef.doc(task.id).delete();
    } catch (e) {
      debugPrint('deleteTask failed: $e');
      _showProblem("Couldn't delete the task. Check your internet connection.");
    }
  }

  // Moves a task later by the default postpone length from Settings.
  // Returns the new start time.
  static DateTime postponeTask(TaskObject task) {
    final DateTime newStart = DateTime(task.year, task.month, task.day,
            task.hour, task.minute)
        .add(Duration(minutes: defaultPostponeMinutes));
    task.year = newStart.year;
    task.month = newStart.month;
    task.day = newStart.day;
    task.hour = newStart.hour;
    task.minute = newStart.minute;
    saveTask(task);
    return newStart;
  }

  // Tasks on one day, sorted by start time
  static List<TaskObject> tasksOn(DateTime day) {
    return tasks
        .where((t) =>
            t.year == day.year && t.month == day.month && t.day == day.day)
        .toList();
  }

  // ===== TO-DOS =====
  static Future<void> saveTodo(TodoItem todo) async {
    try {
      if (todo.id.isEmpty) {
        final doc = _todosRef.doc();
        todo.id = doc.id;
        await doc.set(todo.toMap());
      } else {
        await _todosRef.doc(todo.id).set(todo.toMap());
      }
    } catch (e) {
      debugPrint('saveTodo failed: $e');
      _showProblem("Couldn't save the to-do. Check your internet connection.");
    }
  }

  static Future<void> deleteTodo(TodoItem todo) async {
    if (todo.id.isEmpty) return;
    try {
      await _todosRef.doc(todo.id).delete();
    } catch (e) {
      debugPrint('deleteTodo failed: $e');
      _showProblem("Couldn't delete the to-do. Check your internet connection.");
    }
  }

  // ===== SETTINGS =====
  static Future<void> saveSettings() async {
    try {
      await _settingsRef.set({
        'notificationsEnabled': notificationsEnabled,
        'defaultReminderMinutes': defaultReminderMinutes,
        'defaultPostponeMinutes': defaultPostponeMinutes,
        'dailyPlanHours': dailyPlanHours,
      });
    } catch (e) {
      debugPrint('saveSettings failed: $e');
      _showProblem("Couldn't save your settings. Check your internet connection.");
    }
  }

  // Removes every task and to-do marked done (here and in Firebase).
  // Returns how many were removed.
  static int clearCompleted() {
    final List<TaskObject> doneTasks = tasks.where((t) => t.done).toList();
    final List<TodoItem> doneTodos = todos.where((t) => t.done).toList();

    for (final task in doneTasks) {
      deleteTask(task);
    }
    for (final todo in doneTodos) {
      todos.remove(todo);
      deleteTodo(todo);
    }
    return doneTasks.length + doneTodos.length;
  }

  // ===== HELPERS =====
  static void _sortTasks() {
    tasks.sort((a, b) {
      final DateTime aStart = DateTime(a.year, a.month, a.day, a.hour, a.minute);
      final DateTime bStart = DateTime(b.year, b.month, b.day, b.hour, b.minute);
      return aStart.compareTo(bStart);
    });
  }

  static Future<void> _addSampleData() async {
    for (final task in _sampleTasks()) {
      await addTask(task);
    }
    for (final todo in _sampleTodos()) {
      todos.add(todo);
      await saveTodo(todo);
    }
  }

  static List<TaskObject> _sampleTasks() => [
        _sampleTask('Team meeting', 'Meeting', 9, 0, 60,
            'Bring the project outline and questions for the group.'),
        _sampleTask('Gym', 'Personal', 12, 30, 45, ''),
        _sampleTask('Report draft', 'Work', 14, 0, 90, '')
          ..progrssBar = true
          ..progress = 60,
        _sampleTask('Laundry', 'Chore', 17, 0, 30, ''),
      ];

  static List<TodoItem> _sampleTodos() => [
        TodoItem('Email professor'),
        TodoItem('Buy groceries'),
        TodoItem('Print assignment'),
        TodoItem('Call dentist'),
        TodoItem('Pay phone bill', done: true),
        TodoItem('Book gym slot', done: true),
      ];

  static TaskObject _sampleTask(String title, String type, int hour,
      int minute, int minutes, String notes) {
    final DateTime today = DateTime.now();
    return TaskObject()
      ..title = title
      ..type = type
      ..year = today.year
      ..month = today.month
      ..day = today.day
      ..hour = hour
      ..minute = minute
      ..timeAllocated = minutes
      ..notification = true
      ..notificationTime = 10
      ..notes = notes;
  }
}
