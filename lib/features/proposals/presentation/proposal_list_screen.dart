import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/proposal_model.dart';
import '../providers/proposal_providers.dart';
import 'proposal_detail_screen.dart';
import 'proposal_form_screen.dart';
import 'widgets/proposal_card.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/confirmation_dialog.dart';

/// Screen displaying a list of proposals for the authenticated entrepreneur.
///
/// Shows all proposals owned by the current user in a scrollable list,
/// using real-time updates via StreamProvider. Provides status filtering,
/// preview, edit, delete, and FAB creation.
///
/// **Requirements**: 10.1, 10.2, 10.3, 11.1, 11.2
class ProposalListScreen extends ConsumerStatefulWidget {
  const ProposalListScreen({super.key});

  @override
  ConsumerState<ProposalListScreen> createState() => _ProposalListScreenState();
}

class _ProposalListScreenState extends ConsumerState<ProposalListScreen> {
  String? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final proposalsAsync = ref.watch(userProposalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Proposals'),
        centerTitle: true,
      ),
      body: proposalsAsync.when(
        data: (proposals) => proposals.isEmpty
            ? _buildEmptyState(context)
            : _buildProposalList(context, ref, proposals),
        loading: () => _buildLoadingState(),
        error: (error, stack) => _buildErrorState(context, error.toString()),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToCreateProposal(context),
        icon: const Icon(Icons.add),
        label: const Text('New Proposal'),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: FadeSlideIn(
          index: 0,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.business_center_outlined,
                size: 80,
                color: colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 24),
              Text(
                'No proposals yet',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Create your first proposal!',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () => _navigateToCreateProposal(context),
                icon: const Icon(Icons.add),
                label: const Text('Create Proposal'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: colorScheme.error,
            ),
            const SizedBox(height: 24),
            Text(
              'Error loading proposals',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProposalList(
    BuildContext context,
    WidgetRef ref,
    List<Proposal> proposals,
  ) {
    final filtered = _statusFilter == null
        ? proposals
        : proposals.where((p) => p.status == _statusFilter).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              FilterChip(
                label: Text('All (${proposals.length})'),
                selected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              const SizedBox(width: 8),
              for (final status in const ['published', 'draft', 'closed']) ...[
                FilterChip(
                  label: Text(
                    '${proposalStatusLabels[status] ?? status} (${proposals.where((p) => p.status == status).length})',
                  ),
                  selected: _statusFilter == status,
                  onSelected: (_) => setState(() => _statusFilter = status),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No ${proposalStatusLabels[_statusFilter] ?? ''} proposals.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final proposal = filtered[index];
                    return FadeSlideIn(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Stack(
                          children: [
                            ProposalCard(
                              proposal: proposal,
                              onTap: proposal.id == null
                                  ? null
                                  : () => _navigateToEditProposal(
                                      context, proposal.id!),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildStatusBadge(context, proposal.status),
                                  if (proposal.id != null) ...[
                                    const SizedBox(width: 2),
                                    IconButton(
                                      key: ValueKey(
                                          'preview_proposal_${proposal.id}'),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        size: 20,
                                      ),
                                      tooltip: 'Preview Proposal',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          _navigateToPreviewProposal(
                                        context,
                                        proposal.id!,
                                      ),
                                    ),
                                    IconButton(
                                      key: ValueKey(
                                          'delete_proposal_${proposal.id}'),
                                      icon: Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error,
                                      ),
                                      tooltip: 'Delete Proposal',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _handleDeleteProposal(
                                        context,
                                        ref,
                                        proposal.id!,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _handleDeleteProposal(
    BuildContext context,
    WidgetRef ref,
    String proposalId,
  ) async {
    final confirmed = await DeleteConfirmationDialog.show(
      context: context,
      itemName: 'proposal',
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(proposalRepositoryProvider).deleteProposal(proposalId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(msgProposalDeleted)),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(errorDeleteProposalFailed)),
      );
    }
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Color backgroundColor;
    Color textColor;
    IconData icon;

    switch (status) {
      case 'published':
        backgroundColor = colorScheme.primaryContainer;
        textColor = colorScheme.onPrimaryContainer;
        icon = Icons.public;
        break;
      case 'draft':
        backgroundColor = colorScheme.secondaryContainer;
        textColor = colorScheme.onSecondaryContainer;
        icon = Icons.edit_note;
        break;
      case 'closed':
        backgroundColor = colorScheme.tertiaryContainer;
        textColor = colorScheme.onTertiaryContainer;
        icon = Icons.lock_outline;
        break;
      case 'removed':
        backgroundColor = colorScheme.errorContainer;
        textColor = colorScheme.onErrorContainer;
        icon = Icons.block;
        break;
      default:
        backgroundColor = colorScheme.surfaceContainerHighest;
        textColor = colorScheme.onSurface;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: textColor,
          ),
          const SizedBox(width: 4),
          Text(
            proposalStatusLabels[status] ?? status,
            style: theme.textTheme.bodySmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToCreateProposal(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProposalFormScreen(),
      ),
    );
  }

  void _navigateToEditProposal(BuildContext context, String proposalId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProposalFormScreen(proposalId: proposalId),
      ),
    );
  }

  void _navigateToPreviewProposal(BuildContext context, String proposalId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProposalDetailScreen(proposalId: proposalId),
      ),
    );
  }
}
