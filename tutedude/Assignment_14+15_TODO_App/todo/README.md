# Codebase Guide — TODO Workspace

> **Scope:** This guide is based on the supplied `lib/` directory (40 Dart files) and `pubspec.yaml`. It documents the source files and declared dependencies visible in those uploads. Platform folders (`android/`, `ios/`, `web/`), Firebase Console settings, Firestore security rules, `analysis_options.yaml`, generated lockfiles, and runtime behaviour were not included, so platform-specific configuration and backend rules are intentionally not guessed.

## 1. Project at a glance

The uploaded code is more than a personal CRUD TODO list. It implements a collaborative workspace with:

- Email/password authentication and account recovery.
- Personal and group-associated tasks, including progress, priority, comments, dates, locations, and reminders.
- Workspace groups, membership applications, approval and role-management operations.
- Group, direct, and applicant-related chat feeds.
- Firestore-backed notification records and Firebase Cloud Messaging (FCM) device-token registration.
- Device-local scheduled reminders using `flutter_local_notifications`.
- Calendar export through a device-calendar integration or a Google Calendar web intent.
- A responsive navigation shell and modular dialogs/widgets.
- Encryption and hashing helpers used by selected Firestore fields.

The main technologies are Flutter/Dart, Firebase Authentication, Cloud Firestore, Firebase Cloud Messaging, local notifications, and calendar integrations.

## 2. Directory layout

The supplied `lib/` tree is:

```text
lib/
├── encryption/
│   └── crypto_service.dart
├── firebase_options.dart
├── main.dart
├── models/
│   ├── chat_message_model.dart
│   ├── group_model.dart
│   ├── notification_model.dart
│   └── todo_model.dart
├── screens/
│   ├── auth_screen.dart
│   ├── candidate_view.dart
│   ├── fullscreen_chat_theater.dart
│   ├── main_navigation_shell.dart
│   └── responsive_layout.dart
├── services/
│   ├── auth_service.dart
│   ├── database_service.dart
│   ├── google_calendar_service.dart
│   ├── local_calendar_service.dart
│   ├── notification_service.dart
│   └── database_modules/
│       ├── chat_db_module.dart
│       ├── group_db_module.dart
│       └── task_db_module.dart
├── utils/
│   └── app_error_messages.dart
└── widgets/
    ├── dialogue_modules/
    │   ├── add_task_modal.dart
    │   ├── comment_dialog.dart
    │   ├── confirmation_dialog.dart
    │   └── edit_task_modal.dart
    ├── sidebar_modules/
    │   ├── governance_chat_list.dart
    │   ├── group_actions_panel.dart
    │   ├── official_drawer_hub.dart
    │   ├── profile_settings_view.dart
    │   └── team_roles_manager.dart
    ├── groups_tab_view.dart
    ├── group_selector.dart
    ├── left_sidebar_panel.dart
    ├── message_tab_view.dart
    ├── mini_chat_box.dart
    ├── notification_overlay.dart
    ├── profile_settings_dialog.dart
    ├── task_dialogs.dart
    ├── task_stream_view.dart
    └── user_search_delegate.dart
```

### Architectural layers

| Layer | Responsibility |
|---|---|
| `screens/` | Top-level routes/views and navigation composition. |
| `widgets/` | Reusable UI, tabs, panels, task views, dialogs and chat controls. |
| `services/` | Authentication, Firestore access, notifications and calendar integration. |
| `services/database_modules/` | Focused Firestore operations split by tasks, groups and chat. |
| `models/` | Dart representations and Firestore document conversion. |
| `encryption/` | Shared encryption/decryption and hash helper. |
| `utils/` | Shared error-message translation. |
| `firebase_options.dart` | Generated Firebase platform configuration consumed during startup. |

## 3. Dependencies: what they do and where the code uses them

Versions below are the constraints declared in the supplied `pubspec.yaml`, not necessarily the exact resolved versions in `pubspec.lock`.

### Runtime dependencies

