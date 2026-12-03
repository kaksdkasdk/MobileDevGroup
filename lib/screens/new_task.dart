import 'package:flutter/material.dart';

const screenName = "New Task";

class NewTask extends StatelessWidget {
  const NewTask({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(screenName),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Team meeting',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Chip(
                          label: Text('Meeting'),
                        ),
                      ],
                    ),

                    const Divider(),

                    taskRow('Date', 'Thu, Dec 3, 2026'),
                    taskRow('Time', '9:00 – 10:00'),
                    taskRow('Allocated', '60 min'),
                    taskRow('Notification', '10 min before'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'NOTES',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Card(
              child: ListTile(
                title: Text(
                  'Bring the project outline and questions for the group.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget taskRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.grey),
          ),
          Text(value),
        ],
      ),
    );
  }
}
