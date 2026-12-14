import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../entrepreneur/providers/entrepreneur_providers.dart';
import '../../messaging/presentation/chat_screen.dart';
import '../../messaging/providers/messaging_providers.dart';
import '../../proposals/domain/interest_request_model.dart';
import '../../proposals/presentation/proposal_detail_screen.dart';
import '../../proposals/providers/proposal_providers.dart';
import '../providers/investor_providers.dart';

/// Screen displaying all interest requests sent by the authenticated Investor.
///
/// **Validates: Requirements 17.1, 17.2, 17.3, 17.4, 17.5, 17.6**
class SentRequestsScreen extends ConsumerStatefulWidget {
  const SentRequestsScreen({super.key});

  @override
  ConsumerState<SentRequestsScreen> createState() => _SentRequestsScreenState();
}

class _SentRequestsScreenState extends ConsumerState<SentRequestsScreen> {
  final Set<String> _withdrawingIds = {};
  String? _statusFilter;

  Future<void> _withdrawRequest(InterestRequest request) async {
    final requestId = request.id;
    if (requestId == null) return;

    final confirmed = await WithdrawRequestConfirmationDialog.show(context);
    if (!confirmed || !mounted) return;

    setState(() => _withdrawingIds.add(requestId));

    try {
      await ref
          .read(investorRepositoryProvider)
          .withdrawInterestRequest(requestId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Interest request withdrawn.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to withdraw request. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _withdrawingIds.remove(requestId));
      }
    }
  }

  Future<void> _openChat(InterestRequest request) async {
    try {
      final repo = ref.read(messagingRepositoryProvider);
      final existing = await repo.getExistingConversation(
        request.investorId,
        request.entrepreneurId,
        request.proposalId,
      );
      final convId = existing?.id ??
          await repo.createConversation(
            request.entrepreneurId,
            request.investorId,
            request.proposalId,
          );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            conversationId: convId,
            initialConversation: existing,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open chat right now.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(sentRequestsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sent Requests'),
      ),
      body: requestsAsync.when(
        loading: () =>
            const LoadingIndicator(message: 'Loading sent requests...'),
        error: (error, _) => ErrorDisplay(
          message: 'Failed to load sent requests. Please try again.',
          onRetry: () => ref.invalidate(sentRequestsStreamProvider),
        ),
        data: (requests) {
          if (requests.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.send_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'You have not sent any interest requests yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            );
          }

          final filtered = _statusFilter == null
              ? requests
              : requests.where((r) => r.status == _statusFilter).toList();

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('All (${requests.length})'),
                      selected: _statusFilter == null,
                      onSelected: (_) => setState(() => _statusFilter = null),
                    ),
                    const SizedBox(width: 8),
                    for (final status in const [
                      'pending',
                      'accepted',
                      'rejected',
                      'withdrawn',
                    ]) ...[
                      FilterChip(
                        label: Text(
                          '${requestStatusLabels[status] ?? status} (${requests.where((r) => r.status == status).length})',
                        ),
                        selected: _statusFilter == status,
                        onSelected: (_) =>
                            setState(() => _statusFilter = status),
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
                          'No ${requestStatusLabels[_statusFilter] ?? ''} requests.',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final request = filtered[index];
                          final isWithdrawing = request.id != null &&
                              _withdrawingIds.contains(request.id);
                          return FadeSlideIn(
                            index: index,
                            child: _SentRequestCard(
                              request: request,
                              isWithdrawing: isWithdrawing,
                              onWithdraw: () => _withdrawRequest(request),
                              onOpenChat: request.status == 'accepted'
                                  ? () => _openChat(request)
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SentRequestCard extends ConsumerWidget {
  final InterestRequest request;
  final bool isWithdrawing;
  final VoidCallback onWithdraw;
  final VoidCallback? onOpenChat;

  const _SentRequestCard({
    required this.request,
    required this.isWithdrawing,
    required this.onWithdraw,
    this.onOpenChat,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proposalAsync = ref.watch(proposalDetailProvider(request.proposalId));
    final entrepreneurAsync =
        ref.watch(entrepreneurProfileProvider(request.entrepreneurId));

    final proposalName = proposalAsync.valueOrNull?.businessName ?? 'Proposal';
    final entrepreneurName =
        entrepreneurAsync.valueOrNull?.displayName ?? 'Entrepreneur';
    final isPending = request.status == 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        proposalName,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entrepreneurName,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    requestStatusLabels[request.status] ?? request.status,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              request.message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              DateFormat.yMMMd().add_jm().format(request.submittedAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProposalDetailScreen(
                          proposalId: request.proposalId,
                        ),
                      ),
                    );
                  },
                  child: const Text('View Proposal'),
                ),
                if (onOpenChat != null) ...[
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: onOpenChat,
                    icon: const Icon(Icons.chat_outlined, size: 18),
                    label: const Text('Open Chat'),
                  ),
                ],
                if (isPending) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    key: ValueKey('withdraw_${request.id}'),
                    onPressed: isWithdrawing ? null : onWithdraw,
                    child: isWithdrawing
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Withdraw'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
