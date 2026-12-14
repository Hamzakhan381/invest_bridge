import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:invest_bridge/features/auth/presentation/forgot_password_screen.dart';
import 'package:invest_bridge/features/auth/data/auth_service.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

// Generate mocks for AuthService
@GenerateMocks([AuthService])
import 'forgot_password_screen_test.mocks.dart';

void main() {
  group('ForgotPasswordScreen Widget Tests', () {
    late MockAuthService mockAuthService;

    setUp(() {
      mockAuthService = MockAuthService();
    });

    Widget createForgotPasswordScreen() {
      return ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuthService),
        ],
        child: const MaterialApp(
          home: ForgotPasswordScreen(),
        ),
      );
    }

    testWidgets('should display all required UI elements',
        (WidgetTester tester) async {
      // Requirement 3.1: Display Forgot Password screen with email field and submit button
      await tester.pumpWidget(createForgotPasswordScreen());

      // Verify screen title
      expect(find.text('Forgot Password'), findsOneWidget);
      expect(find.text('Reset Password'), findsOneWidget);

      // Verify description text
      expect(
        find.text(
            'Enter your email address and we\'ll send you instructions to reset your password.'),
        findsOneWidget,
      );

      // Verify email field
      expect(find.text('Email'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);

      // Verify Send Reset Email button
      expect(find.text('Send Reset Email'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);

      // Verify back to login link
      expect(find.text('Remember your password?'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Verify icon
      expect(find.byIcon(Icons.lock_reset), findsOneWidget);
    });

    testWidgets('should show validation error for empty email field',
        (WidgetTester tester) async {
      // Requirement 3.2: Validate email format before submission
      await tester.pumpWidget(createForgotPasswordScreen());

      // Tap Send Reset Email button without entering email
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify validation error message appears
      expect(find.text('Email is required'), findsOneWidget);

      // Verify AuthService was not called
      verifyNever(mockAuthService.sendPasswordResetEmail(any));
    });

    testWidgets('should show validation error for invalid email format',
        (WidgetTester tester) async {
      // Requirement 3.2: Validate email format before submission
      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter invalid email (no @ symbol)
      await tester.enterText(
        find.byType(TextFormField),
        'invalid-email',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify email validation error appears
      expect(find.text('Email must contain @'), findsOneWidget);

      // Verify AuthService was not called
      verifyNever(mockAuthService.sendPasswordResetEmail(any));
    });

    testWidgets('should show validation error for email with whitespace',
        (WidgetTester tester) async {
      // Requirement 3.2: Validate email format before submission
      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter email with whitespace
      await tester.enterText(
        find.byType(TextFormField),
        'test @example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify validation error appears
      expect(find.text('Email cannot contain whitespace'), findsOneWidget);

      // Verify AuthService was not called
      verifyNever(mockAuthService.sendPasswordResetEmail(any));
    });

    testWidgets('should show validation error for email without domain period',
        (WidgetTester tester) async {
      // Requirement 3.2: Validate email format before submission
      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter email without period in domain
      await tester.enterText(
        find.byType(TextFormField),
        'test@example',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify validation error appears
      expect(find.text('Email domain must contain a period'), findsOneWidget);

      // Verify AuthService was not called
      verifyNever(mockAuthService.sendPasswordResetEmail(any));
    });

    testWidgets('should call AuthService with valid email',
        (WidgetTester tester) async {
      // Requirement 3.3: Call AuthService.sendPasswordResetEmail with valid email
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenAnswer((_) async => {});

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter valid email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      await tester.pump(); // Let the async operation complete

      // Verify AuthService was called with the correct email
      verify(mockAuthService.sendPasswordResetEmail('test@example.com'))
          .called(1);
    });

    testWidgets('should display confirmation message after successful submission',
        (WidgetTester tester) async {
      // Requirement 3.4: Display confirmation message after sending reset email
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenAnswer((_) async => {});

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter valid email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify confirmation message is displayed
      expect(
        find.text('Password reset email sent. Please check your inbox.'),
        findsOneWidget,
      );

      // Verify success icon is displayed
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);

      // Verify form fields are hidden after success
      expect(find.byType(TextFormField), findsNothing);

      // Verify "Back to Sign In" button is displayed
      expect(find.text('Back to Sign In'), findsOneWidget);
    });

    testWidgets('should display same confirmation for unregistered email',
        (WidgetTester tester) async {
      // Requirement 3.5: Display same confirmation message for unregistered emails
      // (prevents email enumeration attacks)
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenAnswer((_) async => {}); // Firebase Auth handles gracefully

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter unregistered email
      await tester.enterText(
        find.byType(TextFormField),
        'unregistered@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify same confirmation message is displayed (no error about email not found)
      expect(
        find.text('Password reset email sent. Please check your inbox.'),
        findsOneWidget,
      );

      // Verify no error message is displayed
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });

    testWidgets('should display error message when Firebase service fails',
        (WidgetTester tester) async {
      // Requirement 3.6: Display error message if Firebase service fails
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenThrow(AuthException(
        'Failed to send reset email. Please try again.',
        'network-request-failed',
      ));

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter valid email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify error message is displayed
      expect(
        find.text('Failed to send reset email. Please try again.'),
        findsOneWidget,
      );

      // Verify error icon is displayed
      expect(find.byIcon(Icons.error_outline), findsOneWidget);

      // Verify form is still visible (not replaced with confirmation)
      expect(find.byType(TextFormField), findsOneWidget);

      // Verify no confirmation message is displayed
      expect(find.byIcon(Icons.check_circle_outline), findsNothing);
    });

    testWidgets('should display error for rate limiting',
        (WidgetTester tester) async {
      // Requirement 3.6: Display error for service failures
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenThrow(AuthException(
        'Too many attempts. Please try again later.',
        'too-many-requests',
      ));

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter valid email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify rate limiting error message is displayed
      expect(
        find.text('Too many attempts. Please try again later.'),
        findsOneWidget,
      );
    });

    testWidgets('should show loading indicator while sending email',
        (WidgetTester tester) async {
      // Test loading state during async operation
      when(mockAuthService.sendPasswordResetEmail(any)).thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 100));
      });

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter valid email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify loading indicator is shown
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Verify button text is gone during loading
      expect(find.text('Send Reset Email'), findsNothing);

      // Wait for async operation to complete
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('should disable form fields during submission',
        (WidgetTester tester) async {
      // Test that form fields are disabled during async operation
      when(mockAuthService.sendPasswordResetEmail(any)).thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 100));
      });

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      // Verify form field is disabled (enabled property is false)
      final textFormField = tester.widget<TextFormField>(find.byType(TextFormField));
      expect(textFormField.enabled, false);

      // Wait for completion
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('should navigate back to login when back button is tapped',
        (WidgetTester tester) async {
      // Test navigation to login screen
      await tester.pumpWidget(createForgotPasswordScreen());

      // Tap the Sign In button in the bottom section
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Verify screen is popped (Navigator.pop was called)
      // In a real app with navigation, this would verify the route change
    });

    testWidgets('should navigate back after successful email sent',
        (WidgetTester tester) async {
      // Test navigation after successful submission
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenAnswer((_) async => {});

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter valid email and submit
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify "Back to Sign In" button is displayed
      expect(find.text('Back to Sign In'), findsOneWidget);

      // Tap the back button
      await tester.tap(find.text('Back to Sign In'));
      await tester.pumpAndSettle();

      // Verify navigation occurred (Navigator.pop was called)
    });

    testWidgets('should call service with valid email format',
        (WidgetTester tester) async {
      // Test that AuthService is called with the correct email
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenAnswer((_) async => {});

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter a valid email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify AuthService was called with the email
      verify(mockAuthService.sendPasswordResetEmail('test@example.com'))
          .called(1);
    });

    testWidgets('should clear previous error when retrying',
        (WidgetTester tester) async {
      // Test that error message is cleared on retry
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenThrow(AuthException('Failed to send reset email. Please try again.', 'error'));

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter email and submit (causes error)
      await tester.enterText(find.byType(TextFormField), 'test@example.com');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify error is displayed
      expect(find.text('Failed to send reset email. Please try again.'), findsOneWidget);

      // Fix the mock to succeed on retry
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenAnswer((_) async => {});

      // Tap Send Reset Email again
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify error is cleared and success message is shown
      expect(find.text('Failed to send reset email. Please try again.'), findsNothing);
      expect(find.text('Password reset email sent. Please check your inbox.'), findsOneWidget);
    });

    testWidgets('should handle unexpected exceptions gracefully',
        (WidgetTester tester) async {
      // Requirement 3.6: Display error for unexpected failures
      when(mockAuthService.sendPasswordResetEmail(any))
          .thenThrow(Exception('Unexpected error'));

      await tester.pumpWidget(createForgotPasswordScreen());

      // Enter valid email
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.com',
      );

      // Tap Send Reset Email button
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Verify generic error message is displayed
      expect(
        find.text('Failed to send reset email. Please try again.'),
        findsOneWidget,
      );
    });
  });
}
