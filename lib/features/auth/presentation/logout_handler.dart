import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../data/auth_service.dart';
import '../providers/auth_providers.dart';

/// A reusable logout button widget that shows a confirmation dialog before
/// signing the user out.
///
/// Shows [LogoutConfirmationDialog] on tap. On confirmation, calls
/// [AuthService.signOut] via [authServiceProvider] and navigates to `/login`.
/// If sign-out fails, displays an error [SnackBar].
///
/// **Validates: Requirements 4.1, 4.2, 4.3, 4.4**
///
/// - Requirement 4.1: Logout option accessible from main navigation menus
/// - Requirement 4.2: Displays confirmation dialog before proceeding
/// - Requirement 4.3: Signs out user and navigates to Login screen on confirm
/// - Requirement 4.4: Displays error message if sign-out call fails
class LogoutButton extends ConsumerWidget {
  /// Optional label text; defaults to "Logout".
  final String? label;

  /// Optional icon; defaults to [Icons.logout].
  final IconData? icon;

  const LogoutButton({
    super.key,
    this.label,
    this.icon,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextButton.icon(
      onPressed: () => _handleLogout(context, ref),
      icon: Icon(icon ?? Icons.logout),
      label: Text(label ?? 'Logout'),
    );
  }

  /// Shows a confirmation dialog and, if confirmed, signs the user out.
  ///
  /// **Validates: Requirements 4.2, 4.3, 4.4**
  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    // Requirement 4.2: Show confirmation dialog before proceeding.
    final confirmed = await LogoutConfirmationDialog.show(context);
    if (!confirmed) return;

    // Guard against the widget being unmounted while the dialog was open.
    if (!context.mounted) return;

    try {
      final authService = ref.read(authServiceProvider);

      // Requirement 4.3: Sign out from Firebase Authentication.
      await authService.signOut();

      // Guard again after the async sign-out call.
      if (!context.mounted) return;

      // Requirement 4.3: Navigate to login screen after successful sign-out.
      context.go('/login');
    } on AuthException catch (e) {
      // Requirement 4.4: Display error SnackBar if sign-out fails.
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      // Requirement 4.4: Fallback error message for unexpected failures.
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logout failed. Please try again.'),
        ),
      );
    }
  }
}

/// A variant of [LogoutButton] rendered as an [IconButton].
///
/// Suitable for use in an [AppBar] or compact navigation menus where
/// text labels are not desired.
///
/// **Validates: Requirements 4.1, 4.2, 4.3, 4.4**
class LogoutIconButton extends ConsumerWidget {
  const LogoutIconButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: const Icon(Icons.logout),
      tooltip: 'Logout',
      onPressed: () => _handleLogout(context, ref),
    );
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    // Requirement 4.2: Show confirmation dialog before proceeding.
    final confirmed = await LogoutConfirmationDialog.show(context);
    if (!confirmed) return;

    if (!context.mounted) return;

    try {
      final authService = ref.read(authServiceProvider);

      // Requirement 4.3: Sign out from Firebase Authentication.
      await authService.signOut();

      if (!context.mounted) return;

      // Requirement 4.3: Navigate to login screen after successful sign-out.
      context.go('/login');
    } on AuthException catch (e) {
      // Requirement 4.4: Display error SnackBar if sign-out fails.
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      // Requirement 4.4: Fallback error message for unexpected failures.
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logout failed. Please try again.'),
        ),
      );
    }
  }
}
