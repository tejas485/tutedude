# TODO App patch — task state, progress, deadlines, user search, and errors

## Included
- Persisted integer task progress (`0–100`) with backward-compatible parsing for older task documents.
- Added completion checkbox and visible completed state on task cards.
- Completing a task sets progress to 100%; reopening it resets progress to 0%.
- Added progress slider and progress bar; progress writes occur when the slider is released.
- Edit Task now includes a progress control.
- Deadline-only tasks now display their due date/time instead of “Indefinite Schedule”; overdue tasks are labelled.
- Added a public, minimal `public_profiles` directory for username search. The search no longer reads private `/users/{uid}` documents.
- New registrations and sign-ins create the public profile if missing.
- Added visible SnackBars for task save/update, task completion/progress, reminder setup, token registration, and user-search failures.
- Added Firestore rules in `firestore.rules` for `public_profiles` and the `progress` field.

## Deploy together
1. Deploy the included `firestore.rules` in Firebase Console → Firestore Database → Rules.
2. Install dependencies and run the app.
3. Sign out and sign back in once so existing accounts get a `public_profiles/{uid}` record.
4. Search using the full username shown at registration (for example `@alex_123`).

## Important security note
Cross-user notification writes remain intentionally denied by the rules. Group approval/application alerts that write directly into another user's `/users/{uid}/notifications` need a trusted Firebase Cloud Function (or another authenticated backend). Do not loosen notification rules to allow arbitrary clients to write to other users' private notification collections.

## Validation status
This archive was patched by source inspection. Flutter/Dart SDK is not installed in the packaging environment, so `dart format`, `flutter analyze`, Android build, and device runtime tests have not been executed here. Run the commands in the handoff checklist on your Windows Flutter machine.
