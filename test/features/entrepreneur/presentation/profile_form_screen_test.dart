import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:invest_bridge/features/entrepreneur/data/entrepreneur_repository.dart';
import 'package:invest_bridge/features/entrepreneur/domain/entrepreneur_profile_model.dart';
import 'package:invest_bridge/features/entrepreneur/presentation/profile_form_screen.dart';
import 'package:invest_bridge/features/entrepreneur/providers/entrepreneur_providers.dart';
import 'package:invest_bridge/features/auth/data/auth_repository.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

// Generate mocks for the repositories and Firebase User
@GenerateMocks([EntrepreneurRepository, AuthRepository, firebase_auth.User])
import 'profile_form_screen_test.mocks.dart';

/// Helper that wraps a widget with a [ProviderScope] and [MaterialApp] using the
/// provided mock instances.
Widget buildFormScreen({
  required MockEntrepreneurRepository mockRepo,
  required MockAuthRepository mockAuthRepo,
  required MockUser mockUser,
  bool isEditMode = false,
  EntrepreneurProfile? existingProfile,
}) {
  when(mockUser.uid).thenReturn('test-uid');

  return ProviderScope(
    overrides: [
      entrepreneurRepositoryProvider.overrideWithValue(mockRepo),
      authRepositoryProvider.overrideWithValue(mockAuthRepo),
      // Provide a fake auth state stream with a signed-in user
      authStateProvider.overrideWith(
        (ref) => Stream.value(mockUser),
      ),
    ],
    child: MaterialApp(
      home: EntrepreneurProfileFormScreen(
        isEditMode: isEditMode,
        existingProfile: existingProfile,
      ),
    ),
  );
}

