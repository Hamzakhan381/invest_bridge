# InvestBridge — Complete Work Summary & Project Documentation

This single document consolidates the bug fixes, Android build fixes, implemented specification tasks (from `.kiro/specs/investor-entrepreneur-connector/tasks.md`), architecture overview, user guide, developer setup, deployment instructions, and verification results for **InvestBridge** (`invest_bridge`).

---

## 1. Key Bugs & Android Build Issues Fixed

### Android Studio / Gradle Build Fixes
- **Cross-Drive Kotlin Incremental Cache Fix ([android/gradle.properties](android/gradle.properties))**: Added `kotlin.incremental=false` to resolve Windows cross-drive (`C:` Pub cache vs. `D:` project directory) Kotlin `BuildToolsApiCompilationWork` cache close failures (`class-fq-name-to-source.tab`, `source-to-classes.tab`, `internal-name-to-source.tab`) on `:image_picker_android`, `:url_launcher_android`, and `:shared_preferences_android`.
- **Android Library `compileSdk` Alignment ([android/build.gradle.kts](android/build.gradle.kts))**: Added an `afterEvaluate` configuration block for `com.android.library` subprojects ensuring `compileSdk` is at least `36` so `:file_picker` compiles cleanly alongside `:flutter_plugin_android_lifecycle`.
- **Android Manifest ([android/app/src/main/AndroidManifest.xml](android/app/src/main/AndroidManifest.xml))**: Added `INTERNET` and `POST_NOTIFICATIONS` permissions, updated `android:label="InvestBridge"`, and added `FLUTTER_NOTIFICATION_CLICK` intent filter.
- **Offline Demo Mode (`lib/app/demo_mode.dart`, `lib/app/providers.dart`, `lib/main.dart`, `lib/features/auth/presentation/login_screen.dart`)**: When placeholder Firebase credentials are present (`YOUR_*`) or Firebase initialization is unavailable, the app automatically boots into a full in-memory demo mode (`isDemoModeProvider`) pre-seeded with Entrepreneur (`entrepreneur@demo.com`), Investor (`investor@demo.com`), and Admin (`admin@demo.com`) accounts (`password123`), proposals, interest requests, real-time chat conversations, notifications, and reports—plus one-tap demo sign-in buttons on `LoginScreen` and full Sign Up/CRUD flows without requiring Firebase setup first.

### Dependency Injection & Riverpod Providers
- **Shared Firebase DI Root (`lib/app/providers.dart`)**: Created root Riverpod providers (`firebaseAuthProvider`, `firebaseFirestoreProvider`, `firebaseStorageProvider`, `firebaseMessagingProvider`) and wired feature providers cleanly for dependency injection and testing.
- **Deduplicated `currentUserIdProvider`**: Standardized `currentUserIdProvider` and added `userByIdProvider` in `lib/features/auth/providers/auth_providers.dart`.
- **Eliminated Stream Startup Race Conditions**: Updated `currentUserProvider` and `notificationsProvider` to `await ref.watch(authStateProvider.future)` rather than reading `authStateProvider.value`.
- **Registration Rollback Guard (`lib/features/auth/presentation/registration_screen.dart`)**: Added Firebase Auth account deletion rollback if Firestore user document creation fails, and reset `_isLoading` on completion.

### UI, Forms & Navigation Fixes
- **Proposal Card Overflow (`lib/features/proposals/presentation/widgets/proposal_card.dart`)**: Wrapped chip and funding labels in `Flexible` / `Expanded` with ellipsis.
- **Proposal Form (`lib/features/proposals/presentation/proposal_form_screen.dart`)**: Raised image limit check to 10 MB (`maxDocumentSize`), added `Proposal Status` dropdown, and updated deprecated `value:` to `initialValue:`.
- **Proposal List & Detail Screens**: Added confirmation-guarded deletion in `proposal_list_screen.dart`; wired `EntrepreneurProfileViewScreen`, Admin "Remove Proposal", `SendInterestDialog`, and `ReportSubmissionDialog` in `proposal_detail_screen.dart`.
- **Notification Tile Ink (`lib/features/notifications/presentation/notification_list_screen.dart`)**: Wrapped `ListTile` rows in `Material` instead of `Container`/`ColoredBox`.
- **Profile Forms & View (`entrepreneur/investor`)**: Fixed async `userId` resolution, updated deprecated `value:` to `initialValue:`, and replaced placeholder edit action in `investor/profile_view_screen.dart`.
- **Constants (`lib/shared/utils/constants.dart`)**: Fixed `reportStatuses`, `reportStatusLabels`, `reportReasons`, and `reportReasonLabels`.
- **GoRouter Wiring (`lib/app/router.dart`, `lib/main.dart`)**: Connected all routes and replaced `// TODO` navigation stubs across login, registration, onboarding, profile forms, and dashboards.