| Package | Declared constraint | Where it is used | Why it is present |
|---|---:|---|---|
| `firebase_core` | `^3.0.0` | `main.dart`, `firebase_options.dart`, `notification_service.dart` | Initializes Firebase before the app starts and in the FCM background handler. |
| `firebase_auth` | `^5.0.0` | `main.dart`, `auth_screen.dart`, `auth_service.dart`, `database_service.dart`, notification and user-facing widgets/screens | Email/password sign-up and sign-in, auth-state routing, password reset, account updates, current-user identity and sign-out. |
| `cloud_firestore` | `^5.0.0` | Models, database services/modules, candidate view, chat and notification widgets | Firestore document reads/writes, queries, snapshots/streams, server timestamps, array updates and task/group/chat persistence. |
| `firebase_messaging` | `^15.0.0` | `main.dart`, `notification_service.dart` | FCM permission requests, token retrieval/refresh, foreground messages and background message handler registration. |
| `flutter_local_notifications` | `^19.5.0` | `notification_service.dart` | Displays foreground remote messages locally and schedules/cancels task reminders on the device. |
| `flutter_timezone` | `^4.1.1` | `notification_service.dart` | Reads the device's local timezone for scheduled notification calculations. |
| `timezone` | `^0.10.1` | `notification_service.dart` | Initializes timezone data and converts reminder times to `TZDateTime` for local scheduling. |
| `url_launcher` | `^6.3.0` | `google_calendar_service.dart`, `local_calendar_service.dart` | Opens calendar URLs or web calendar-export content outside the app. |
| `add_2_calendar` | `^3.0.1` | `local_calendar_service.dart` | Creates a native device-calendar event on mobile platforms. |
| `encrypt` | `^5.0.3` | `encryption/crypto_service.dart` | AES encryption/decryption helper for selected stored text fields. |
| `crypto` | `^3.0.3` | `encryption/crypto_service.dart` | SHA-256 digest generation used by `secureHash`. |
| `web` | `^1.0.0` | No direct `package:web/...` import found in the supplied Dart files | Declared dependency, but its direct use is not evidenced by this `lib/` snapshot. Check the full project before removing it. |
| `cupertino_icons` | `^1.0.8` | No direct package import found in the supplied Dart files | Standard Flutter icon package; it may be unused in the uploaded Dart source. |

### SDK and development dependencies

| Dependency | Declared source/constraint | Purpose |
|---|---|---|
| `flutter` | Flutter SDK | UI framework, Material widgets, platform integration and app runtime. |
| `flutter_test` | Flutter SDK | Flutter widget/unit testing support. No test files were included in the upload, so current test coverage cannot be assessed. |
| `flutter_lints` | `^6.0.0` | Recommended Dart/Flutter lint rules when enabled through `analysis_options.yaml`; that file was not supplied. |

### Version metadata

The supplied `pubspec.yaml` declares:

- Package name: `todo`
- Version: `1.0.1+2`
- Dart SDK constraint: `^3.11.5`
- Material icon font enabled through `uses-material-design: true`

Use `flutter pub deps` and inspect `pubspec.lock` to identify the exact versions installed in a particular checkout.

## 4. Application startup and authentication lifecycle

### Startup sequence

`lib/main.dart` is the application entry point:

1. `WidgetsFlutterBinding.ensureInitialized()` prepares Flutter's binding.
2. `Firebase.initializeApp(...)` initializes Firebase using `DefaultFirebaseOptions.currentPlatform`.
3. `FirebaseMessaging.onBackgroundMessage(...)` registers `firebaseMessagingBackgroundHandler`.
4. `NotificationService.instance.initialize()` initializes local-notification/timezone support (the service returns early on web).
5. `runApp(const MyApp())` starts the widget tree.

`MyApp` listens to `FirebaseAuth.instance.authStateChanges()`:

- While auth state is loading, it displays a progress indicator.
- An authenticated user is routed to `MainNavigationShell`.
- A signed-out user is routed to `AuthScreen`.
- When the active UID changes, the previous user's device token is removed.
- When a user is authenticated, notification permission/token registration is requested.

The auth listener is cancelled in `dispose()`.

### Authentication responsibilities

`AuthScreen` owns the sign-in/sign-up form state and input controllers. It calls `AuthService` rather than directly implementing Firebase operations.

`AuthService` provides:

