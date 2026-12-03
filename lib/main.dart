import 'package:flutter/material.dart';
import 'package:personal_calander/components/TimeTable.dart';
import 'screens/calander.dart';
import 'screens/new_task.dart';
import 'screens/settings.dart';
import 'screens/task_details.dart';
import 'screens/todo.dart';
import 'classes/app_data.dart';
import 'package:timeline_tile/timeline_tile.dart';


void main() {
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
      title: 'My Planner',
      theme: ThemeData(
        colorScheme: colors,
        appBarTheme: AppBarTheme(
          backgroundColor: colors.inversePrimary,
        
        ),
      ),
      home: const MyHomePage(title: 'My planner'),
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
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          // To-do screen
          IconButton(
            tooltip: 'Update Checklist',
            icon: const Icon(Icons.checklist),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TodoScreen(),
                ),
              );

              if (mounted) {
                setState(() {});
              }
            },
          ),

          // Add Task screen
          IconButton(
            tooltip: 'Add Task',
            icon: const Icon(Icons.event_note),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NewTask(),
              ),
            ),
          ),

          // Settings screen
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(),
              ),
            ),
          ),
        ],
      ),

      body: Column(
        children: [
          // Timeline
          Expanded(
            child: TimeTable(),
          ),

          // Bottom navigation buttons
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CalenderScreen(),
                    ),
                  ),
                  child: const Text('Calendar'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}