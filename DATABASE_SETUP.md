# DC Planner – Database Setup

DC Planner uses **Firebase** as its live cloud database:

- **Cloud Firestore** stores each user's tasks, to-dos and settings.
- **Firebase Authentication** (email + password) gives every user their own account and their own data.

Firebase project: **dc-planner** (Spark / free plan, Firestore location `northamerica-northeast2` – Toronto).

---

## 1. Running the app (teammates / instructor)

The project is already connected to Firebase, so no setup is needed:

```
flutter pub get
flutter run -d chrome        # or pick an Android emulator / phone
```

The connection settings are in `lib/firebase_options.dart` (made by `flutterfire configure`).

---

## 2. Setting up Firebase from scratch

Only needed to connect the app to a **new** Firebase project.

1. **Create the project** at https://console.firebase.google.com (Google Analytics not needed).
2. **Create the database:** Databases & Storage → Firestore → Create database → Standard edition → pick a location → Create.
3. **Turn on login:** Security → Authentication → Get started → Sign-in method → Email/Password → Enable → Save.
4. **Add the security rules:** Firestore → Rules → paste the rules from section 4 → Publish.
5. **Install the tools (one time):**
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
6. **Connect the app** (inside the project folder):
   ```
   flutter pub add firebase_core cloud_firestore firebase_auth
   dart pub global run flutterfire_cli:flutterfire configure
   ```
   Pick the Firebase project and the platforms (android, web). This creates `lib/firebase_options.dart`.

---

## 3. How the data is stored

Every user has their own folder, named after their login id:

```
users/{userId}/
    tasks/{taskId}      one document per task
    todos/{todoId}      one document per to-do
    settings/app        one document with the user's settings
```

**Task document**

| Field | Type | Example |
|---|---|---|
| title | string | "Team meeting" |
| type | string | "Meeting" |
| year, month, day | number | 2026, 11, 19 |
| hour, minute | number | 9, 0 |
| timeAllocated | number (minutes) | 60 |
| notification | boolean | true |
| notificationTime | number (minutes before) | 10 |
| progrssBar | boolean | false |
| notes | string | "Bring the project outline" |
| done | boolean | false |
| progress | number (0–100) | 60 |

**To-do document:** `title` (string), `done` (boolean)

**Settings document:** `notificationsEnabled` (boolean), `defaultReminderMinutes` (number), `defaultPostponeMinutes` (number), `dailyPlanHours` (number)

---

## 4. Security rules

Users can only read and write **their own** data, and only while logged in:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

---

## 5. How the code uses the database

All database code is in **`lib/classes/app_data.dart`**:

| Code | What it does |
|---|---|
| `AppData.load(uid)` | Loads the user's tasks, to-dos and settings after login. The first time, it adds sample data. |
| `AppData.addTask(task)` | Adds a new task and saves it |
| `AppData.saveTask(task)` | Saves changes to a task (mark done, edit, postpone) |
| `AppData.deleteTask(task)` | Deletes a task |
| `AppData.postponeTask(task)` | Moves a task later by the Settings postpone length and saves it |
| `AppData.tasksOn(day)` | Gets the tasks for one day (used by Timeline) |
| `AppData.saveTodo / deleteTodo` | Saves or deletes a to-do |
| `AppData.saveSettings()` | Saves the settings |
| `AppData.clearCompleted()` | Deletes every finished task and to-do |

`lib/main.dart` starts Firebase, and its **AuthGate** shows the Login screen or loads the user's data and opens the app.

---

## 6. When the database can't be reached

- **Can't load at start-up:** the app still opens with sample data and the home page shows a banner: *"Can't reach the database right now…"* with a **Retry** button.
- **A change can't be saved:** a message appears at the bottom of the screen (for example *"Couldn't save the task. Check your internet connection."*). Firestore also keeps changes made offline and sends them when the connection comes back.
- **Login problems:** the Login screen shows simple messages such as *"Wrong email or password"* or *"No internet connection."*

---

## 7. Checking that data persists

1. Log in, then tick a to-do or postpone a task.
2. Close the app completely and open it again (or log out and back in).
3. The change is still there. It can also be seen in the Firebase console under **Firestore → users → {userId}**.