- `signUp(email, password, name)`
- `signIn(email, password)`
- `signOut()`
- `sendPasswordReset(email)`
- `updateAccountEmail(newEmail)`
- `updateAccountPassword(newPassword)`

On sign-up, the service creates a Firebase Auth account, updates the Auth display name, and writes user/profile metadata to Firestore. The private `users/{uid}` document stores generated identifier/hash fields and a creation timestamp; `public_profiles/{uid}` stores a username and display name.

On sign-in, it checks for missing legacy profile fields and creates fallback metadata where needed. The auth screen intentionally gives a generic password-reset success response to avoid exposing whether an email address has an account.

`AppErrorMessages` centralizes conversion of Firebase/auth exceptions into user-facing messages.

## 5. Firestore data model and persistence

The following collection paths are directly visible in the supplied code. Firestore security rules and indexes were not included; the client-side queries alone do not prove that access is secure.

| Collection/path | Purpose visible in code | Main fields/notes |
|---|---|---|
| `users/{uid}` | Private user metadata and device tokens | `uniqueId`, encrypted/hash fields, `createdAt`, `deviceTokens`; notifications are stored in a subcollection. |
| `users/{uid}/notifications/{notificationId}` | User-specific in-app alerts | Encrypted `message`, `type`, `timestamp`, `isRead`, `isStale`. |
| `public_profiles/{uid}` | Public-facing profile lookup data | `username`, `displayName`, `createdAt`. |
| `todos/{todoId}` | Personal or group task records | Title, creator, optional group/location, schedule/reminder, completion, priority, progress, comments and timestamps. |
| `groups/{groupId}` | Workspace/group and membership data | Encrypted name, founder, admins, coordinators, members, pending applications and optional encrypted welcome note. |
| `groups/{groupId}/general_chats/{messageId}` | Group chat messages | Sender identity/role, encrypted text and timestamp. |
| `groups/{groupId}/applications/{candidateUid}/messages/{messageId}` | Applicant/group application chat | Sender identity/role, encrypted text and timestamp. |
| `direct_chats/{roomId}/messages/{messageId}` | Direct messages | Sender identity/role, encrypted text and timestamp. |

### Task model

`TodoModel` represents a task. Its fields include:

- `id`, `title`, `isCompleted`
- `createdBy`, `createdByName`
- optional `groupId`, `location`
- optional `startTime`, `endTime`, `reminderTime`
- `reminderEnabled`, `timestamp`
- `comments`, `priority`, `progress`
- `triggeredMilestones`

`fromDocument` converts Firestore timestamps to Dart `DateTime` values and applies defaults for missing fields. `toMap` converts date values back to Firestore timestamps and clamps progress to 0–100.

Task data is written through `TaskDbModule`; `DatabaseService` supplies the current authenticated UID and display name.

### Group and chat models

- `GroupModel` contains the group ID/name, founder, admin/coordinator/member UID lists and pending applications.
- `ChatMessageModel` contains sender ID/name/role, text and timestamp.
- `NotificationModel` contains message, type, timestamp, read state and stale/archive state.

The model conversion methods are convenience mappings. Encryption/decryption is performed in service or UI call sites rather than automatically by every model's `fromDocument` method.

## 6. Service layer

### `DatabaseService` — application-facing data facade

UI widgets generally call `DatabaseService`. It holds the current Firebase user context and delegates focused operations to three modules:

- `TaskDbModule`
- `GroupDbModule`
- `ChatDbModule`

It also contains cross-cutting operations such as personal/group task streams, group membership/role changes, profile updates, application status, notification records, and reminder cancellation/rescheduling.

This facade is the main boundary between UI components and Firestore operations. When adding a feature, prefer adding the focused persistence operation to the relevant database module and exposing it through `DatabaseService`, rather than placing Firestore writes inside a widget.

### `TaskDbModule`

Responsibilities:

- Create task documents with encrypted title/location/creator display name.
- Store dates as Firestore `Timestamp` values.
- Add encrypted comments.
- Update progress and completion state.
- Edit task details and reminder configuration.
- Search task streams by group/private scope, then decrypt title/location and filter locally.
- Schedule, cancel or replace local reminders when task data changes.

