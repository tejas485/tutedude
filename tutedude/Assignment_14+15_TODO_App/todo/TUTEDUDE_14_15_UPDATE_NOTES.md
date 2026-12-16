# Tutedude Assignments 14–15 — Updated working copy

Version: 1.0.1+2

This copy is intended to remain the stable Tutedude submission version. Portfolio-only features are intentionally excluded.

## Changes in this update

- Increased the task-card grid extent from 220 to 248 logical pixels to provide enough vertical space for the priority, title, location, reminder, schedule ticker and action controls. This addresses the reported 8-pixel bottom overflow in `task_stream_view.dart`.
- Replaced the fixed horizontal action-button `Row` in the Groups screen with a responsive `Wrap`. The Create Group and Join Group actions can now move onto separate lines on narrow phones, addressing the likely source of the reported horizontal overflow.
- Limited the schedule ticker to two lines with ellipsis so long countdown text does not force the card wider or taller.
- Updated the app version to `1.0.1+2`.

## Existing assignment functionality retained

- Firebase initialization and email/password authentication.
- Password reset and user profile metadata.
- Firestore task creation, retrieval, editing, completion and deletion.
- Private tasks and group-associated tasks.
- Group creation, membership/application flow and role management.
- Group chat, direct chat and application chat.
- Task comments.
- FCM permission/token registration and token refresh handling.
- Local scheduled task reminders with timezone support and Android exact-alarm fallback.
- Android notification receiver and reboot rescheduling declarations.
- Notification history UI.

## Setup on Windows

Open the extracted `todo` folder in Android Studio or VS Code, then run:

```powershell
flutter clean
flutter pub get
dart format lib/
flutter analyze
flutter run -d CPH2223
```

Replace `CPH2223` with the device ID shown by `flutter devices` if necessary.

## Validation still required on the developer machine

The source was edited in an environment without the Flutter/Dart SDK, so `dart format`, `flutter analyze`, Android build and iOS build were not run as part of packaging. Run the commands above before treating this copy as submission-ready.

After launching, test:

1. Sign in and sign out.
2. Create, edit, complete and delete a private task.
3. Create a group and test membership/application flows.
4. Test group and direct chat if those are included in the assignment rubric.
5. Schedule a reminder, close the app, and verify delivery.
6. Edit/delete a task and verify its previous reminder is replaced/cancelled.
7. Open the Groups screen on a narrow phone and confirm its action buttons wrap without horizontal overflow.
8. Confirm task cards no longer show the yellow/black bottom overflow indicator.

## Firebase note

Firestore security rules are deployed separately in Firebase Console. This archive does not silently replace the live rules. Ensure the deployed rules match the app's actual collections (`todos`, `groups`, `users/{uid}`, nested notifications, group chats and direct chats). Do not use public `allow read, write: if true` rules.

## Scope boundary

This is the Tutedude baseline. Advanced portfolio features such as AI task creation, recurring tasks, Kanban, analytics, task dependencies and advanced notification actions are intentionally not added here. Build those in the separate portfolio copy.


## v1.0.2 — Analyzer cleanup

- Added braces to all reported single-statement `if` branches in the 14 reported lint locations.
- Changed post-await checks in the add/edit task modal callbacks to use the callback BuildContext's `context.mounted` guard before accessing that context.
- No dependency upgrades or functional feature changes were made for this cleanup.
- Run `dart format lib/` and `flutter analyze` locally to verify with the project's Flutter/Dart SDK.
