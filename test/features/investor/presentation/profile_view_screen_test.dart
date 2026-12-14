import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/investor/domain/investor_profile_model.dart';
import 'package:invest_bridge/features/investor/presentation/profile_view_screen.dart';
import 'package:invest_bridge/features/investor/providers/investor_providers.dart';
import 'package:invest_bridge/shared/utils/constants.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateMocks([firebase_auth.User])
import 'profile_view_screen_test.mocks.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

InvestorProfile _sampleProfile({String userId = 'investor-uid'}) =>
    InvestorProfile(
      userId: userId,
      displayName: 'Alice Investor',
      bio: 'Passionate about clean-tech investments.',
      investorType: 'angel',
      preferredIndustries: ['technology', 'energy'],
      minInvestmentAmount: 50000,
      maxInvestmentAmount: 2000000,
      currency: 'USD',
      updatedAt: DateTime(2024, 6, 1),
    );

/// Returns a widget tree with the profile view screen, overriding providers
/// so no real Firebase calls are made.
Widget buildViewScreen({
  required String profileUserId,
  required AsyncValue<InvestorProfile?> profileState,
  String? currentUserId,
}) {
  final mockCurrentUser = currentUserId != null ? _buildMockUser(currentUserId) : null;

  return ProviderScope(
    overrides: [
      investorProfileProvider(profileUserId).overrideWith(
        (ref) async {
          if (profileState is AsyncError<InvestorProfile?>) {
            final err = (profileState as AsyncError<InvestorProfile?>).error;
            // ignore: only_throw_errors
            throw err;
          }
          return profileState.valueOrNull;
        },
      ),
      authStateProvider.overrideWith(
        (ref) => Stream.value(mockCurrentUser),
      ),
    ],
    child: MaterialApp(
      home: InvestorProfileViewScreen(userId: profileUserId),
    ),
  );
}

MockUser _buildMockUser(String uid) {
  final user = MockUser();
  when(user.uid).thenReturn(uid);
  return user;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  // =========================================================================
  // Requirement 8.7 — Investor profile data is displayed
  // =========================================================================
  group('Profile data display (Req 8.7)', () {
    testWidgets('displays Display Name', (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Alice Investor'), findsOneWidget);
    });

    testWidgets('displays Investor Type label', (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      // 'angel' maps to 'Angel Investor'
      expect(find.text(investorTypeLabels['angel']!), findsOneWidget);
    });

    testWidgets('displays Bio text', (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      expect(
        find.text('Passionate about clean-tech investments.'),
        findsOneWidget,
      );
    });

    testWidgets('displays preferred industry chips', (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      // Chip labels use industryLabels map
      expect(find.text(industryLabels['technology']!), findsOneWidget);
      expect(find.text(industryLabels['energy']!), findsOneWidget);
    });

    testWidgets('displays investment range with currency',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      // Range text includes currency label and formatted amounts
      final rangeFinder = find.byKey(const Key('investmentRange'));
      expect(rangeFinder, findsOneWidget);

      final rangeText = tester.widget<Text>(rangeFinder).data ?? '';
      expect(rangeText, contains(currencyLabels['USD']!));
      // 50000 → '50K', 2000000 → '2.0M'
      expect(rangeText, contains('50K'));
      expect(rangeText, contains('2.0M'));
    });

    testWidgets('renders profile photo avatar', (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profileAvatar')), findsOneWidget);
    });

    testWidgets('shows person icon when no photo URL is set',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      // No profilePhotoUrl means the person icon is shown
      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('displays industry section heading',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Preferred Industries'), findsOneWidget);
    });
  });

  // =========================================================================
  // Requirement 8.1 — Loading state
  // =========================================================================
  group('Loading state (Req 8.1)', () {
    testWidgets('shows loading indicator while profile is loading',
        (WidgetTester tester) async {
      // Use a completer that never completes to keep loading state
      final completer = Completer<InvestorProfile?>();
      
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investorProfileProvider('investor-uid').overrideWith(
              (ref) => completer.future,
            ),
            authStateProvider.overrideWith(
              (ref) => Stream.value(null),
            ),
          ],
          child: const MaterialApp(
            home: InvestorProfileViewScreen(userId: 'investor-uid'),
          ),
        ),
      );

      await tester.pump(); // allow first frame

      expect(find.byKey(const Key('loadingIndicator')), findsOneWidget);
      
      // Clean up: complete the completer to avoid pending timer warnings
      completer.complete(null);
      await tester.pumpAndSettle();
    });
  });

  // =========================================================================
  // Error state
  // =========================================================================
  group('Error state', () {
    testWidgets('shows error message when profile fetch fails',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investorProfileProvider('investor-uid').overrideWith(
              (ref) async => throw Exception('Firestore unavailable'),
            ),
            authStateProvider.overrideWith(
              (ref) => Stream.value(null),
            ),
          ],
          child: const MaterialApp(
            home: InvestorProfileViewScreen(userId: 'investor-uid'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Failed to load profile. Please try again.'),
        findsOneWidget,
      );
    });

    testWidgets('shows Retry button in error state',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investorProfileProvider('investor-uid').overrideWith(
              (ref) async => throw Exception('Firestore unavailable'),
            ),
            authStateProvider.overrideWith(
              (ref) => Stream.value(null),
            ),
          ],
          child: const MaterialApp(
            home: InvestorProfileViewScreen(userId: 'investor-uid'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retryButton')), findsOneWidget);
    });

    testWidgets('shows "Profile not found" when profile data is null',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: const AsyncData(null),
        currentUserId: 'entrepreneur-uid',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Profile not found.'), findsOneWidget);
    });
  });

  // =========================================================================
  // Requirement 8.7 — "Edit Profile" only shown to profile owner
  // =========================================================================
  group('Edit Profile button visibility (Req 8.7)', () {
    testWidgets('shows Edit Profile button when viewing own profile',
        (WidgetTester tester) async {
      const ownUserId = 'investor-uid';

      await tester.pumpWidget(buildViewScreen(
        profileUserId: ownUserId,
        profileState: AsyncData(_sampleProfile(userId: ownUserId)),
        currentUserId: ownUserId, // same user
      ));
      await tester.pumpAndSettle();

      // Edit button appears in the app bar
      expect(find.byKey(const Key('editProfileButton')), findsOneWidget);
      // And as a text button in the content
      expect(find.byKey(const Key('editProfileTextButton')), findsOneWidget);
    });

    testWidgets('hides Edit Profile button when viewing another user profile',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: 'entrepreneur-uid', // different user
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editProfileButton')), findsNothing);
      expect(find.byKey(const Key('editProfileTextButton')), findsNothing);
    });

    testWidgets('hides Edit Profile button when not authenticated',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildViewScreen(
        profileUserId: 'investor-uid',
        profileState: AsyncData(_sampleProfile()),
        currentUserId: null, // unauthenticated
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editProfileButton')), findsNothing);
      expect(find.byKey(const Key('editProfileTextButton')), findsNothing);
    });
  });
}