A task can be saved successfully even if the operating system refuses reminder scheduling; the service reports the reminder failure separately. The UI should therefore distinguish “task saved” from “reminder scheduled” when presenting errors.

### `GroupDbModule`

Responsibilities:

- Create groups.
- Encrypt group names and custom welcome notes.
- Store the founder as the initial admin and member.
- Initialize coordinator and pending-application collections.
- Update the custom welcome note.
- Search group snapshots by decrypted exact group name.

### `ChatDbModule`

Responsibilities:

- Stream group chat messages.
- Stream direct chat messages.
- Stream applicant-specific chat messages.
- Write group, direct and applicant chat messages with encrypted message text and server timestamps.

Direct chat room IDs are generated by sorting the two UIDs and joining them with `_`, so both participants derive the same room ID.

### `NotificationService`

This is a singleton service (`NotificationService.instance`) responsible for local notifications and FCM integration.

It handles:

- Local timezone initialization.
- Local-notification plugin initialization and Android notification-channel creation.
- Foreground FCM message display through a local notification.
- FCM background handler registration (the top-level handler is in this file).
- Notification permission requests.
- Device-token storage in `users/{uid}.deviceTokens`.
- Token refresh subscription.
- Device-token removal during account changes.
- Task reminder scheduling and cancellation.

Task reminders use a stable task-ID-derived notification ID, so editing a task can replace the existing reminder instead of creating a second notification. Past reminder times are rejected. On Android, exact-alarm permission is requested only when a reminder is scheduled; if exact scheduling is unavailable, the code falls back to inexact scheduling.

The local-notification initialization exits early on web. FCM token registration also exits early on web in the supplied implementation.

### Calendar services

- `GoogleCalendarService.launchGoogleCalendarWebIntent(todo)` builds a calendar URL using decrypted task fields and launches it externally.
- `LocalCalendarService.exportToDeviceCalendar(todo)` branches by platform: on web it creates calendar (`.ics`) content and launches it; on mobile it calls `add_2_calendar` to create a native event.

Calendar integration uses the task's start/end times, falling back to the current time and a one-hour duration when those values are absent.

## 7. Encryption and data-handling notes

`CryptoService` exposes:

- `encrypt(String)` — AES encryption to Base64 text.
- `decrypt(String)` — decrypts Base64 text; returns a visible failure marker if decryption throws.
- `secureHash(String)` — lowercases/trims the input, computes SHA-256, then encrypts the digest.

The service is used for selected task, group, chat, comment and profile-related values. Not every field is encrypted: IDs, role/member lists, timestamps, status flags and other queryable metadata remain ordinary Firestore fields.

**Important security review item:** the supplied `crypto_service.dart` contains a fixed encryption key and fixed IV in source code. This is not a production-grade secret-management design. A fixed IV also weakens the security properties expected from AES encryption across repeated messages. Treat the current helper as an implementation detail that needs a dedicated security review before storing real sensitive data. Do not describe the current implementation as end-to-end encryption or assume it protects data from a modified client or privileged backend access. Firestore Security Rules and server-side authorization are also essential and were not supplied for review.

## 8. UI composition and responsibilities

### Screens

| File | Responsibility |
|---|---|
| `auth_screen.dart` | Sign-in/sign-up form, password reset and auth error presentation. |
| `main_navigation_shell.dart` | Main authenticated workspace shell; task/group/message/profile navigation, search field, theme toggle, drawer/rail and task creation entry point. |
| `fullscreen_chat_theater.dart` | Full-screen group/direct chat experience with group/member selection. |
| `candidate_view.dart` | Applicant-facing view that watches a group's application status and displays the applicant's current message/status. |
| `responsive_layout.dart` | Reusable width-based mobile/tablet/desktop layout switch (breakpoints at 640 and 1024 logical pixels). |

### Main widgets

| File | Responsibility |
|---|---|
| `task_stream_view.dart` | Task list/stream presentation and task interactions. |
| `task_dialogs.dart` | Dialog entry-point facade for confirmation, add-task, edit-task and comment dialogs. |
| `groups_tab_view.dart` | Group listing and create/join flows. |
| `group_selector.dart` | Group selection UI. |
| `message_tab_view.dart` | Message area entry point. |
| `mini_chat_box.dart` | Compact chat composer/feed UI. |
| `notification_overlay.dart` | In-app notification presentation/history. |
| `left_sidebar_panel.dart` | Workspace sidebar composition. |
| `user_search_delegate.dart` | User lookup/search interface. |
| `profile_settings_dialog.dart` | Profile/settings dialog entry point. |

