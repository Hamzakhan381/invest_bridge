import 'package:flutter/material.dart';

/// A consistent confirmation dialog widget used across the application.
///
/// This widget displays a dialog to confirm user actions before proceeding,
/// particularly for destructive or important operations like deleting data,
/// logging out, or withdrawing requests.
///
/// **Validates: Requirements - Consistent UI across all screens**
class ConfirmationDialog extends StatelessWidget {
  /// Title of the dialog
  final String title;

  /// Message/description text
  final String message;

  /// Text for the confirm button (defaults to "Confirm")
  final String confirmText;

  /// Text for the cancel button (defaults to "Cancel")
  final String cancelText;

  /// Whether the action is destructive (uses error color for confirm button)
  final bool isDestructive;

  /// Icon to display in the dialog
  final IconData? icon;

  /// Color for the icon (if null, uses primary or error based on isDestructive)
  final Color? iconColor;

  const ConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    this.isDestructive = false,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveIconColor = iconColor ??
        (isDestructive ? theme.colorScheme.error : theme.colorScheme.primary);

    return AlertDialog(
      icon: icon != null
          ? Icon(
              icon,
              size: 48,
              color: effectiveIconColor,
            )
          : null,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelText),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                )
              : null,
          child: Text(confirmText),
        ),
      ],
    );
  }

  /// Shows a confirmation dialog and returns true if user confirms, false otherwise.
  ///
  /// Example usage:
  /// ```dart
  /// final confirmed = await ConfirmationDialog.show(
  ///   context: context,
  ///   title: 'Delete Proposal',
  ///   message: 'Are you sure you want to delete this proposal? This action cannot be undone.',
  ///   confirmText: 'Delete',
  ///   isDestructive: true,
  /// );
  /// if (confirmed) {
  ///   // Proceed with deletion
  /// }
  /// ```
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = false,
    IconData? icon,
    Color? iconColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmationDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        isDestructive: isDestructive,
        icon: icon,
        iconColor: iconColor,
      ),
    );

    return result ?? false;
  }
}

/// A specialized logout confirmation dialog.
///
/// This is a convenience wrapper for the common logout confirmation use case.
class LogoutConfirmationDialog extends StatelessWidget {
  const LogoutConfirmationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfirmationDialog(
      title: 'Logout',
      message: 'Are you sure you want to logout?',
      confirmText: 'Logout',
      cancelText: 'Cancel',
      icon: Icons.logout,
      isDestructive: false,
    );
  }

  /// Shows a logout confirmation dialog.
  ///
  /// Returns true if user confirms logout, false otherwise.
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const LogoutConfirmationDialog(),
    );

    return result ?? false;
  }
}

/// A specialized delete confirmation dialog.
///
/// This is a convenience wrapper for delete operations.
class DeleteConfirmationDialog extends StatelessWidget {
  /// What is being deleted (e.g., "proposal", "account")
  final String itemName;

  /// Optional detailed message
  final String? details;

  const DeleteConfirmationDialog({
    super.key,
    required this.itemName,
    this.details,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmationDialog(
      title: 'Delete $itemName',
      message: details ??
          'Are you sure you want to delete this $itemName? This action cannot be undone.',
      confirmText: 'Delete',
      cancelText: 'Cancel',
      icon: Icons.delete_outline,
      isDestructive: true,
    );
  }

  /// Shows a delete confirmation dialog.
  ///
  /// Returns true if user confirms deletion, false otherwise.
  ///
  /// Example usage:
  /// ```dart
  /// final confirmed = await DeleteConfirmationDialog.show(
  ///   context: context,
  ///   itemName: 'proposal',
  /// );
  /// ```
  static Future<bool> show({
    required BuildContext context,
    required String itemName,
    String? details,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteConfirmationDialog(
        itemName: itemName,
        details: details,
      ),
    );

    return result ?? false;
  }
}

/// A specialized withdraw confirmation dialog for interest requests.
///
/// This is a convenience wrapper for withdrawing interest requests.
class WithdrawRequestConfirmationDialog extends StatelessWidget {
  const WithdrawRequestConfirmationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfirmationDialog(
      title: 'Withdraw Request',
      message:
          'Are you sure you want to withdraw this interest request? The entrepreneur will be notified.',
      confirmText: 'Withdraw',
      cancelText: 'Cancel',
      icon: Icons.undo,
      isDestructive: false,
    );
  }