---

## 2. Features & Files Implemented

- **Entrepreneur Dashboard & Interest Requests**: `entrepreneur_repository.dart` (conversation + `'request_accepted'`/`'request_rejected'` notifications), `entrepreneur_providers.dart`, `entrepreneur_dashboard.dart`, `interest_request_list_screen.dart`, plus widget tests.
- **Investor Dashboard, Discovery Feed & Interest Requests**: `investor_repository.dart` (`'interest_request'` notifications), `investor_providers.dart`, `investor_dashboard.dart`, `discovery_feed_screen.dart`, `send_interest_dialog.dart`, `sent_requests_screen.dart`, plus widget tests.
- **Real-Time Messaging**: `messaging_repository.dart` (`'new_message'` notifications, `getConversationById`), `messaging_providers.dart` (`SendMessageNotifier`), `conversation_list_screen.dart`, `chat_screen.dart`, plus widget tests.
- **Notifications & FCM**: `notification_list_screen.dart`, `fcm_service.dart` (`FcmService` + background handler), plus widget tests.
- **Admin Moderation & Reporting**: `admin_providers.dart` (`adminDashboardStatsProvider`), `admin_dashboard.dart`, `user_management_screen.dart`, `proposal_moderation_screen.dart`, `report_management_screen.dart`, `report_submission_dialog.dart`, plus widget tests.
- **Firebase Rules & Indexes**: `firestore.rules`, `firestore.indexes.json`, `storage.rules`.
- **Tests & Helpers**: `test/helpers/test_helpers.dart`, `test/app/router_test.dart`, `test/integration/app_flows_test.dart`, updated `test/widget_test.dart`, and unit tests for `InvestorProfile`, `Proposal`, `Conversation`, `Message`, `AppNotification`, and `Report`.

---

## 3. Architecture & Usage Overview

- **Layering**: Feature-first modules in `lib/features/` (`auth`, `onboarding`, `entrepreneur`, `investor`, `proposals`, `messaging`, `notifications`, `admin`) backed by Riverpod providers in `lib/app/providers.dart` and GoRouter RBAC/auth guards in `lib/app/router.dart` (`resolveAuthRedirect`).
- **Firestore Collections**: `users`, `entrepreneurProfiles`, `investorProfiles`, `proposals`, `interestRequests`, `conversations` (`messages` subcollection), `notifications`, `reports`.
- **User Roles**:
  - **Entrepreneur**: Set up profile -> Create/publish proposals -> Accept/reject incoming interest requests -> Chat & view alerts.
  - **Investor**: Complete 3-slide onboarding & investment profile -> Search/filter discovery feed -> Send/withdraw interest requests -> Chat & view alerts.
  - **Administrator**: Monitor platform overview -> Block/unblock users -> Remove violating proposals -> Resolve/dismiss reports.

---

## 4. Setup & Deployment Guide (Remaining Live Firebase Steps)

1. Run `flutter pub get`.
2. Connect your Firebase project via `flutterfire configure` (populates `lib/firebase_options.dart` and creates `android/app/google-services.json`).
3. Apply `com.google.gms.google-services` and release `signingConfigs` in `android/app/build.gradle.kts`.
4. Deploy rules and indexes:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes,storage
   ```
5. Seed an Admin account in Firebase Auth + Firestore `/users/{uid}` (`role: "admin"`, `accountStatus: "active"`, `profileComplete: true`).

---

## 5. Verification Results

- `flutter build apk --debug --no-pub`: **Built `build\app\outputs\flutter-apk\app-debug.apk`** cleanly (exit code 0, after Gradle/Android fixes and `lib/main.dart` edit).
- `flutter analyze --no-pub lib/`: **0 errors, 0 warnings** (17 `info`-level lint notices in `lib/`).
- `flutter test --no-pub test/widget_test.dart test/app/router_test.dart`: **8/8 passed** after final `lib/main.dart` edit (full offline suite `flutter test --no-pub` previously passed **732 tests, 0 failures, 1 pre-existing skip** at `test/features/proposals/presentation/widgets/proposal_card_test.dart:111`).
