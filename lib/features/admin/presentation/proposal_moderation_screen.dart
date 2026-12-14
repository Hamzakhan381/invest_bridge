import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/error_display.dart';
import '../../proposals/presentation/proposal_detail_screen.dart';
import '../providers/admin_providers.dart';

/// Admin screen for inspecting and removing proposals across the platform.
class ProposalModerationScreen extends ConsumerStatefulWidget {
  const ProposalModerationScreen({super.key});

  @override
  ConsumerState<ProposalModerationScreen> createState() =>
      _ProposalModerationScreenState();
}

class _ProposalModerationScreenState
    extends ConsumerState<ProposalModerationScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _processingProposalId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _removeProposal(String proposalId, String businessName) async {
    final confirmed = await RemoveProposalConfirmationDialog.show(
      context: context,
      proposalName: businessName,
    );
    if (!confirmed) return;

    setState(() => _processingProposalId = proposalId);
    try {
      await ref.read(adminRepositoryProvider).removeProposal(proposalId);
      ref.invalidate(allProposalsProvider);
      ref.invalidate(platformStatisticsProvider);
      ref.invalidate(adminDashboardStatsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"$businessName" has been removed.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove proposal: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processingProposalId = null);
      }
    }
  }

  Color _statusColor(String status, ColorScheme scheme) {
    switch (status) {
      case 'published':
        return Colors.green;
      case 'removed':
        return scheme.error;
      case 'closed':
        return Colors.orange;
      case 'draft':
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.trim().isEmpty ? null : _searchQuery.trim();
    final proposalsAsync = ref.watch(allProposalsProvider(query));
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Proposal Moderation'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              key: const Key('admin_proposal_search'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by business name or entrepreneur...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Expanded(
            child: proposalsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorDisplay(
                message: 'Failed to load proposals. Please try again.',
                onRetry: () => ref.invalidate(allProposalsProvider(query)),
              ),
              data: (proposals) {
                final sorted = [...proposals]
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                if (sorted.isEmpty) {
                  return const Center(
                    child: Text('No proposals found.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sorted.length,
                  itemBuilder: (context, index) {
                    final proposal = sorted[index];
                    final id = proposal.id;
                    final isRemoved = proposal.status == 'removed';
                    final isProcessing = _processingProposalId == id;
                    final statusColor =
                        _statusColor(proposal.status, colorScheme);
                    final statusLabel =
                        proposalStatusLabels[proposal.status] ??
                            proposal.status;

                    return FadeSlideIn(
                      index: index,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            proposal.businessName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${proposal.industry} • ${proposal.currency} ${NumberFormat.decimalPattern().format(proposal.fundingRequired)}',
                              ),
                              Text(
                                'Entrepreneur: ${proposal.entrepreneurId} • ${DateFormat.yMMMd().format(proposal.createdAt)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          trailing: (id != null && !isRemoved)
                              ? OutlinedButton(
                                  key: Key('remove_proposal_$id'),
                                  onPressed: isProcessing
                                      ? null
                                      : () => _removeProposal(
                                            id,
                                            proposal.businessName,
                                          ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colorScheme.error,
                                  ),
                                  child: const Text('Remove'),
                                )
                              : null,
                          onTap: id == null
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          ProposalDetailScreen(proposalId: id),
                                    ),
                                  );
                                },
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
