import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../domain/entrepreneur_profile_model.dart';
import '../providers/entrepreneur_providers.dart';
import '../../admin/presentation/report_submission_dialog.dart';
import '../../auth/providers/auth_providers.dart';
import 'profile_form_screen.dart';

/// Public profile view screen for entrepreneur profiles.
///
/// Accepts a [userId] and loads the matching profile from Firestore. When the
/// signed-in user is the same as [userId], an "Edit Profile" FAB and AppBar
/// action are shown; both navigate to [EntrepreneurProfileFormScreen] in edit
/// mode.
///
/// **Satisfies Requirements:**
/// - 7.8: Shows Display Name, Profile Photo, Bio, and Location to any viewer;
///        also shows Professional Background, Website URL, and LinkedIn URL.
/// - 7.9: Shows a loading indicator while loading; on error shows a message
///        with a Retry button.
class EntrepreneurProfileViewScreen extends ConsumerWidget {
  /// The UID of the entrepreneur whose profile to display.
  final String userId;

  const EntrepreneurProfileViewScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(entrepreneurProfileProvider(userId));
    final currentUserId = ref.watch(currentUserIdProvider);
    final isOwnProfile = currentUserId == userId;

    return profileAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _ErrorScaffold(
        message: error.toString(),
        onRetry: () => ref.invalidate(entrepreneurProfileProvider(userId)),
      ),
      data: (profile) => _ProfileScaffold(
        profile: profile,
        isOwnProfile: isOwnProfile,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loaded state
// ---------------------------------------------------------------------------

class _ProfileScaffold extends StatelessWidget {
  final EntrepreneurProfile profile;
  final bool isOwnProfile;

  const _ProfileScaffold({
    required this.profile,
    required this.isOwnProfile,
  });

  void _openEditScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntrepreneurProfileFormScreen(
          isEditMode: true,
          existingProfile: profile,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(profile.displayName),
        actions: isOwnProfile
            ? [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit Profile',
                  onPressed: () => _openEditScreen(context),
                ),
              ]
            : [
                IconButton(
                  key: const Key('report_user_button'),
                  icon: const Icon(Icons.flag_outlined),
                  tooltip: 'Report User',
                  onPressed: () => ReportSubmissionDialog.show(
                    context,
                    reportedUserId: profile.userId,
                    subjectLabel: profile.displayName,
                  ),
                ),
              ],
      ),
      floatingActionButton: isOwnProfile
          ? FloatingActionButton.extended(
              onPressed: () => _openEditScreen(context),
              icon: const Icon(Icons.edit),
              label: const Text('Edit Profile'),
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Photo + name header ---
            Center(
              child: Column(
                children: [
                  _ProfilePhoto(
                    photoUrl: profile.profilePhotoUrl,
                    radius: 60,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.displayName,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Chip(
                    label: const Text('Entrepreneur'),
                    backgroundColor:
                        Theme.of(context).colorScheme.secondaryContainer,
                    labelStyle: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSecondaryContainer,
                      fontWeight: FontWeight.w500,
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // --- Bio ---
            _SectionHeading(text: 'About'),
            const SizedBox(height: 6),
            Text(profile.bio, style: Theme.of(context).textTheme.bodyLarge),

            const SizedBox(height: 20),

            // --- Professional Background ---
            _SectionHeading(text: 'Professional Background'),
            const SizedBox(height: 6),
            Text(
              profile.professionalBackground,
              style: Theme.of(context).textTheme.bodyLarge,
            ),

            const SizedBox(height: 20),

            // --- Location ---
            _InfoRow(
              icon: Icons.location_on_outlined,
              text: profile.location,
            ),

            // --- Website URL ---
            if (profile.websiteUrl != null &&
                profile.websiteUrl!.isNotEmpty) ...[
              const SizedBox(height: 10),
              _TappableRow(
                icon: Icons.language,
                label: profile.websiteUrl!,
                url: profile.websiteUrl!,
              ),
            ],

            // --- LinkedIn URL ---
            if (profile.linkedInUrl != null &&
                profile.linkedInUrl!.isNotEmpty) ...[
              const SizedBox(height: 10),
              _TappableRow(
                icon: Icons.business_center_outlined,
                label: 'LinkedIn',
                url: profile.linkedInUrl!,
              ),
            ],

            // Space so FAB doesn't cover content
            if (isOwnProfile) const SizedBox(height: 88),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _ProfilePhoto extends StatelessWidget {
  final String? photoUrl;
  final double radius;

  const _ProfilePhoto({this.photoUrl, required this.radius});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    if (hasPhoto) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(photoUrl!),
        backgroundColor: colorScheme.surfaceContainerHighest,
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.person,
        size: radius,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String text;
  const _SectionHeading({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}

class _TappableRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String url;

  const _TappableRow({
    required this.icon,
    required this.label,
    required this.url,
  });

  Future<void> _launch(BuildContext context) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _launch(context),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: colorScheme.primary,
                      decoration: TextDecoration.underline,
                      decorationColor: colorScheme.primary,
                    ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error state
// ---------------------------------------------------------------------------

class _ErrorScaffold extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorScaffold({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Failed to load profile',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
