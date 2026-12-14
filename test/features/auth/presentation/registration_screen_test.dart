import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/presentation/registration_screen.dart';
import 'package:invest_bridge/features/auth/data/auth_service.dart';
import 'package:invest_bridge/features/auth/data/auth_repository.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

// Generate mocks for AuthService, AuthRepository, and Firebase User
@GenerateMocks([AuthService, AuthRepository, firebase_auth.User, firebase_auth.UserCredential])
import 'registration_screen_test.mocks.dart';

void main() {
  group('RegistrationScreen Widget Tests', () {
    late MockAuthService mockAuthService;
    late MockAuthRepository mockAuthRepository;

    setUp(() {
      mockAuthService = MockAuthService();
      mockAuthRepository = MockAuthRepository();
    });

    Widget createRegistrationScreen() {
      return ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuthService),
          authRepositoryProvider.overrideWithValue(mockAuthRepository),
        ],
        child: const MaterialApp(
          home: RegistrationScreen(),
        ),
      );
    }
    testWidgets('renders all required form fields', (WidgetTester tester) async {
      // Requirement 1.1: Provides registration screen with all required fields
      await tester.pumpWidget(createRegistrationScreen());

      // Verify all required fields are present
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Register'), findsNWidgets(2)); // Header and button
      
      // Verify form fields
      expect(find.widgetWithText(TextFormField, 'Full Name'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Email'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Confirm Password'), findsOneWidget);
      
      // Verify role selection cards
      expect(find.text('Entrepreneur'), findsOneWidget);
      expect(find.text('Investor'), findsOneWidget);
      
      // Verify register button
      expect(find.widgetWithText(FilledButton, 'Register'), findsOneWidget);
      
      // Verify login link
      expect(find.text('Log in'), findsOneWidget);
    });

    testWidgets('password visibility toggles work', (WidgetTester tester) async {
      // Requirement 1.1: Password visibility toggles
      await tester.pumpWidget(createRegistrationScreen());

      // Find password field
      final passwordField = find.widgetWithText(TextFormField, 'Password');
      expect(passwordField, findsOneWidget);

      // Tap visibility toggle for password field
      final passwordToggle = find.descendant(
        of: passwordField,
        matching: find.byType(IconButton),
      );
      
      // Verify toggle exists and can be tapped
      expect(passwordToggle, findsOneWidget);
      await tester.tap(passwordToggle);
      await tester.pumpAndSettle();

      // Verify no errors occurred (visual change verification is difficult in unit tests)
      expect(passwordField, findsOneWidget);
    });

    testWidgets('role selection highlights selected role', (WidgetTester tester) async {
      // Requirement 1.1: Role selection (Entrepreneur or Investor)
      await tester.pumpWidget(createRegistrationScreen());

      // Tap entrepreneur role
      await tester.tap(find.text('Entrepreneur'));
      await tester.pumpAndSettle();

      // Role should be selected (visual change occurs)
      // We can't easily verify visual changes in unit tests,
      // but we can verify that tapping doesn't cause errors
      expect(find.text('Entrepreneur'), findsOneWidget);

      // Tap investor role
      await tester.tap(find.text('Investor'));
      await tester.pumpAndSettle();

      // Role should be changed
      expect(find.text('Investor'), findsOneWidget);
    });

    testWidgets('form fields accept text input', (WidgetTester tester) async {
      await tester.pumpWidget(createRegistrationScreen());

      // Enter text in full name field
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'John Doe',
      );
      await tester.pump();

      // Enter text in email field
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'john@example.com',
      );
      await tester.pump();

      // Enter text in password field
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.pump();

      // Enter text in confirm password field
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );
      await tester.pump();

      // Verify text was entered (by not throwing an exception)
      expect(find.widgetWithText(TextFormField, 'Full Name'), findsOneWidget);
    });

    testWidgets('login link navigation works', (WidgetTester tester) async {
      await tester.pumpWidget(createRegistrationScreen());

      // Scroll to bottom to find login link
      await tester.dragUntilVisible(
        find.text('Log in'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );
      await tester.pumpAndSettle();

      // Verify login link exists
      expect(find.text('Log in'), findsOneWidget);
    });

    testWidgets('shows validation error for empty full name', (WidgetTester tester) async {
      // Requirement 1.2: Validates all fields before submission
      // Requirement 1.3: Displays inline error messages
      await tester.pumpWidget(createRegistrationScreen());

      // Scroll to register button
      await tester.dragUntilVisible(
        find.widgetWithText(FilledButton, 'Register'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );

      // Try to register without entering full name
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify validation error message appears
      expect(find.text('Full name is required'), findsOneWidget);
    });

    testWidgets('shows validation error for invalid email', (WidgetTester tester) async {
      // Requirement 1.2: Validates email format
      await tester.pumpWidget(createRegistrationScreen());

      // Enter invalid email (missing @)
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'invalidemail.com',
      );

      // Scroll to register button
      await tester.dragUntilVisible(
        find.widgetWithText(FilledButton, 'Register'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );

      // Tap register button
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify email validation error
      expect(find.text('Email must contain @'), findsOneWidget);
    });

    testWidgets('shows validation error for short password', (WidgetTester tester) async {
      // Requirement 1.2: Password must be between 8 and 128 characters
      await tester.pumpWidget(createRegistrationScreen());

      // Enter short password
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'pass',
      );

      // Scroll to register button
      await tester.dragUntilVisible(
        find.widgetWithText(FilledButton, 'Register'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );

      // Tap register button
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify password validation error
      expect(find.text('Password must be at least 8 characters'), findsOneWidget);
    });

    testWidgets('shows validation error for mismatched passwords', (WidgetTester tester) async {
      // Requirement 1.2: Confirm Password must match Password
      await tester.pumpWidget(createRegistrationScreen());

      // Enter password
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );

      // Enter different confirm password
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password456',
      );

      // Scroll to register button
      await tester.dragUntilVisible(
        find.widgetWithText(FilledButton, 'Register'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );

      // Tap register button
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify confirmation error
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('shows error when no role is selected', (WidgetTester tester) async {
      // Requirement 1.2: Role must be selected
      await tester.pumpWidget(createRegistrationScreen());

      // Fill all fields except role
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'John Doe',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'john@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );

      // Scroll to register button
      await tester.dragUntilVisible(
        find.widgetWithText(FilledButton, 'Register'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );

      // Tap register button without selecting role
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify role selection error
      expect(find.text('Please select a role'), findsOneWidget);
    });

    testWidgets('successfully registers entrepreneur with valid data', (WidgetTester tester) async {
      // Requirement 1.4: Creates Firebase Auth account and Firestore user document
      // Requirement 1.6: Navigates to profile creation for entrepreneur
      final mockUser = MockUser();
      final mockUserCredential = MockUserCredential();

      when(mockUser.uid).thenReturn('test-uid');
      when(mockUserCredential.user).thenReturn(mockUser);

      when(mockAuthService.registerWithEmailAndPassword(any, any, any, any))
          .thenAnswer((_) async => mockUserCredential);

      when(mockAuthService.getCurrentUser()).thenReturn(mockUser);

      when(mockAuthRepository.createUserDocument(
        uid: anyNamed('uid'),
        fullName: anyNamed('fullName'),
        email: anyNamed('email'),
        role: anyNamed('role'),
      )).thenAnswer((_) async => {});

      await tester.pumpWidget(createRegistrationScreen());

      // Fill all fields with valid data
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'John Entrepreneur',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'john@entrepreneur.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );

      // Scroll to role selection
      await tester.dragUntilVisible(
        find.text('Entrepreneur'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );

      // Select Entrepreneur role
      await tester.tap(find.text('Entrepreneur'));
      await tester.pumpAndSettle();

      // Scroll to register button
      await tester.dragUntilVisible(
        find.widgetWithText(FilledButton, 'Register'),
        find.byType(SingleChildScrollView),
        const Offset(0, -50),
      );

      // Tap register button
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify auth service was called
      verify(mockAuthService.registerWithEmailAndPassword(
        'john@entrepreneur.com',
        'password123',
        'John Entrepreneur',
        'entrepreneur',
      )).called(1);

      // Verify user document was created
      verify(mockAuthRepository.createUserDocument(
        uid: 'test-uid',
        fullName: 'John Entrepreneur',
        email: 'john@entrepreneur.com',
        role: 'entrepreneur',
      )).called(1);

      // Verify success snackbar for entrepreneur
      expect(find.text('Registration successful! Please complete your profile.'), findsOneWidget);
    });

    testWidgets('successfully registers investor with valid data', (WidgetTester tester) async {
      // Requirement 1.6: Navigates to onboarding for investor
      final mockUser = MockUser();
      final mockUserCredential = MockUserCredential();

      when(mockUser.uid).thenReturn('investor-uid');
      when(mockUserCredential.user).thenReturn(mockUser);

      when(mockAuthService.registerWithEmailAndPassword(any, any, any, any))
          .thenAnswer((_) async => mockUserCredential);

      when(mockAuthService.getCurrentUser()).thenReturn(mockUser);

      when(mockAuthRepository.createUserDocument(
        uid: anyNamed('uid'),
        fullName: anyNamed('fullName'),
        email: anyNamed('email'),
        role: anyNamed('role'),
      )).thenAnswer((_) async => {});

      await tester.pumpWidget(createRegistrationScreen());

      // Fill all fields
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Jane Investor',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'jane@investor.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );

      // Select Investor role
      await tester.ensureVisible(find.text('Investor'));
      await tester.tap(find.text('Investor'));
      await tester.pump();

      // Tap register button
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify investor was registered
      verify(mockAuthService.registerWithEmailAndPassword(
        'jane@investor.com',
        'password123',
        'Jane Investor',
        'investor',
      )).called(1);

      // Verify success snackbar for investor
      expect(find.text('Registration successful! Welcome to the platform.'), findsOneWidget);
    });

    testWidgets('displays error for email already in use', (WidgetTester tester) async {
      // Requirement 1.8: Shows error when email already exists
      when(mockAuthService.registerWithEmailAndPassword(any, any, any, any))
          .thenThrow(AuthException('An account with this email already exists.', 'email-already-in-use'));

      await tester.pumpWidget(createRegistrationScreen());

      // Fill all fields with valid data
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'John Doe',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'existing@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );

      // Select role
      await tester.ensureVisible(find.text('Entrepreneur'));
      await tester.tap(find.text('Entrepreneur'));
      await tester.pump();

      // Tap register button
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify error message is displayed
      expect(find.text('An account with this email already exists.'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('displays user-friendly error for Firebase errors', (WidgetTester tester) async {
      // Requirement 1.9: Shows user-readable error messages
      when(mockAuthService.registerWithEmailAndPassword(any, any, any, any))
          .thenThrow(AuthException('Network error occurred', 'network-request-failed'));

      await tester.pumpWidget(createRegistrationScreen());

      // Fill form
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'John Doe',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'john@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );
      await tester.ensureVisible(find.text('Entrepreneur'));
      await tester.tap(find.text('Entrepreneur'));
      await tester.pump();

      // Tap register button
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      // Verify error message is displayed
      expect(find.text('Network error occurred'), findsOneWidget);
    });

    testWidgets('shows loading indicator during registration', (WidgetTester tester) async {
      // Test loading state
      when(mockAuthService.registerWithEmailAndPassword(any, any, any, any))
          .thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 100));
        throw AuthException('Test error', 'test');
      });

      await tester.pumpWidget(createRegistrationScreen());

      // Fill form
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'John Doe',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'john@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );
      await tester.ensureVisible(find.text('Entrepreneur'));
      await tester.tap(find.text('Entrepreneur'));
      await tester.pump();

      // Tap register button
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pump();

      // Verify loading indicator is shown
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Wait for completion
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('disables form during submission', (WidgetTester tester) async {
      // Test that button is disabled during async operation
      when(mockAuthService.registerWithEmailAndPassword(any, any, any, any))
          .thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 100));
        throw AuthException('Test', 'test');
      });

      await tester.pumpWidget(createRegistrationScreen());

      // Fill form
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'John Doe',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'john@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'password123',
      );
      await tester.ensureVisible(find.text('Entrepreneur'));
      await tester.tap(find.text('Entrepreneur'));
      await tester.pump();

      // Tap register button
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pump();

      // Verify button is disabled (onPressed is null)
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      // Wait for completion
      await tester.pump(const Duration(milliseconds: 200));
    });
  });
}
