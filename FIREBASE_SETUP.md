# Firebase Setup Guide for Invest Bridge

This guide walks you through setting up Firebase for the Invest Bridge application.

## Overview

Invest Bridge requires the following Firebase services:
- **Firebase Authentication** - User registration and login
- **Cloud Firestore** - Database for users, proposals, messages, etc.
- **Firebase Storage** - File and image uploads
- **Cloud Messaging** - Push notifications

## Step-by-Step Setup

### Step 1: Install Required Tools

#### Install Firebase CLI
```bash
npm install -g firebase-tools
```

Verify installation:
```bash
firebase --version
```

#### Install FlutterFire CLI
```bash
dart pub global activate flutterfire_cli
```

Verify installation:
```bash
flutterfire --version
```

If `flutterfire` command is not found, add Dart global packages to your PATH:
- **Windows**: Add `%USERPROFILE%\AppData\Local\Pub\Cache\bin` to PATH
- **macOS/Linux**: Add `$HOME/.pub-cache/bin` to PATH

### Step 2: Create Firebase Project

1. Open [Firebase Console](https://console.firebase.google.com/)
2. Click **"Add project"** or **"Create a project"**
3. Enter project name: `invest-bridge` (or your preferred name)
4. (Optional) Enable Google Analytics
5. Click **"Create project"** and wait for setup to complete

### Step 3: Enable Firebase Services

#### Enable Authentication

1. In Firebase Console, navigate to **Build > Authentication**
2. Click **"Get started"**
3. Go to **"Sign-in method"** tab
4. Enable **"Email/Password"** provider:
   - Click on "Email/Password"
   - Toggle "Enable" to ON
   - Click "Save"

#### Create Firestore Database

1. Navigate to **Build > Firestore Database**
2. Click **"Create database"**
3. Select **"Start in test mode"** (for development)
   - Note: Update security rules before production deployment
4. Choose a Cloud Firestore location (closest to your users)
5. Click **"Enable"**

#### Set Up Firebase Storage

1. Navigate to **Build > Storage**
2. Click **"Get started"**
3. Select **"Start in test mode"** (for development)
4. Use the same location as Firestore
5. Click **"Done"**

#### Enable Cloud Messaging

1. Navigate to **Project Settings** (gear icon) > **Cloud Messaging** tab
2. Note: Cloud Messaging is enabled by default
3. For Android:
   - You'll need to add SHA-1 and SHA-256 fingerprints later
4. For iOS:
   - You'll need to upload APNs certificate or authentication key

### Step 4: Configure Flutter App with Firebase

#### Login to Firebase CLI

```bash
firebase login
```

This will open a browser window for authentication.

#### Run FlutterFire Configure

Navigate to your project directory and run:

```bash
cd "d:\Android Studio Projects\invest_bridge"
flutterfire configure
```

The CLI will:
1. Ask you to select a Firebase project (choose the one you created)
2. Ask which platforms to configure (select Android and iOS at minimum)
3. Generate `lib/firebase_options.dart` with your configuration
4. Register your app with Firebase
5. Download configuration files:
   - `android/app/google-services.json` (Android)
   - `ios/Runner/GoogleService-Info.plist` (iOS)

#### Verify Generated Files

After running `flutterfire configure`, verify these files exist:
- ✅ `lib/firebase_options.dart`
- ✅ `android/app/google-services.json`
- ✅ `ios/Runner/GoogleService-Info.plist`

### Step 5: Configure Android App

#### Update build.gradle Files

**File: `android/build.gradle.kts`**

Add Google services plugin to dependencies:
```kotlin
dependencies {
    classpath("com.android.tools.build:gradle:8.1.0")
    classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:1.9.0")
    classpath("com.google.gms:google-services:4.4.0")  // Add this line
}
```

**File: `android/app/build.gradle.kts`**

Apply Google services plugin at the bottom of the file:
```kotlin
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// ... rest of configuration ...

// Add this line at the very end
apply(plugin = "com.google.gms.google-services")
```

#### Add SHA Fingerprints for Android

Get your SHA-1 and SHA-256 fingerprints:

**For debug keystore:**
```bash
cd android
./gradlew signingReport
```

Look for the debug variant SHA1 and SHA256 values.

**Add to Firebase:**
1. Go to Firebase Console > Project Settings
2. Under "Your apps", find your Android app
3. Click "Add fingerprint"
4. Paste SHA-1 and SHA-256 (add both)

### Step 6: Configure iOS App (if targeting iOS)

#### Update iOS Configuration

1. Open `ios/Runner.xcworkspace` in Xcode
2. Verify `GoogleService-Info.plist` is in the Runner folder
3. Update bundle identifier to match Firebase configuration
4. Configure signing & capabilities

#### Set Up Push Notifications for iOS

1. Enable Push Notifications capability in Xcode
2. Upload APNs authentication key or certificate to Firebase:
   - Go to Firebase Console > Project Settings > Cloud Messaging
   - Under "Apple app configuration", upload your APNs key or certificate

### Step 7: Install Dependencies

Run Flutter pub get to download all packages:

```bash
flutter pub get
```

If this times out or is slow:
```bash
flutter pub cache repair
flutter pub get
```

### Step 8: Test Firebase Connection

Create a simple test to verify Firebase is working:

```dart
// In lib/main.dart, add this to test Firebase
void testFirebaseConnection() async {
  try {
    print('Firebase initialized successfully!');
    print('Project ID: ${Firebase.app().options.projectId}');
  } catch (e) {
    print('Firebase initialization error: $e');
  }
}
```

Then run your app:
```bash
flutter run
```

Check the console logs to verify Firebase initialization.

### Step 9: Set Up Firestore Security Rules (Important!)

Before deploying to production, update Firestore security rules.

1. Go to Firebase Console > Firestore Database > Rules tab
2. Replace the default rules with:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }
    
    function hasRole(role) {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == role;
    }
    
    // Users collection
    match /users/{userId} {
      allow read: if isAuthenticated();
      allow create: if isAuthenticated() && request.auth.uid == userId;
      allow update: if isOwner(userId) || hasRole('admin');
      allow delete: if hasRole('admin');
    }
    
    // Entrepreneur profiles
    match /entrepreneurProfiles/{userId} {
      allow read: if isAuthenticated();
      allow write: if isOwner(userId);
    }
    
    // Investor profiles
    match /investorProfiles/{userId} {
      allow read: if isAuthenticated();
      allow write: if isOwner(userId);
    }
    
    // Proposals
    match /proposals/{proposalId} {
      allow read: if isAuthenticated();
      allow create: if hasRole('entrepreneur');
      allow update: if isOwner(resource.data.entrepreneurId) || hasRole('admin');
      allow delete: if isOwner(resource.data.entrepreneurId) || hasRole('admin');
    }
    
    // Interest requests
    match /interestRequests/{requestId} {
      allow read: if isAuthenticated() && 
                     (request.auth.uid == resource.data.investorId ||
                      request.auth.uid == resource.data.entrepreneurId ||
                      hasRole('admin'));
      allow create: if hasRole('investor') && request.auth.uid == request.resource.data.investorId;
      allow update: if isOwner(resource.data.entrepreneurId) || 
                       isOwner(resource.data.investorId) ||
                       hasRole('admin');
      allow delete: if hasRole('admin');
    }
    
    // Conversations
    match /conversations/{conversationId} {
      allow read: if isAuthenticated() && 
                     request.auth.uid in resource.data.participantIds;
      allow create: if isAuthenticated() && 
                       request.auth.uid in request.resource.data.participantIds;
      allow update: if isAuthenticated() && 
                       request.auth.uid in resource.data.participantIds;
      
      // Messages subcollection
      match /messages/{messageId} {
        allow read: if isAuthenticated() && 
                       request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participantIds;
        allow create: if isAuthenticated() && 
                         request.auth.uid == request.resource.data.senderId &&
                         request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participantIds;
      }
    }
    
    // Notifications
    match /notifications/{notificationId} {
      allow read: if isOwner(resource.data.userId);
      allow create: if isAuthenticated();
      allow update: if isOwner(resource.data.userId);
      allow delete: if isOwner(resource.data.userId) || hasRole('admin');
    }
    
    // Reports
    match /reports/{reportId} {
      allow read: if hasRole('admin');
      allow create: if isAuthenticated();
      allow update: if hasRole('admin');
      allow delete: if hasRole('admin');
    }
  }
}
```

3. Click **"Publish"**

### Step 10: Set Up Storage Security Rules

1. Go to Firebase Console > Storage > Rules tab
2. Replace with:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return request.auth.uid == userId;
    }
    
    function isValidImageFile() {
      return request.resource.contentType.matches('image/.*') &&
             request.resource.size < 10 * 1024 * 1024; // 10 MB
    }
    
    function isValidDocumentFile() {
      return (request.resource.contentType.matches('application/pdf') ||
              request.resource.contentType.matches('application/.*word.*')) &&
             request.resource.size < 10 * 1024 * 1024; // 10 MB
    }
    
    // Profile photos
    match /profile_photos/{userId}/{fileName} {
      allow read: if isAuthenticated();
      allow write: if isAuthenticated() && 
                      isOwner(userId) && 
                      isValidImageFile();
      allow delete: if isOwner(userId);
    }
    
    // Proposal images
    match /proposal_images/{proposalId}/{fileName} {
      allow read: if isAuthenticated();
      allow write: if isAuthenticated() && isValidImageFile();
      allow delete: if isAuthenticated();
    }
    
    // Supporting documents
    match /documents/{proposalId}/{fileName} {
      allow read: if isAuthenticated();
      allow write: if isAuthenticated() && isValidDocumentFile();
      allow delete: if isAuthenticated();
    }
  }
}
```

