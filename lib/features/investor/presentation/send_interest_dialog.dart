import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/utils/constants.dart';
import '../../auth/providers/auth_providers.dart';
import '../../proposals/domain/interest_request_model.dart';
import '../providers/investor_providers.dart';

/// Dialog for an Investor to compose and submit a personalized interest request.
///
/// **Validates: Requirements 16.1, 16.2, 16.3, 16.4, 16.5, 16.6, 16.7**
class SendInterestDialog extends ConsumerStatefulWidget {
  final String proposalId;
  final String entrepreneurId;
  final String? proposalName;

  const SendInterestDialog({
    super.key,
    required this.proposalId,
    required this.entrepreneurId,
    this.proposalName,
  });

  /// Shows the dialog and returns `true` if the interest request was created.
  static Future<bool> show({
    required BuildContext context,
    required String proposalId,
    required String entrepreneurId,
    String? proposalName,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => SendInterestDialog(
        proposalId: proposalId,
        entrepreneurId: entrepreneurId,
        proposalName: proposalName,
      ),
    );
    return result ?? false;
  }

  @override
  ConsumerState<SendInterestDialog> createState() => _SendInterestDialogState();
}

class _SendInterestDialogState extends ConsumerState<SendInterestDialog> {
  final TextEditingController _messageController = TextEditingController();
  String? _inlineError;
  String? _submissionError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _inlineError = null;
      _submissionError = null;
    });

    final trimmed = _messageController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _inlineError = 'Please enter a message.';
      });
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final investorRepo = ref.read(investorRepositoryProvider);

      // Requirement 16.6: Check for duplicate active request
      final existing = await investorRepo.getExistingRequest(
        userId,
        widget.proposalId,
      );
      if (existing != null) {
        if (!mounted) return;
        setState(() {
          _submissionError = errorDuplicateRequest;
          _isSubmitting = false;
        });
        return;
      }

      // Requirement 16.4, 16.5: Send request (also attempts notification creation)
      final request = InterestRequest(
        investorId: userId,
        entrepreneurId: widget.entrepreneurId,
        proposalId: widget.proposalId,
        message: trimmed,
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      await investorRepo.sendInterestRequest(request);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      // Requirement 16.7: Retain message text on failure so user may retry
      if (!mounted) return;
      setState(() {
        _submissionError =
            'Failed to send interest request. Please try again.';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Send Interest Request'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.proposalName != null) ...[
              Text(
                widget.proposalName!,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
            ],
            const Text(
              'Introduce yourself and explain your interest:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('interest_message_field'),
              controller: _messageController,
              maxLength: maxMessageLength,
              maxLines: 4,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                hintText: 'Enter your message...',
                border: const OutlineInputBorder(),
                errorText: _inlineError,
              ),
              onChanged: (_) {
                if (_inlineError != null || _submissionError != null) {
                  setState(() {
                    _inlineError = null;
                    _submissionError = null;
                  });
                }
              },
            ),
            if (_submissionError != null) ...[
              const SizedBox(height: 8),
              Text(
                _submissionError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('send_interest_submit_button'),
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Send Request'),
        ),
      ],
    );
  }
}
