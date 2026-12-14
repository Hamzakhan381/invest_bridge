import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/error_display.dart';
import '../../proposals/presentation/proposal_detail_screen.dart';
import '../domain/report_model.dart';
import '../providers/admin_providers.dart';

/// Admin screen for reviewing, resolving, and dismissing user-submitted reports.
class ReportManagementScreen extends ConsumerStatefulWidget {
  const ReportManagementScreen({super.key});

  @override
  ConsumerState<ReportManagementScreen> createState() =>
      _ReportManagementScreenState();
}

class _ReportManagementScreenState
    extends ConsumerState<ReportManagementScreen> {
  String? _statusFilter;
  String? _processingReportId;

  Color _statusColor(String status, ColorScheme scheme) {
    switch (status) {
      case 'resolved':
        return Colors.green;
      case 'dismissed':
        return Colors.grey;
      case 'unresolved':
      default:
        return scheme.error;
    }
  }

  Future<void> _updateStatus(Report report, {required bool resolve}) async {
    final id = report.id;
    if (id == null) return;
    setState(() => _processingReportId = id);
    try {
      final repo = ref.read(adminRepositoryProvider);
      if (resolve) {
        await repo.resolveReport(id);
      } else {
        await repo.dismissReport(id);
      }
      ref.invalidate(allReportsProvider);
      ref.invalidate(platformStatisticsProvider);
      ref.invalidate(adminDashboardStatsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              resolve ? 'Report marked as resolved.' : 'Report dismissed.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update report: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processingReportId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(allReportsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Management'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...reportStatuses.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      key: Key('report_filter_$status'),
                      label: Text(reportStatusLabels[status] ?? status),
                      selected: _statusFilter == status,
                      onSelected: (_) => setState(() => _statusFilter = status),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: reportsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorDisplay(
                message: 'Failed to load reports. Please try again.',
                onRetry: () => ref.invalidate(allReportsProvider),
              ),
              data: (reports) {
                final filtered = _statusFilter == null
                    ? reports
                    : reports.where((r) => r.status == _statusFilter).toList();

                final sorted = [...filtered]
                  ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

                if (sorted.isEmpty) {
                  return const Center(
                    child: Text('No reports found.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sorted.length,
                  itemBuilder: (context, index) {
                    final report = sorted[index];
                    final isProcessing = _processingReportId == report.id;
                    final isProposal = report.reportedProposalId != null;
                    final subject = isProposal
                        ? 'Proposal: ${report.reportedProposalId}'
                        : 'User: ${report.reportedUserId}';
                    final statusLabel =
                        reportStatusLabels[report.status] ?? report.status;
                    final reasonLabel =
                        reportReasonLabels[report.reason] ?? report.reason;
                    final statusColor =
                        _statusColor(report.status, colorScheme);

                    return FadeSlideIn(
                      index: index,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      reasonLabel,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('Subject: $subject'),
                              Text(
                                'Reporter ID: ${report.reporterId}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                'Submitted: ${DateFormat.yMMMd().add_jm().format(report.submittedAt)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (report.description.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(report.description),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (isProposal)
                                    TextButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => ProposalDetailScreen(
                                              proposalId:
                                                  report.reportedProposalId!,
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('View Proposal'),
                                    ),
                                  if (report.status == 'unresolved') ...[
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      key: Key('dismiss_report_${report.id}'),
                                      onPressed: isProcessing
                                          ? null
                                          : () => _updateStatus(
                                                report,
                                                resolve: false,
                                              ),
                                      child: const Text('Dismiss'),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      key: Key('resolve_report_${report.id}'),
                                      onPressed: isProcessing
                                          ? null
                                          : () => _updateStatus(
                                                report,
                                                resolve: true,
                                              ),
                                      child: const Text('Resolve'),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
