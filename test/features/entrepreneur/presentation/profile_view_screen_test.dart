import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:invest_bridge/features/entrepreneur/data/entrepreneur_repository.dart';
import 'package:invest_bridge/features/entrepreneur/domain/entrepreneur_profile_model.dart';
import 'package:invest_bridge/features/entrepreneur/presentation/profile_view_screen.dart';
import 'package:invest_bridge/features/entrepreneur/providers/entrepreneur_providers.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';

// Generate mocks
@GenerateMocks([EntrepreneurRepository])
import 'profile_view_screen_test.mocks.dart';

/// Creates a test widget with the given mock repository and viewer identity.
Widget buildViewScreen({
  required MockEntrepreneurRepository mockRepo,
  required String profileUserId,
  String? viewerUserId, // null means not signed in
}) {
  return ProviderScope(
    overrides: [
      entrepreneurRepositoryProvider.overrideWithValue(mockRepo),
      currentUserIdProvider.overrideWith((ref) => viewerUserId),
    ],
    child: MaterialApp(
      home: EntrepreneurProfileViewScreen(userId: profileUserId),
    ),
  );
}

/// A complete entrepreneur profile fixture used across tests.
EntrepreneurProfile buildProfile({
  String userId = 'entrepreneur-uid',
  String displayName = 'Alice Founder',
  String bio = 'Building the future of fintech.',
  String location = 'Lagos, Nigeria',
  String professionalBackground = 'Former Goldman Sachs analyst.',
  String? websiteUrl,
  String? linkedInUrl,
  String? profilePhotoUrl,
}) {
  return EntrepreneurProfile(
    userId: userId,
    displayName: displayName,
    bio: bio,
    location: location,
    professionalBackground: professionalBackground,
    websiteUrl: websiteUrl,
    linkedInUrl: linkedInUrl,
    profilePhotoUrl: profilePhotoUrl,
    updatedAt: DateTime(2024, 6, 1),
  );
}

void main() {
  late MockEntrepreneurRepository mockRepo;

  setUp(() {
    mockRepo = MockEntrepreneurRepository();
  });

  group('EntrepreneurProfileViewScreen – profile data display', () {
    testWidgets('displays display name, bio, and location',
        (WidgetTester tester) async {
      // Requirement 7.8: Display Name, Bio, and Location must be shown
      final profile = buildProfile();
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Alice Founder'), findsNWidgets(2)); // AppBar title + body header
      expect(find.text('Building the future of fintech.'), findsOneWidget);
      expect(find.text('Lagos, Nigeria'), findsOneWidget);
    });

    testWidgets('displays professional background section',
        (WidgetTester tester) async {
      final profile = buildProfile();
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Professional Background'), findsOneWidget);
      expect(find.text('Former Goldman Sachs analyst.'), findsOneWidget);
    });

    testWidgets('shows website URL when set', (WidgetTester tester) async {
      // Requirement 7.8: optional URL fields rendered when present
      final profile = buildProfile(
        websiteUrl: 'https://alice.example.com',
      );
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('https://alice.example.com'), findsOneWidget);
      expect(find.byIcon(Icons.language), findsOneWidget);
    });

    testWidgets('shows LinkedIn URL when set', (WidgetTester tester) async {
      final profile = buildProfile(
        linkedInUrl: 'https://linkedin.com/in/alice',
      );
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.text('LinkedIn'), findsOneWidget);
      expect(find.byIcon(Icons.business_center_outlined), findsOneWidget);
    });

    testWidgets('does not show website or LinkedIn when URLs are not set',
        (WidgetTester tester) async {
      final profile = buildProfile(); // no websiteUrl, no linkedInUrl
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      // The URL-related widgets should not appear
      expect(find.byIcon(Icons.language), findsNothing);
      expect(find.byIcon(Icons.business_center_outlined), findsNothing);
      expect(find.text('LinkedIn'), findsNothing);
    });

    testWidgets('shows profile photo CircleAvatar', (WidgetTester tester) async {
      // Requirement 7.8: Profile Photo must be displayed
      final profile = buildProfile();
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.byType(CircleAvatar), findsOneWidget);
    });

    testWidgets('shows person icon when no profile photo URL',
        (WidgetTester tester) async {
      final profile = buildProfile(profilePhotoUrl: null);
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.person), findsOneWidget);
    });
  });

  group('EntrepreneurProfileViewScreen – loading and error states', () {
    testWidgets('shows CircularProgressIndicator while profile is loading',
        (WidgetTester tester) async {
      // Requirement 7.8: loading indicator while data is fetched
      final completer = Completer<EntrepreneurProfile>();
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => completer.future);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      // Do NOT pumpAndSettle – we want the loading state
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Cleanup: complete the future so Flutter doesn't leak timers
      completer.complete(buildProfile());
      await tester.pumpAndSettle();
    });

    testWidgets('shows error widget when profile fetch fails',
        (WidgetTester tester) async {
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenThrow(Exception('Not found'));

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Failed to load profile'), findsOneWidget);
    });

    testWidgets('shows Retry button in error state', (WidgetTester tester) async {
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenThrow(Exception('Network error'));

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('EntrepreneurProfileViewScreen – Edit Profile button visibility', () {
    testWidgets(
        'shows "Edit Profile" button when viewing own profile',
        (WidgetTester tester) async {
      // Requirement 7.8: edit button visible only for profile owner
      final profile = buildProfile(userId: 'my-uid');
      when(mockRepo.getProfile('my-uid')).thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'my-uid',
        viewerUserId: 'my-uid', // same user
      ));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets(
        'shows "Edit Profile" icon button in AppBar when viewing own profile',
        (WidgetTester tester) async {
      // Requirement 7.8: AppBar should have edit icon button for owner
      final profile = buildProfile(userId: 'my-uid');
      when(mockRepo.getProfile('my-uid')).thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'my-uid',
        viewerUserId: 'my-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    });

    testWidgets(
        'hides "Edit Profile" button when viewing another user\'s profile',
        (WidgetTester tester) async {
      // Requirement 7.8: investors must not see the edit button
      final profile = buildProfile(userId: 'entrepreneur-uid');
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: 'investor-uid', // different user
      ));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsNothing);
    });

    testWidgets(
        'hides "Edit Profile" button when user is not authenticated',
        (WidgetTester tester) async {
      final profile = buildProfile(userId: 'entrepreneur-uid');
      when(mockRepo.getProfile('entrepreneur-uid'))
          .thenAnswer((_) async => profile);

      await tester.pumpWidget(buildViewScreen(
        mockRepo: mockRepo,
        profileUserId: 'entrepreneur-uid',
        viewerUserId: null, // not signed in
      ));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsNothing);
    });
  });
}


