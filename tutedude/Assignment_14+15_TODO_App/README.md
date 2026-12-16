# Flutter TODO App — Tutedude Assignments 14 & 15

A Flutter-based TODO application built for the Tutedude Assignments 14 and 15. The project combines Firebase email/password authentication, Cloud Firestore task storage, task management, and scheduled notifications in a Material 3 mobile interface.

> **Scope:** This README describes the assignment implementation and the related modules present in the project. Screenshots document the running Android app. Firebase configuration files and private credentials are intentionally not included here.

## Assignment completion checklist

### Assignment 14 — Firebase TODO application

- [x] Email/password account registration.
- [x] Email/password sign-in.
- [x] Authentication-state-driven navigation between the authentication screen and the signed-in application.
- [x] Sign-out.
- [x] Create and save tasks.
- [x] View tasks in the task interface.
- [x] Edit task details.
- [x] Delete tasks.
- [x] Mark tasks as completed.
- [x] Store task records in Cloud Firestore.
- [x] Associate private tasks with the authenticated user's Firebase UID.
- [x] Validate authentication and data access through Firebase services and Firestore Security Rules.

### Assignment 15 — Task reminders and notifications

- [x] Choose a task start date/time.
- [x] Optionally set a deadline.
- [x] Enable or disable a task reminder.
- [x] Choose the reminder date/time.
- [x] Request notification permission from the device.
- [x] Schedule local notifications for task reminders.
- [x] Cancel an existing scheduled reminder when required.
- [x] Initialize timezone data and schedule using the device's local timezone.
- [x] Handle incoming Firebase Cloud Messaging messages, including background-message registration.
- [x] Register and refresh the signed-in device's FCM token.

**Implementation note:** The scheduled task reminder is implemented with local notifications. Firebase Cloud Messaging is also integrated for remote message delivery; remote delivery still requires a trusted sender/backend to send messages to registered device tokens.

## Features

| Area | Included functionality |
|---|---|
| Authentication | Email/password sign-up, sign-in, sign-out, password reset support |
| Task management | Create, read, update, delete, complete |
| Task details | Title, optional location, priority, start time, optional deadline |
| Progress | Task completion and progress tracking |
| Reminders | Per-task reminder toggle and scheduled date/time |
| Notifications | Local scheduled reminders, notification permission handling, FCM token registration and message handling |
| Data | Firebase Authentication and Cloud Firestore |
| Interface | Material 3 theme, task search/interface, navigation and dialogs |
| Extended workspace modules | Group/task collaboration and chat-related modules are present in the codebase; these are additional to the core Assignment 14–15 requirements |

## Screenshot gallery

The screenshots below are stored in the sibling `images/` directory. The portrait app captures use a **921 × 2048 px** reference size. The HTML width attribute keeps the gallery compact while preserving each image's aspect ratio on GitHub.

<table>
  <tr>
    <td align="center" width="25%">
      <img src="images/new_account_opening.jpg" alt="Create a new account" width="220"><br>
      <sub><b>Account registration</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/login.jpg" alt="Login screen" width="220"><br>
      <sub><b>Login</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/home_screen.jpg" alt="Tasks home screen" width="220"><br>
      <sub><b>Tasks home</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/adding_task_menu.jpg" alt="Task creation form" width="220"><br>
      <sub><b>Create task form</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <img src="images/adding_task_complete.jpg" alt="Task form with task details and reminder enabled" width="220"><br>
      <sub><b>Task details and reminder</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/new_task_added.jpg" alt="New task added" width="220"><br>
      <sub><b>Task added</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/task_completion_button.jpg" alt="Task completion control" width="220"><br>
      <sub><b>Completion control</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/task_completed.jpg" alt="Completed task" width="220"><br>
      <sub><b>Completed task</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <img src="images/task_progress_bar.jpg" alt="Task progress indicator" width="220"><br>
      <sub><b>Progress indicator</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/task_delete.jpg" alt="Delete task flow" width="220"><br>
      <sub><b>Delete task</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/notification.jpg" alt="Notification displayed on device" width="220"><br>
      <sub><b>Notification</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/already_used_email.jpg" alt="Already registered email validation" width="220"><br>
      <sub><b>Duplicate email validation</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <img src="images/weak_password.jpg" alt="Weak password validation" width="220"><br>
      <sub><b>Password validation</b></sub>
    </td>
    <td align="center" width="25%">
      <img src="images/wrong_password.jpg" alt="Incorrect password validation" width="220"><br>
      <sub><b>Invalid credentials</b></sub>
    </td>
    <td align="center" width="25%">
      &nbsp;
    </td>
    <td align="center" width="25%">
      &nbsp;
    </td>
  </tr>
