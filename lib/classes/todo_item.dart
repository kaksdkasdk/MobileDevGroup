// One item on the To-do list
class TodoItem {
  String id; // Firestore document id (empty until it is saved)
  String title;
  bool done;

  TodoItem(this.title, {this.done = false, this.id = ''});

  Map<String, dynamic> toMap() => {'title': title, 'done': done};

  static TodoItem fromMap(String id, Map<String, dynamic> data) {
    return TodoItem(
      (data['title'] ?? '') as String,
      done: (data['done'] ?? false) as bool,
      id: id,
    );
  }
}
