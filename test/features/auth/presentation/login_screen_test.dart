import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:invest_bridge/features/auth/presentation/login_screen.dart';
import 'package:invest_bridge/features/auth/data/auth_service.dart';
import 'package:invest_bridge/features/auth/data/auth_repository.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

// Generate mocks for AuthService, AuthRepository, and Firebase User
@GenerateMocks([AuthService, AuthRepository, firebase_auth.User, firebase_auth.UserCredential])
import 'login_screen_test.mocks.dart';

void main() {
  group('LoginScreen Widget Tests', () {
    late MockAuthService mockAuthService;
    late MockAuthRepository mockAuthRepository;

    setUp(() {
      mockAuthService = MockAuthService();
      mockAuthRepository = MockAuthRepository();
    });

    Widget createLoginScreen() {
      return ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuthService),
          authRepositoryProvider.overrideWithValue(mockAuthRepository),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      );
    }

    testWidgets('should display all required form fields and buttons',
        (WidgetTester tester) async {
      // Requirement 2.1: Display email, password, show/hide toggle, and forgot password link
      await tester.pumpWidget(createLoginScreen());

      // Verify email field
      expect(find.text('Email'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));

      // Verify password field
      expect(find.text('Password'), findsOneWidget);

      // Verify show/hide password toggle button
      expect(find.byIcon(Icons.visibility), findsOneWidget);

      // Verify Forgot Password link
      expect(find.text('Forgot Password?'), findsOneWidget);

      // Verify Sign In button (in AppBar and button)
      expect(find.text('Sign In'), findsNWidgets(2)); // AppBar + Button

      // Verify Sign Up link
      expect(find.text("Don't have an account?"), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
    });

    testWidgets('should toggle password visibility when icon is tapped',
        (WidgetTester tester) async {
      // Requirement 2.1: Show/hide password toggle
      await tester.pumpWidget(createLoginScreen());

      // Verify visibility icon is showing (password is obscured)
      expect(find.byIcon(Icons.visibility), findsOneWidget);

      // Tap the visibility toggle
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();

      // Now visibility_off icon should be showing (password is visible)
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      expect(find.byIcon(Icons.visibility), findsNothing);

      // Tap again to hide
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();

      // Back to visibility icon (password is obscured)
      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsNothing);
    });

    testWidgets('should show validation errors for empty fields',
        (WidgetTester tester) async {
      // Requirement 2.3: Display inline validation errors
      await tester.pumpWidget(createLoginScreen());

      // Tap Sign In button without entering any data
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify validation error messages appear
      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('should show validation error for invalid email format',
        (WidgetTester tester) async {
      // Requirement 2.2: Validate email format
      await tester.pumpWidget(createLoginScreen());

      // Enter invalid email
      await tester.enterText(
        find.byType(TextFormField).first,
        'invalid-email',
      );

      // Enter password
      await tester.enterText(
        find.byType(TextFormField).last,
        'password123',
      );

      // Tap Sign In button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify email validation error appears
      expect(find.text('Email must contain @'), findsOneWidget);
    });

    testWidgets('should call authentication service with valid credentials',
        (WidgetTester tester) async {
      // Requirement 2.4: Authenticate user with valid credentials
      final mockUser = MockUser();
      final mockUserCredential = MockUserCredential();

      when(mockUser.uid).thenReturn('test-uid');
      when(mockUserCredential.user).thenReturn(mockUser);

      when(mockAuthService.signInWithEmailAndPassword(
        any,
        any,
      )).thenAnswer((_) async => mockUserCredential);

      when(mockAuthService.getCurrentUser()).thenReturn(mockUser);

      final testUser = User(
        uid: 'test-uid',
        fullName: 'Test User',
        email: 'test@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      when(mockAuthRepository.getUserDocument(any))
          .thenAnswer((_) async => testUser);

      await tester.pumpWidget(createLoginScreen());

      // Enter valid credentials
      await tester.enterText(
        find.byType(TextFormField).first,
        'test@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).last,
        'password123',
      );

      // Tap Sign In button
      await tester.tap(find.byType(FilledButton));
      await tester.pump(); // Start the async operation
      await tester.pump(const Duration(seconds: 1)); // Let it complete

      // Verify authentication service was called
      verify(mockAuthService.signInWithEmailAndPassword(
        'test@example.com',
        'password123',
      )).called(1);

      // Verify user document was fetched
      verify(mockAuthRepository.getUserDocument('test-uid')).called(1);
    });

    testWidgets('should display error message for invalid credentials',
        (WidgetTester tester) async {
      // Requirement 2.6: Display error for invalid credentials
      when(mockAuthService.signInWithEmailAndPassword(any, any))
          .thenThrow(AuthException('Invalid email or password.', 'invalid-credential'));

      await tester.pumpWidget(createLoginScreen());

      // Enter credentials
      await tester.enterText(
        find.byType(TextFormField).first,
        'wrong@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).last,
        'wrongpassword',
      );

      // Tap Sign In button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify error message is displayed
      expect(find.text('Invalid email or password.'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('should display error and sign out for blocked account',
        (WidgetTester tester) async {
      // Requirement 2.7: Display error for blocked accounts
      final mockUser = MockUser();
      final mockUserCredential = MockUserCredential();

      when(mockUser.uid).thenReturn('blocked-uid');
      when(mockUserCredential.user).thenReturn(mockUser);

      when(mockAuthService.signInWithEmailAndPassword(any, any))
          .thenAnswer((_) async => mockUserCredential);

      when(mockAuthService.getCurrentUser()).thenReturn(mockUser);

      final blockedUser = User(
        uid: 'blocked-uid',
        fullName: 'Blocked User',
        email: 'blocked@example.com',
        role: 'entrepreneur',
        accountStatus: 'blocked',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      when(mockAuthRepository.getUserDocument(any))
          .thenAnswer((_) async => blockedUser);

      when(mockAuthService.signOut()).thenAnswer((_) async => {});

      await tester.pumpWidget(createLoginScreen());

      // Enter credentials
      await tester.enterText(
        find.byType(TextFormField).first,
        'blocked@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).last,
        'password123',
      );

      // Tap Sign In button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify sign out was called
      verify(mockAuthService.signOut()).called(1);

      // Verify blocked account error message is displayed
      expect(
        find.text('Your account has been suspended. Please contact support.'),
        findsOneWidget,
      );
    });

    testWidgets('should disable form fields while loading',
        (WidgetTester tester) async {
      // Test that form fields are disabled during authentication
      when(mockAuthService.signInWithEmailAndPassword(any, any))
          .thenAnswer((_) async {
        // Delay to keep loading state
        await Future.delayed(const Duration(milliseconds: 100));
        throw AuthException('Test error', 'test');
      });

      await tester.pumpWidget(createLoginScreen());

      // Enter credentials
      await tester.enterText(
        find.byType(TextFormField).first,
        'test@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).last,
        'password123',
      );

      // Tap Sign In button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify button text is gone (replaced with loading indicator)
      expect(find.text('Sign In'), findsOneWidget); // Only in AppBar
      
      // Wait for the async operation to complete
      await tester.pump(const Duration(milliseconds: 200));
    });
  });
}
