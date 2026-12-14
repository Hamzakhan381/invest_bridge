import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/investor_profile_model.dart';
import '../providers/investor_providers.dart';
import '../../admin/presentation/report_submission_dialog.dart';
import '../../auth/providers/auth_providers.dart';
import '../../../shared/utils/constants.dart';
import 'profile_form_screen.dart';

/// Public profile view screen for investors.
///
/// Displays an investor's public profile information. Shows an "Edit Profile"
/// button only when the viewing user is the profile owner.
///
/// **Satisfies Requirements:**
/// - 8.7: Displays Investor's Display Name, Profile Photo, Bio, Investor Type,
///        and Preferred Industries when an Entrepreneur views their profile.
class InvestorProfileViewScreen extends ConsumerWidget {
  /// The user ID of the investor whose profile to display.
  final String userId;

  const InvestorProfileViewScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(investorProfileProvider(userId));
    final authState = ref.watch(authStateProvider);
    final currentUserId = authState.value?.uid;
    final isOwnProfile = currentUserId == userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Investor Profile'),
        actions: [
          if (!isOwnProfile && currentUserId != null)
            IconButton(
              key: const Key('report_user_button'),
              icon: const Icon(Icons.flag_outlined),
              tooltip: 'Report User',
              onPressed: () {
                final existing = profileAsync.valueOrNull;
                ReportSubmissionDialog.show(
                  context,
                  reportedUserId: userId,
                  subjectLabel: existing?.displayName ?? 'User',
                );
              },
            ),
          if (isOwnProfile)
            IconButton(
              key: const Key('editProfileButton'),
              icon: const Icon(Icons.edit),
              tooltip: 'Edit Profile',
              onPressed: () {
                final existing = profileAsync.valueOrNull;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => InvestorProfileFormScreen(
                      isEditMode: existing != null,
                      existingProfile: existing,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            key: Key('loadingIndicator'),
          ),
        ),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Failed to load profile. Please try again.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                key: const Key('retryButton'),
                onPressed: () =>
                    ref.refresh(investorProfileProvider(userId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (profile) {
          if (profile == null) {
            return const Center(
              child: Text('Profile not found.'),
            );
          }
          return _ProfileContent(
            profile: profile,
            isOwnProfile: isOwnProfile,
          );
        },
      ),
    );
  }
}

/// Displays the content of an investor's profile.
class _ProfileContent extends StatelessWidget {
  final InvestorProfile profile;
  final bool isOwnProfile;

  const _ProfileContent({
    required this.profile,
    required this.isOwnProfile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile header: photo + display name
          Row(
            children: [
              CircleAvatar(
                key: const Key('profileAvatar'),
                radius: 48,
                backgroundColor: colorScheme.primaryContainer,
                backgroundImage: profile.profilePhotoUrl != null &&
                        profile.profilePhotoUrl!.isNotEmpty
                    ? NetworkImage(profile.profilePhotoUrl!)
                    : null,
                child: profile.profilePhotoUrl == null ||
                        profile.profilePhotoUrl!.isEmpty
                    ? Icon(
                        Icons.person,
                        size: 48,
                        color: colorScheme.onPrimaryContainer,
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      key: const Key('displayName'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      investorTypeLabels[profile.investorType] ??
                          profile.investorType,
                      key: const Key('investorType'),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Bio section
          if (profile.bio.isNotEmpty) ...[
            Text(
              'Bio',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              profile.bio,
              key: const Key('bio'),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
          ],

          // Investment range section
          Text(
            'Investment Range',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${currencyLabels[profile.currency] ?? profile.currency}  '
            '${_formatAmount(profile.minInvestmentAmount)} – '
            '${_formatAmount(profile.maxInvestmentAmount)}',
            key: const Key('investmentRange'),
            style: theme.textTheme.bodyLarge,
          ),

          const SizedBox(height: 24),

          // Preferred industries section
          Text(
            'Preferred Industries',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            key: const Key('preferredIndustriesWrap'),
            spacing: 8,
            runSpacing: 4,
            children: profile.preferredIndustries.map((industry) {
              return Chip(
                key: Key('industryChip_$industry'),
                label: Text(industryLabels[industry] ?? industry),
                backgroundColor: colorScheme.secondaryContainer,
                labelStyle: TextStyle(color: colorScheme.onSecondaryContainer),
              );
            }).toList(),
          ),

          if (isOwnProfile) ...[
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('editProfileTextButton'),
                icon: const Icon(Icons.edit),
                label: const Text('Edit Profile'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => InvestorProfileFormScreen(
                        isEditMode: true,
                        existingProfile: profile,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K';
    }
    return amount.toStringAsFixed(0);
  }
}