</table>

## Technical overview

### Application startup and navigation

1. Flutter bindings are initialized.
2. Firebase is initialized with the platform-specific options.
3. The FCM background-message handler is registered.
4. The notification service initializes local notification and timezone support.
5. `FirebaseAuth.authStateChanges()` controls the app's authentication flow:
   - authenticated users enter the main application shell;
   - signed-out users see the authentication screen.
6. Device notification permission and token registration are attempted after a signed-in user is available.

### Firebase connections

| Service / package | Purpose |
|---|---|
| `firebase_core` | Initializes Firebase for the Flutter application |
| `firebase_auth` | Email/password authentication and authentication-state stream |
| `cloud_firestore` | Cloud-backed user metadata, task records and related workspace data |
| `firebase_messaging` | FCM permission handling, device-token registration, token refresh and message reception |
| `flutter_local_notifications` | Schedules and displays on-device task reminders |
| `flutter_timezone` + `timezone` | Resolves local timezone and schedules notifications against it |
| `encrypt` + `crypto` | Utility functions used by the application's data-handling layer; these are not a substitute for server-enforced access control |
| `url_launcher` | External URL handoff where used by the app |
| `add_2_calendar` | Calendar handoff/integration support |

### Task data flow

- The authenticated Firebase user's UID is used as the ownership identity.
- The task service/module layer performs Firestore operations and maps task documents to/from the task model.
- Private task queries are scoped to the current UID.
- Task documents carry fields for task content, ownership, timing, reminder state, priority, comments and progress.
- The UI calls the service layer for task creation, editing, completion/progress updates and deletion.
- Reminder scheduling is coordinated with task operations so a task can have a stable notification identifier; updating a reminder can replace the existing scheduled notification rather than creating a new one each time.

### Notification flow

**Local task reminders**

1. The user enables the reminder and selects a future date/time.
2. The notification service initializes timezone data and reads the device's local timezone.
3. It checks/request exact-alarm access on Android when scheduling is requested.
4. It schedules a local notification. If exact-alarm access is unavailable, the implementation falls back to an inexact schedule.
5. The task identifier is used to derive a stable notification ID, allowing the reminder to be cancelled or replaced.

**Firebase Cloud Messaging**

- Notification permissions are requested from the platform.
- The FCM registration token is saved under the signed-in user's private Firestore document.
- Token refresh events update the stored token.
- The token is removed from the previous user's record during an observed account switch/sign-out flow where possible.
- Foreground FCM messages are surfaced through the local notification plugin.
- A background message handler is registered during startup.

FCM token registration alone does not send a remote notification. A trusted server-side sender (for example, a secured Cloud Function or application backend) is required to send messages. Do not put Firebase Admin credentials or service-account keys in the Flutter client.

## Security model and Firestore rules

The repository includes `todo/firestore.rules`. The rules are intended to be deployed through Firebase and are the authorization boundary for Firestore access. UI checks are not security controls: Firestore must reject unauthorized reads and writes even if a client is modified.

### Rule patterns implemented