### Dialog modules

The `dialogue_modules/` directory separates individual task/comment/confirmation dialogs:

- `add_task_modal.dart`
- `edit_task_modal.dart`
- `comment_dialog.dart`
- `confirmation_dialog.dart`

This keeps form state and dialog-specific UI out of the larger navigation and task-list widgets.

### Sidebar modules

The `sidebar_modules/` directory splits the workspace drawer/sidebar into focused features:

- `official_drawer_hub.dart` — drawer hub composition.
- `profile_settings_view.dart` — profile settings view.
- `group_actions_panel.dart` — group actions.
- `team_roles_manager.dart` — team role-management UI.
- `governance_chat_list.dart` — governance/application chat list.

## 9. Important end-to-end flows

### A. Sign-in to workspace

```text
main()
  ├─ initialize Flutter and Firebase
  ├─ register FCM background handler
  ├─ initialize NotificationService
  └─ runApp(MyApp)
       └─ authStateChanges()
            ├─ signed out → AuthScreen
            └─ signed in  → MainNavigationShell
```

The auth-state listener also manages the FCM device token for the current user.

### B. Create a task with a reminder

```text
MainNavigationShell
  └─ TaskDialogs.showAddTaskModal(...)
       └─ DatabaseService.addTodo(...)
            └─ TaskDbModule.addTodo(...)
                 ├─ write task document to Firestore
                 └─ if reminder exists:
                      NotificationService.scheduleTaskReminder(...)
```

The task is written before local reminder scheduling. A reminder scheduling error does not roll back the saved Firestore task.

### C. Task completion/progress

- `TaskDbModule.updateTaskProgress` clamps progress to 0–100 and sets completion when progress reaches 100.
- `DatabaseService.updateTodoStatus` updates the completion/progress fields and cancels a reminder when completed.
- Reopening a task through `updateTodoStatus` can reschedule a still-future reminder if its reminder flag and timestamp remain set.
- Task deletion cancels the local reminder before deleting the Firestore document.

### D. Group application and approval

- Group creation writes a group document with the creator as founder/admin/member.
- `applyToGroup` writes the applicant into `pendingApplications` and dispatches an in-app notification to the founder.
- `watchApplicationStatus` streams the group document for the candidate view.
- `instantApproveUser` adds the applicant UID to `members`, removes the pending application entry and dispatches an approval notification.
- Role operations add/remove UIDs from the `admins` and `coordinators` arrays.

### E. Chat

```text
Chat UI
  └─ DatabaseService
       └─ ChatDbModule
            ├─ groups/{groupId}/general_chats
            ├─ direct_chats/{sortedUidPair}/messages
            └─ groups/{groupId}/applications/{candidateUid}/messages
```

Chat feeds use Firestore snapshots, so the UI can react to incoming document changes.

### F. Remote and local notifications

- Local task reminders are scheduled on the device and can fire without an active app session after successful scheduling.
- FCM is used for remote messages and device-token registration.
- Foreground FCM messages are surfaced through the local-notification plugin.
- The supplied background handler initializes Firebase and logs the message ID in debug mode; it does not implement custom message routing.
- In-app notification records are separate Firestore documents under each user's `notifications` subcollection.

## 10. Build, run, test and debug

Run commands from the Flutter project directory (the directory containing `pubspec.yaml`), not from the repository root.

```powershell
# Resolve dependencies
flutter pub get

# Check Dart/Flutter diagnostics
flutter analyze

# Run available automated tests
flutter test

# List connected devices
flutter devices

# Run on a selected device
flutter run -d <device-id>

# Build a release APK
flutter build apk --release

# Inspect dependency constraints and available upgrades
flutter pub outdated
```

### Live device debugging

