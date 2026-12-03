import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

const screenName = 'Calendar';


class CalenderScreen extends StatefulWidget {
  const CalenderScreen({super.key});

  @override
  State<CalenderScreen> createState() => _CalenderScreenState();
}

class _CalenderScreenState extends State<CalenderScreen> {
  DateTime today = DateTime.now();
  void _onDaySelected(DateTime day, DateTime focusedDay){
    setState(() {
      today = day;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(screenName)),
      body: content(),
    );
  }

  Widget content() {
    return Column(
      children: [
        Text('Selected Day = ${today.toString().split(" ")[0]}'),
        Container(
          child: TableCalendar(
            selectedDayPredicate: (day) => isSameDay(day, today),
            focusedDay: today,
            firstDay: DateTime.utc(2010, 10, 16),
            lastDay: DateTime.utc(2030, 3, 14),
            onDaySelected: _onDaySelected,
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, today),
          child: Text('View ${today.toString().split(" ")[0]} Planner'),
        ),
      ],
    );
  }
}