- **Authentication gate:** protected operations require a signed-in Firebase user.
- **UID ownership:** private user documents are addressable by the authenticated user's UID and owner-only operations compare that UID with `request.auth.uid`.
- **Private user data:** user-document reads are restricted to the owner; broad user-directory listing is denied.
- **Field allow-lists:** create/update rules constrain which fields can be written.
- **Immutable ownership fields:** task updates cannot change the original task owner or group association.
- **Task authorization:** private task reads are limited to their owner; group task access is conditional on group membership; owner/admin checks govern privileged task changes/deletion.
- **Input validation:** task fields are checked for expected types and valid progress ranges.
- **Notification records:** notification access is scoped to the owning user and updateable fields are restricted.
- **Chat writes:** message sender identity is checked against the authenticated UID, and message timestamps are validated.
- **Default deny:** unmatched Firestore paths are denied by the catch-all rule.

### Important security hardening before production

The current rules file also contains collaboration-oriented group features. In its present structure, authenticated users can read/list group documents while `pendingApplications` is stored inside the group document. That means private application data in that map may be exposed more broadly than intended. **Do not treat this ruleset as production-hardened for private group applications.** Move application records into a separately protected subcollection (or otherwise separate public group metadata from private application data), then test access with the Firebase Emulator Suite before production deployment.

The client code currently contains an AES helper with key/IV material embedded in the application source. **This is not production-grade secret management:** anyone who can inspect or reverse-engineer the distributed client can recover embedded material. Do not describe this helper as end-to-end encryption or as the authorization layer. Replace it with a reviewed key-management design (or remove the client-side encryption claim) before storing sensitive production data. Firestore Security Rules remain essential regardless of client-side transformations.

### Configuration and secret-handling

- Do not commit service-account JSON files, Admin SDK credentials, private signing keys, FCM server credentials or `.env` files containing secrets.
- Firebase client configuration is not an authorization mechanism; protect data with Security Rules and appropriate Firebase App Check/backend controls.
- Review `firebase_options.dart` and platform configuration before publishing if you do not want Firebase project identifiers/configuration visible in the public repository.
- Never grant public read/write access to Firestore as a workaround for permission errors.
- Deploy and test rules against the exact app queries using the Firebase Emulator Suite or a dedicated test project.

## Project structure

```text
Assignment_14+15_TODO_App/
├── README.md
├── images/
│   ├── adding_task_complete.jpg
│   ├── adding_task_menu.jpg
│   ├── already_used_email.jpg
│   ├── home_screen.jpg
│   ├── login.jpg
│   ├── new_account_opening.jpg
│   ├── new_task_added.jpg
│   ├── notification.jpg
│   ├── task_completed.jpg
│   ├── task_completion_button.jpg
│   ├── task_delete.jpg
│   ├── task_progress_bar.jpg
│   ├── weak_password.jpg
│   └── wrong_password.jpg
└── todo/
    ├── lib/
    │   ├── main.dart
    │   ├── screens/
    │   ├── services/
    │   ├── models/
    │   ├── widgets/
    │   ├── encryption/
    │   └── utils/
    ├── android/
    ├── ios/
    ├── pubspec.yaml
    └── firestore.rules
```

## Run locally

Prerequisites:

- Flutter SDK compatible with the Dart SDK constraint in `todo/pubspec.yaml`.
- Android Studio / Android SDK or an available iOS development environment.
- A Firebase project with Authentication (Email/Password) and Cloud Firestore enabled.
- Firebase Messaging configured if remote push notifications are to be used.

From the app directory:

```bash
cd todo
flutter pub get
flutter run
```

Before running, configure the Firebase app for your own Firebase project using the FlutterFire setup process. Do not copy another developer's private service-account credentials.

Useful validation commands:

```bash
dart format lib/
flutter analyze
flutter test
flutter build apk --release
```

## Known boundaries

- The screenshots are evidence of the displayed app flows; they do not independently prove every backend rule or background-delivery scenario.
- Local reminder reliability depends on operating-system notification and alarm permissions, battery-management policies and device settings.
- FCM remote delivery depends on a trusted sender and Firebase project configuration.
- The group application data model and client-side cryptographic helper require the hardening described above before this code is used for sensitive production data.

## Assignment repository

[Open the Tutedude repository](https://github.com/tejas485/tutedude)

---

**Assignments:** Tutedude 14 — Firebase TODO application · Tutedude 15 — Task reminders and notifications
