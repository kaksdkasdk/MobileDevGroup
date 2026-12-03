import 'package:flutter/material.dart';
import 'package:timeline_tile/timeline_tile.dart';
import '../classes/app_data.dart';

class TimeTable extends StatelessWidget {
  const TimeTable({super.key});

  @override
  Widget build(BuildContext context) {
    final tasks = AppData.todos.where((item) => !item.done).toList();

    return tasks.isEmpty
        ? const Center(
            child: Text('No pending tasks'),
          )
        : ListView.builder(
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];

              return TimelineTile(
                isFirst: index == 0,
                isLast: index == tasks.length - 1,
                indicatorStyle: const IndicatorStyle(
                  width: 25,
                  color: Colors.deepPurple,
                ),
                endChild: ListTile(
                  title: Text(task.title),
                ),
              );
            },
          );
  }
}