3. Click **"Publish"**

## Verification Checklist

Before moving forward, verify:

- [ ] Firebase project created
- [ ] Authentication enabled with Email/Password
- [ ] Firestore database created
- [ ] Storage enabled
- [ ] Cloud Messaging enabled
- [ ] FlutterFire CLI installed
- [ ] `flutterfire configure` completed successfully
- [ ] `firebase_options.dart` generated
- [ ] `google-services.json` in `android/app/`
- [ ] Google services plugin added to Android build files
- [ ] SHA fingerprints added to Firebase (for Android)
- [ ] `flutter pub get` completed successfully
- [ ] Security rules updated (before production)
- [ ] App runs without Firebase initialization errors

## Common Issues and Solutions

### Issue: FlutterFire command not found
**Solution**: Add Dart global packages to PATH:
- Windows: `%USERPROFILE%\AppData\Local\Pub\Cache\bin`
- macOS/Linux: `$HOME/.pub-cache/bin`

### Issue: Firebase initialization fails
**Solution**: 
- Verify `firebase_options.dart` is properly generated
- Check that Firebase project services are enabled
- Ensure configuration files are in correct locations

### Issue: Android build fails with "google-services.json not found"
**Solution**: 
- Run `flutterfire configure` again
- Verify the file is in `android/app/` directory
- Rebuild the project: `flutter clean && flutter pub get`

### Issue: Firestore permission denied errors
**Solution**: 
- Update Firestore security rules
- For development, temporarily use test mode rules
- For production, implement proper role-based rules

### Issue: Storage upload fails
**Solution**: 
- Check Storage security rules
- Verify file size limits
- Ensure correct file types are being uploaded

## Next Steps

After completing Firebase setup:

1. ✅ **Task 1.1 Complete**: Firebase configured
2. ➡️ **Task 1.2**: Create app theme and navigation structure
3. ➡️ **Task 1.3**: Implement authentication screens
4. ➡️ **Continue** with remaining tasks in `tasks.md`

## Resources

- [FlutterFire Documentation](https://firebase.flutter.dev/)
- [Firebase Console](https://console.firebase.google.com/)
- [Firebase Security Rules Guide](https://firebase.google.com/docs/rules)
- [Firebase CLI Reference](https://firebase.google.com/docs/cli)

## Support

For Firebase-specific issues, refer to:
- [Firebase Support](https://firebase.google.com/support)
- [FlutterFire Issues](https://github.com/firebase/flutterfire/issues)
- [Stack Overflow - Firebase](https://stackoverflow.com/questions/tagged/firebase)
