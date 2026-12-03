class TaskObject {
  var id = ''; // Firestore document id (empty until it is saved)
  var title = '';
  var type = '';
  var year = 0;
  var month = 0;
  var day = 0;
  var hour = 0;
  var minute = 0;
  var timeAllocated = 0;
  var notification = false;
  var notificationTime = 0;
  var progrssBar = false;
  var notes = '';
  var done = false;
  var progress = 0; // 0-100, used for long projects

  // Turns this task into data Firestore can save
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'type': type,
      'year': year,
      'month': month,
      'day': day,
      'hour': hour,
      'minute': minute,
      'timeAllocated': timeAllocated,
      'notification': notification,
      'notificationTime': notificationTime,
      'progrssBar': progrssBar,
      'notes': notes,
      'done': done,
      'progress': progress,
    };
  }

  // Builds a task from data loaded from Firestore
  static TaskObject fromMap(String id, Map<String, dynamic> data) {
    int readInt(String key) => (data[key] as num?)?.toInt() ?? 0;
    return TaskObject()
      ..id = id
      ..title = (data['title'] ?? '') as String
      ..type = (data['type'] ?? '') as String
      ..year = readInt('year')
      ..month = readInt('month')
      ..day = readInt('day')
      ..hour = readInt('hour')
      ..minute = readInt('minute')
      ..timeAllocated = readInt('timeAllocated')
      ..notification = (data['notification'] ?? false) as bool
      ..notificationTime = readInt('notificationTime')
      ..progrssBar = (data['progrssBar'] ?? false) as bool
      ..notes = (data['notes'] ?? '') as String
      ..done = (data['done'] ?? false) as bool
      ..progress = readInt('progress');
  }
}
