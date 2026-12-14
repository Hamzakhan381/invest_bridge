import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/utils/constants.dart';
import '../../auth/providers/auth_providers.dart';
import '../domain/report_model.dart';
import '../providers/admin_providers.dart';

/// Dialog allowing any authenticated user to submit a moderation report against
/// a user or a proposal.
class ReportSubmissionDialog extends ConsumerStatefulWidget {
  final String? reportedUserId;
  final String? reportedProposalId;
  final String? subjectLabel;

  const ReportSubmissionDialog({
    super.key,
    this.reportedUserId,
    this.reportedProposalId,
    this.subjectLabel,
  });

  /// Displays the [ReportSubmissionDialog] and returns true if submitted.
  static Future<bool> show(
    BuildContext context, {
    String? reportedUserId,
    String? reportedProposalId,
    String? subjectLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ReportSubmissionDialog(
        reportedUserId: reportedUserId,
        reportedProposalId: reportedProposalId,
        subjectLabel: subjectLabel,
      ),
    );
    return result ?? false;
  }

  @override
  ConsumerState<ReportSubmissionDialog> createState() =>
      _ReportSubmissionDialogState();
}

class _ReportSubmissionDialogState
    extends ConsumerState<ReportSubmissionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _targetIdController = TextEditingController();

  late String _reportType;
  String? _selectedReason;
  String? _errorMessage;
  bool _isSubmitting = false;

  bool get _hasPresetTarget =>
      widget.reportedUserId != null || widget.reportedProposalId != null;

  @override
  void initState() {
    super.initState();
    _reportType = widget.reportedProposalId != null ? 'proposal' : 'user';
    _selectedReason = reportReasons.first;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _targetIdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final currentUserId = ref.read(currentUserIdProvider);
    if (currentUserId == null || currentUserId.isEmpty) {
      setState(() => _errorMessage = 'You must be signed in to submit a report.');
      return;
    }

    final reportedUserId = widget.reportedUserId ??
        (_reportType == 'user' ? _targetIdController.text.trim() : null);
    final reportedProposalId = widget.reportedProposalId ??
        (_reportType == 'proposal' ? _targetIdController.text.trim() : null);

    if ((reportedUserId == null || reportedUserId.isEmpty) &&
        (reportedProposalId == null || reportedProposalId.isEmpty)) {
      setState(() => _errorMessage = 'Please provide a report target.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final report = Report(
        reporterId: currentUserId,
        reportedUserId: reportedUserId,
        reportedProposalId: reportedProposalId,
        reason: _selectedReason!,
        description: _descriptionController.text.trim(),
        status: 'unresolved',
        submittedAt: DateTime.now(),
      );
      await ref.read(adminRepositoryProvider).submitReport(report);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Report submitted. Our moderation team will review it shortly.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to submit report: $e';
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.subjectLabel != null
            ? 'Report ${widget.subjectLabel}'
            : 'Submit Report',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_hasPresetTarget) ...[
                DropdownButtonFormField<String>(
                  key: const Key('report_type_dropdown'),
                  initialValue: _reportType,
                  decoration: const InputDecoration(
                    labelText: 'Report Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'proposal', child: Text('Proposal')),
                    DropdownMenuItem(value: 'user', child: Text('User')),
                  ],
                  onChanged: _isSubmitting
                      ? null
                      : (val) {
                          if (val != null) setState(() => _reportType = val);
                        },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('report_target_id_field'),
                  controller: _targetIdController,
                  decoration: InputDecoration(
                    labelText:
                        _reportType == 'proposal' ? 'Proposal ID' : 'User ID',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) =>
                      (val == null || val.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<String>(
                key: const Key('report_reason_dropdown'),
                initialValue: _selectedReason,
                decoration: const InputDecoration(
                  labelText: 'Reason *',
                  border: OutlineInputBorder(),
                ),
                items: reportReasons
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(reportReasonLabels[r] ?? r),
                      ),
                    )
                    .toList(),
                validator: (val) =>
                    val == null || val.isEmpty ? 'Please select a reason' : null,
                onChanged: _isSubmitting
                    ? null
                    : (val) => setState(() => _selectedReason = val),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('report_description_field'),
                controller: _descriptionController,
                maxLength: 1000,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Additional Details (Optional)',
                  hintText: 'Provide context for the moderation team...',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val != null && val.length > 1000) {
                    return 'Description must be 1000 characters or fewer.';
                  }
                  return null;
                },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('submit_report_button'),
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Submit Report'),
        ),
      ],
    );
  }
}
