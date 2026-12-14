# Invest Bridge

A cross-platform mobile application built with Flutter that connects entrepreneurs seeking investment with potential investors.

## Project Overview

Invest Bridge is an Investor-Entrepreneur Connector platform that enables:
- **Entrepreneurs** to create and manage business proposals
- **Investors** to discover opportunities and express interest
- **Administrators** to moderate platform content

Built with Flutter, Firebase, and Riverpod for state management.

## Prerequisites

Before you begin, ensure you have the following installed:
- Flutter SDK 3.16 or higher
- Dart 3.13 or higher
- Android Studio / Xcode (for mobile development)
- Firebase CLI (`npm install -g firebase-tools`)
- FlutterFire CLI (`dart pub global activate flutterfire_cli`)

## Firebase Setup

This project requires Firebase configuration. Follow these steps:

### 1. Install Dependencies

```bash
flutter pub get
```

If the command times out or is slow, try clearing the pub cache:
```bash
flutter pub cache repair
```

### 2. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project" and follow the setup wizard
3. Enable the following services in your Firebase project:
   - **Authentication** (Email/Password provider)
   - **Cloud Firestore**
   - **Storage**
   - **Cloud Messaging**

### 3. Configure FlutterFire

Run the FlutterFire CLI to automatically configure your app:

```bash
flutterfire configure --project=your-firebase-project-id
```

This command will:
- Generate the `firebase_options.dart` file with your project's configuration
- Register your Android and iOS apps with Firebase
- Download and add configuration files to your project

### 4. Enable Firebase Services

#### Authentication
1. In Firebase Console, go to Authentication > Sign-in method
2. Enable "Email/Password" provider
3. (Optional) Enable "Email link (passwordless sign-in)" if needed

#### Firestore Database
1. Go to Firestore Database in Firebase Console
2. Click "Create database"
3. Start in **test mode** for development (update security rules later)
4. Choose your preferred region

#### Storage
1. Go to Storage in Firebase Console
2. Click "Get started"
3. Start in **test mode** for development
4. Choose your preferred region

#### Cloud Messaging (Push Notifications)
1. Go to Project Settings > Cloud Messaging
2. Enable Cloud Messaging API
3. For Android: Add your SHA-1 and SHA-256 certificates
4. For iOS: Upload APNs authentication key or certificate

### 5. Update Security Rules (Production)

Before deploying to production, update your Firestore and Storage security rules.

**Firestore Rules Example:**
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // User documents
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Add more rules for proposals, profiles, etc.
  }
}
```

**Storage Rules Example:**
```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profile_photos/{userId}/{fileName} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Add more rules for proposal images, documents, etc.
  }
}
```

## Project Structure

```
lib/
├── main.dart                    # App entry point with Firebase initialization
├── firebase_options.dart        # Generated Firebase configuration
├── app/
│   ├── router.dart             # GoRouter configuration
│   ├── theme.dart              # Material Design 3 theme
│   └── providers.dart          # Root-level Riverpod providers
├── features/
│   ├── auth/                   # Authentication feature
│   ├── entrepreneur/           # Entrepreneur-specific features
│   ├── investor/               # Investor-specific features
│   ├── proposals/              # Business proposals management
│   ├── messaging/              # Real-time chat
│   ├── notifications/          # Push notifications
│   └── admin/                  # Admin moderation tools
└── shared/
    ├── utils/                  # Utilities and helpers
    ├── widgets/                # Reusable widgets
    └── extensions/             # Dart extensions
```

## Running the App

### Development Mode

```bash
# Run on connected device or emulator
flutter run

# Run on specific device
flutter devices
flutter run -d <device-id>

# Run with hot reload enabled
flutter run --hot
```

### Build for Production

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

## Key Dependencies

- **firebase_core** (^3.8.1) - Firebase initialization
- **firebase_auth** (^5.3.4) - User authentication
- **cloud_firestore** (^5.5.2) - NoSQL database
- **firebase_storage** (^12.3.7) - File storage
- **firebase_messaging** (^15.1.6) - Push notifications
- **flutter_riverpod** (^2.6.1) - State management
- **go_router** (^14.6.2) - Navigation
- **image_picker** (^1.1.2) - Image selection
- **file_picker** (^8.1.6) - File selection

## Troubleshooting

### Flutter pub get is slow or timing out
- Check your internet connection
- Try clearing the pub cache: `flutter pub cache repair`
- Use a VPN if you're behind a firewall
- Increase timeout by running multiple times

### Firebase initialization fails
- Verify that `firebase_options.dart` has been generated by FlutterFire CLI
- Ensure Firebase project services are enabled
- Check that google-services.json (Android) and GoogleService-Info.plist (iOS) are in the correct locations

### Build errors
- Run `flutter clean` and then `flutter pub get`
- Update Flutter: `flutter upgrade`
- Check that all dependencies are compatible with your Flutter version

## Development Workflow

1. **Task Planning**: Review tasks in `.kiro/specs/investor-entrepreneur-connector/tasks.md`
2. **Requirements**: Check requirements in `requirements.md`
3. **Design**: Follow architecture in `design.md`
4. **Implementation**: Write code according to the layered architecture
5. **Testing**: Write unit and integration tests
6. **Review**: Ensure code follows Flutter and Dart best practices

## Contributing

1. Create a feature branch from `main`
2. Implement your feature following the project structure
3. Write tests for new functionality
4. Submit a pull request with a clear description

## License

This project is private and proprietary.

## Support

For issues or questions, contact the development team.