  /// Shows a withdraw request confirmation dialog.
  ///
  /// Returns true if user confirms withdrawal, false otherwise.
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const WithdrawRequestConfirmationDialog(),
    );

    return result ?? false;
  }
}

/// A specialized block user confirmation dialog for admin actions.
///
/// This is a convenience wrapper for blocking user accounts.
class BlockUserConfirmationDialog extends StatelessWidget {
  /// Username or display name of the user being blocked
  final String userName;

  const BlockUserConfirmationDialog({
    super.key,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmationDialog(
      title: 'Block User',
      message:
          'Are you sure you want to block $userName? They will no longer be able to access the platform.',
      confirmText: 'Block User',
      cancelText: 'Cancel',
      icon: Icons.block,
      isDestructive: true,
    );
  }

  /// Shows a block user confirmation dialog.
  ///
  /// Returns true if admin confirms blocking the user, false otherwise.
  static Future<bool> show({
    required BuildContext context,
    required String userName,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => BlockUserConfirmationDialog(userName: userName),
    );

    return result ?? false;
  }
}

/// A specialized remove proposal confirmation dialog for admin actions.
///
/// This is a convenience wrapper for removing proposals.
class RemoveProposalConfirmationDialog extends StatelessWidget {
  /// Business name of the proposal being removed
  final String proposalName;

  const RemoveProposalConfirmationDialog({
    super.key,
    required this.proposalName,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmationDialog(
      title: 'Remove Proposal',
      message:
          'Are you sure you want to remove "$proposalName"? The proposal will be hidden from investors.',
      confirmText: 'Remove',
      cancelText: 'Cancel',
      icon: Icons.remove_circle_outline,
      isDestructive: true,
    );
  }

  /// Shows a remove proposal confirmation dialog.
  ///
  /// Returns true if admin confirms removal, false otherwise.
  static Future<bool> show({
    required BuildContext context,
    required String proposalName,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) =>
          RemoveProposalConfirmationDialog(proposalName: proposalName),
    );

    return result ?? false;
  }
}

/// A specialized close proposal confirmation dialog for entrepreneurs.
///
/// This is a convenience wrapper for closing proposals.
class CloseProposalConfirmationDialog extends StatelessWidget {
  const CloseProposalConfirmationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfirmationDialog(
      title: 'Close Proposal',
      message:
          'Are you sure you want to close this proposal? It will be hidden from investors and no new interest requests will be accepted.',
      confirmText: 'Close',
      cancelText: 'Cancel',
      icon: Icons.archive_outlined,
      isDestructive: false,
    );
  }

  /// Shows a close proposal confirmation dialog.
  ///
  /// Returns true if entrepreneur confirms closing, false otherwise.
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const CloseProposalConfirmationDialog(),
    );

    return result ?? false;
  }
}

/// An info dialog for displaying information to the user without confirmation.
///
/// Unlike ConfirmationDialog, this only has an OK button and is used for
/// informational messages rather than confirmations.
class InfoDialog extends StatelessWidget {
  /// Title of the dialog
  final String title;

  /// Message/description text
  final String message;

  /// Text for the OK button (defaults to "OK")
  final String okText;

  /// Icon to display in the dialog
  final IconData? icon;

  /// Color for the icon
  final Color? iconColor;

  const InfoDialog({
    super.key,
    required this.title,
    required this.message,
    this.okText = 'OK',
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      icon: icon != null
          ? Icon(
              icon,
              size: 48,
              color: iconColor ?? theme.colorScheme.primary,
            )
          : null,
      title: Text(title),
      content: Text(message),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(okText),
        ),
      ],
    );
  }

  /// Shows an info dialog.
  ///
  /// Example usage:
  /// ```dart
  /// await InfoDialog.show(
  ///   context: context,
  ///   title: 'Success',
  ///   message: 'Your proposal has been published successfully.',
  ///   icon: Icons.check_circle,
  /// );
  /// ```
  static Future<void> show({
    required BuildContext context,
    required String title,
    required String message,
    String okText = 'OK',
    IconData? icon,
    Color? iconColor,
  }) async {
    await showDialog(
      context: context,
      builder: (context) => InfoDialog(
        title: title,
        message: message,
        okText: okText,
        icon: icon,
        iconColor: iconColor,
      ),
    );
  }
}
