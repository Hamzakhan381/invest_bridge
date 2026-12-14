# Onboarding Feature

## Overview

The onboarding feature provides a first-time user experience for investor users. It displays three sequential screens explaining the app's core value propositions:

1. **Discover** - Find investment opportunities
2. **Connect** - Send and receive interest requests  
3. **Grow** - Build relationships through messaging

## Implementation

### Files

- `lib/features/onboarding/presentation/onboarding_screen.dart` - Main onboarding screen widget
- `test/features/onboarding/presentation/onboarding_screen_test.dart` - Unit tests

### Requirements Implemented

- **Requirement 6.1**: Three sequential onboarding screens with titles and descriptions
- **Requirement 6.2**: "Next" button to advance through screens and "Skip" button to jump to profile setup
- **Requirement 6.3**: Navigate to investor profile creation after completion
- **Requirement 6.4**: Persist onboarding completion flag using shared preferences

## Router Integration

To integrate the onboarding screen with the app's router, you need to:

1. **Add the onboarding route** to your GoRouter configuration:

```dart
GoRoute(
  path: '/onboarding',
  builder: (context, state) => const OnboardingScreen(),
),
```

2. **Check onboarding status in the redirect logic** for investor users:

```dart
redirect: (context, state) async {
  final authState = ref.read(authStateProvider);
  final isAuthenticated = authState.user != null;
  final role = authState.user?.role;
  
  // ... existing auth checks ...
  
  // For first-time investor users, show onboarding
  if (isAuthenticated && 
      role == 'investor' && 
      !await OnboardingScreen.hasCompletedOnboarding() &&
      state.location != '/onboarding') {
    return '/onboarding';
  }
  
  // ... rest of redirect logic ...
}
```

3. **After registration**, redirect investor users to onboarding instead of directly to profile:

```dart
// In registration success handler
if (role == 'investor') {
  context.go('/onboarding');
} else {
  context.go('/entrepreneur/profile');
}
```

## Usage

### Checking Onboarding Status

Use the static method to check if a user has completed onboarding:

```dart
final hasCompleted = await OnboardingScreen.hasCompletedOnboarding();
```

### Persistence

The onboarding completion flag is stored in SharedPreferences with the key `'onboarding_complete'`. This ensures the onboarding screens are only shown once per device installation.

### Navigation Flow

- User registers as an Investor → Redirected to `/onboarding`
- User taps "Skip" on any onboarding screen → Navigate to `/investor/profile`
- User taps "Next" through all three screens → Navigate to `/investor/profile`
- User opens app after completing onboarding → Skip directly to dashboard

## Testing

Run the tests with:

```bash
flutter test test/features/onboarding/presentation/onboarding_screen_test.dart
```

The test suite covers:
- Initial page display
- Skip and Next button functionality
- Page navigation
- Get Started button on final page
- Page indicator display
- Onboarding completion status persistence