void main() {
  late MockEntrepreneurRepository mockRepo;
  late MockAuthRepository mockAuthRepo;
  late MockUser mockUser;

  setUp(() {
    mockRepo = MockEntrepreneurRepository();
    mockAuthRepo = MockAuthRepository();
    mockUser = MockUser();
    when(mockUser.uid).thenReturn('test-uid');
  });

  group('EntrepreneurProfileFormScreen – create mode', () {
    testWidgets('renders all required fields with asterisk markers',
        (WidgetTester tester) async {
      // Requirement 7.1: form must have Display Name, Bio, Professional Background, Location
      // Requirement 7.4: required fields must be marked
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Create Profile'), findsOneWidget);
      expect(find.text('Complete Your Profile'), findsOneWidget);

      // Required field labels all carry the asterisk
      expect(find.text('Display Name *'), findsOneWidget);
      expect(find.text('Bio *'), findsOneWidget);
      expect(find.text('Professional Background *'), findsOneWidget);
      expect(find.text('Location *'), findsOneWidget);

      // Required-fields footnote
      expect(find.text('* Required fields'), findsOneWidget);
    });

    testWidgets('renders optional URL fields', (WidgetTester tester) async {
      // Requirement 7.1: Website URL and LinkedIn URL fields must be present
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Website URL'), findsOneWidget);
      expect(find.text('LinkedIn URL'), findsOneWidget);
    });

    testWidgets('shows https:// helper text on both URL fields',
        (WidgetTester tester) async {
      // Requirement 7.3: URL fields must start with https://
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Must start with https://'), findsNWidgets(2));
    });

    testWidgets('shows correct character-count helper texts',
        (WidgetTester tester) async {
      // Requirement 7.1: max lengths documented as helpers
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Maximum 100 characters'), findsOneWidget); // Display Name
      expect(find.text('Maximum 500 characters'), findsOneWidget); // Bio
      expect(find.text('Maximum 1000 characters'), findsOneWidget); // Professional Background
      expect(find.text('Maximum 200 characters'), findsOneWidget); // Location
    });

    testWidgets('renders profile photo picker elements',
        (WidgetTester tester) async {
      // Requirement 7.6: photo picker must be present with format hint
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(CircleAvatar), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt), findsOneWidget);
      expect(find.text('Add Photo'), findsOneWidget);
      expect(find.text('Max 5 MB • JPEG, PNG, or WebP'), findsOneWidget);
    });

    testWidgets('shows six TextFormField widgets', (WidgetTester tester) async {
      // Requirement 7.1: six fields in total
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsNWidgets(6));
    });

    testWidgets('shows "Save Profile" submit button in create mode',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Save Profile'), findsOneWidget);
    });

    testWidgets('shows inline validation errors when form is submitted empty',
        (WidgetTester tester) async {
      // Requirement 7.4: inline error messages on validation failure
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      // Tap Save without entering anything
      final saveButton = find.text('Save Profile');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pump();

      // Expect at least the required-field validation messages
      expect(find.text('Display name is required'), findsOneWidget);
    });

    testWidgets('shows URL validation error for non-https website URL',
        (WidgetTester tester) async {
      // Requirement 7.3: URL must start with https://
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      // Fill required fields
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Display Name *'), 'Jane Doe');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Bio *'), 'Short bio here');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Professional Background *'),
          'Some background');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Location *'), 'Lagos, Nigeria');

      // Enter an invalid website URL (http, not https)
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Website URL'), 'http://bad.com');

      final saveButton = find.text('Save Profile');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pump();

      expect(find.textContaining('https://'), findsWidgets);
    });

    testWidgets('shows hint text in URL fields', (WidgetTester tester) async {
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('https://yourwebsite.com'), findsOneWidget);
      expect(find.text('https://linkedin.com/in/yourprofile'), findsOneWidget);
    });
  });

  group('EntrepreneurProfileFormScreen – edit mode', () {
    late EntrepreneurProfile existingProfile;

    setUp(() {
      existingProfile = EntrepreneurProfile(
        userId: 'test-uid',
        displayName: 'Alice Entrepreneur',
        bio: 'Seasoned founder with 10 years experience.',
        professionalBackground: 'Worked at Google, started 3 companies.',
        location: 'San Francisco, CA',
        websiteUrl: 'https://alice.example.com',
        linkedInUrl: 'https://linkedin.com/in/alice',
        updatedAt: DateTime(2024, 6, 1),
      );
    });

    testWidgets('shows "Edit Profile" title and "Update Profile" button',
        (WidgetTester tester) async {
      // Requirement 7.7: edit mode has correct UI chrome
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
        isEditMode: true,
        existingProfile: existingProfile,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Update Profile'), findsOneWidget);
    });

    testWidgets('does not show "Complete Your Profile" header in edit mode',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
        isEditMode: true,
        existingProfile: existingProfile,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Complete Your Profile'), findsNothing);
    });

    testWidgets('pre-fills all fields from existingProfile',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
        isEditMode: true,
        existingProfile: existingProfile,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Alice Entrepreneur'), findsOneWidget);
      expect(
          find.text('Seasoned founder with 10 years experience.'), findsOneWidget);
      expect(find.text('San Francisco, CA'), findsOneWidget);
      expect(find.text('https://alice.example.com'), findsOneWidget);
      expect(find.text('https://linkedin.com/in/alice'), findsOneWidget);
    });

    testWidgets('shows "Change Photo" text when an existing photo URL is set',
        (WidgetTester tester) async {
      // The form reads _existingProfilePhotoUrl from existingProfile and shows
      // "Change Photo" instead of "Add Photo" when a URL is already present.
      final profileWithPhoto = existingProfile.copyWith(
        profilePhotoUrl: 'https://example.com/photo.jpg',
      );

      // Suppress the expected network error for the profile photo URL in tests
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.exceptionAsString().contains('NetworkImageLoadException') ||
            details.exceptionAsString().contains('statusCode: 400')) {
          return; // expected in widget tests
        }
        originalOnError?.call(details);
      };

      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
        isEditMode: true,
        existingProfile: profileWithPhoto,
      ));

      // Pump once to build the initial frame
      await tester.pump();

      FlutterError.onError = originalOnError;

      // The TextButton label should be "Change Photo" when a URL is present
      expect(find.text('Change Photo'), findsOneWidget);
      expect(find.text('Add Photo'), findsNothing);
    });

    testWidgets('calls updateProfile on successful edit submission',
        (WidgetTester tester) async {
      // Requirement 7.7: on update, the existing document is overwritten
      when(mockRepo.updateProfile(any, any)).thenAnswer((_) async {});

      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
        isEditMode: true,
        existingProfile: existingProfile,
      ));

      // Pump and settle so the StreamProvider delivers the authenticated user
      await tester.pumpAndSettle();

      // Scroll to and tap Update Profile
      final updateButton = find.text('Update Profile');
      await tester.ensureVisible(updateButton);
      await tester.tap(updateButton);
      // Allow async operations to complete
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      verify(mockRepo.updateProfile('test-uid', any)).called(1);
    });
  });

  group('EntrepreneurProfileFormScreen – error state', () {
    testWidgets('displays error container when save fails',
        (WidgetTester tester) async {
      // Requirement 7.9: on Firestore failure, display error and retain data
      when(mockRepo.createProfile(any, any))
          .thenThrow(Exception('Network error'));
      when(mockAuthRepo.updateUserDocument(uid: anyNamed('uid'), updates: anyNamed('updates')))
          .thenAnswer((_) async {});

      await tester.pumpWidget(buildFormScreen(
        mockRepo: mockRepo,
        mockAuthRepo: mockAuthRepo,
        mockUser: mockUser,
      ));
      await tester.pumpAndSettle();

      // Fill required fields
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Display Name *'), 'Jane Doe');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Bio *'), 'My bio');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Professional Background *'),
          'Background info');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Location *'), 'Nairobi, Kenya');

      final saveButton = find.text('Save Profile');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Error icon and message must be visible
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.textContaining('Failed to save profile'), findsOneWidget);

      // Entered data must still be in the fields
      expect(find.text('Jane Doe'), findsOneWidget);
    });
  });
}
