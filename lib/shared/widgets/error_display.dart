import 'package:flutter/material.dart';

/// A consistent error display widget used across the application.
///
/// This widget displays an error message with an optional retry button.
/// It is used to show error states from async operations, network failures, etc.
///
/// **Validates: Requirements - Consistent UI across all screens**
class ErrorDisplay extends StatelessWidget {
  /// The error message to display
  final String message;

  /// Optional callback when the retry button is pressed
  final VoidCallback? onRetry;

  /// Optional icon to display above the error message
  final IconData? icon;

  /// Whether to show the error in a compact form (for inline use)
  final bool compact;

  const ErrorDisplay({
    super.key,
    required this.message,
    this.onRetry,
    this.icon,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (compact) {
      return _buildCompactError(theme);
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon ?? Icons.error_outline,
              size: 64,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCompactError(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Icon(
            icon ?? Icons.error_outline,
            size: 24,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 12),
            IconButton(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              tooltip: 'Retry',
            ),
          ],
        ],
      ),
    );
  }
}

/// A card-style error display for form errors or inline errors.
///
/// This variant is useful for displaying errors within forms or as part of a larger UI.
class ErrorCard extends StatelessWidget {
  /// The error message to display
  final String message;

  /// Optional callback when the retry button is pressed
  final VoidCallback? onRetry;

  /// Optional callback to dismiss the error
  final VoidCallback? onDismiss;

  const ErrorCard({
    super.key,
    required this.message,
    this.onRetry,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.errorContainer,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: theme.colorScheme.onErrorContainer,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ),
                if (onDismiss != null)
                  IconButton(
                    onPressed: onDismiss,
                    icon: Icon(
                      Icons.close,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    iconSize: 20,
                  ),
              ],
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A snackbar-style error display for transient errors.
///
/// Helper function to show a snackbar with error styling.
void showErrorSnackBar(
  BuildContext context,
  String message, {
  VoidCallback? onRetry,
  Duration duration = const Duration(seconds: 4),
}) {
  final snackBar = SnackBar(
    content: Text(message),
    backgroundColor: Theme.of(context).colorScheme.error,
    duration: duration,
    action: onRetry != null
        ? SnackBarAction(
            label: 'Retry',
            textColor: Theme.of(context).colorScheme.onError,
            onPressed: onRetry,
          )
        : null,
  );

  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

/// A success snackbar helper function.
///
/// Helper function to show a snackbar with success styling.
void showSuccessSnackBar(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 3),
}) {
  final snackBar = SnackBar(
    content: Text(message),
    backgroundColor: Colors.green[700],
    duration: duration,
  );

  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}