1. Enable Developer options and USB debugging on the Android phone.
2. Connect it by USB and accept the phone's debugging authorization prompt.
3. Run `flutter devices` and confirm that the phone appears.
4. Run `flutter run -d <device-id>` from the `todo/` directory.
5. Keep the terminal open to see logs, exceptions and hot-reload output.
6. Use `R` in the running terminal for hot restart and `r` for hot reload (where supported).

If the device does not appear, check the USB cable/mode, accept the authorization prompt again, and run `adb devices` if Android Platform Tools are installed.

### Firebase and notification checks

- Confirm that the platform-specific Firebase configuration files and generated `firebase_options.dart` match the Firebase project used for this app.
- Confirm Email/Password sign-in is enabled in Firebase Authentication.
- Confirm Firestore is enabled and its security rules allow only the intended user/group operations.
- Test sign-up, sign-in, sign-out, password reset and profile metadata creation.
- Test task CRUD, private/group task streams, comments, progress and task completion.
- Test reminder permission denial, exact-alarm permission, future reminder delivery, edit/reschedule, completion/cancel and deletion.
- Test FCM on a real device; simulator/emulator support and platform configuration can differ.
- Inspect Android/iOS notification setup in the platform folders. Those folders were not part of the supplied upload, so this guide cannot verify their manifests, entitlements or plugin configuration.

### Useful diagnostics

```powershell
flutter analyze
flutter test
flutter doctor -v
flutter devices
flutter logs
```

For a targeted log search in PowerShell, pipe the run output to `Select-String`, for example:

```powershell
flutter run -d <device-id> 2>&1 | Select-String -Pattern "error|exception|firebase|notification"
```

## 11. Extension points and contribution conventions

| If you want to add… | Start in… | Then update… |
|---|---|---|
| A task field or task persistence rule | `models/todo_model.dart`, `services/database_modules/task_db_module.dart` | `DatabaseService`, task dialogs and task UI; account for existing Firestore documents. |
| A group property or membership workflow | `models/group_model.dart`, `services/database_modules/group_db_module.dart` | `DatabaseService`, group widgets and relevant role/application screens. |
| A chat feature | `models/chat_message_model.dart`, `services/database_modules/chat_db_module.dart` | `DatabaseService`, chat screens/widgets and Firestore rules. |
| A notification type or delivery behaviour | `models/notification_model.dart`, `services/notification_service.dart` | Notification creation paths and `notification_overlay.dart`. |
| A new auth operation | `services/auth_service.dart` | `auth_screen.dart` or profile settings, plus error mapping. |
| A new calendar export option | `services/` calendar services | Task UI entry point and platform-specific configuration. |
| A new reusable dialog | `widgets/dialogue_modules/` | Expose it through `widgets/task_dialogs.dart` or the relevant feature widget. |
| A new navigation destination | `screens/main_navigation_shell.dart` | Drawer/rail destinations and active-view rendering. |

Recommended change sequence:

1. Define the model/data shape.
2. Implement persistence in the relevant service/module.
3. Expose the operation through `DatabaseService` if it is a shared application data operation.
4. Add or update the UI widget/screen.
5. Update Firestore Security Rules and indexes as needed.
6. Add tests for model conversion, service behaviour and widget states.
7. Run `flutter analyze` and `flutter test`, then verify the feature on a real device if it uses notifications or platform integrations.

## 12. Items to verify in the full repository

These points cannot be confirmed from `lib.zip` and `pubspec.zip` alone:

- Android/iOS/web platform configuration and minimum supported OS versions.
- Firebase project identity and platform registration.
- Firestore Security Rules, indexes and any Cloud Functions.
- Exact resolved dependency versions in `pubspec.lock`.
- Test coverage and test fixtures.
- Whether `web` and `cupertino_icons` are needed by platform/generated code outside the uploaded `lib/`.
- Whether `candidate_view.dart`, `responsive_layout.dart`, `notification_model.dart` and other components are actively routed/used at runtime.
- Whether calendar URLs and calendar export flows are tested on each supported platform.

Do not remove a dependency or source file solely because it is not imported by another file in this partial upload; check the complete repository and generated/platform code first.

---

*Generated from the supplied source snapshot. Update this guide when the architecture, Firestore schema, dependencies or platform setup changes.*
