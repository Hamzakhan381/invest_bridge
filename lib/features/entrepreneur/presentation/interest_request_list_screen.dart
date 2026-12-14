import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../investor/presentation/profile_view_screen.dart';
import '../../investor/providers/investor_providers.dart';
import '../../messaging/presentation/chat_screen.dart';
import '../../messaging/providers/messaging_providers.dart';
import '../../proposals/domain/interest_request_model.dart';
import '../../proposals/providers/proposal_providers.dart';
import '../providers/entrepreneur_providers.dart';

/// Screen for Entrepreneurs to view, accept, or reject incoming investor
/// interest requests.
///
/// **Validates: Requirements 12.1, 12.2, 12.3, 12.4, 12.5, 12.6, 12.7, 12.8**
class InterestRequestListScreen extends ConsumerStatefulWidget {
  const InterestRequestListScreen({super.key});

  @override
  ConsumerState<InterestRequestListScreen> createState() =>
      _InterestRequestListScreenState();
}

class _InterestRequestListScreenState
    extends ConsumerState<InterestRequestListScreen> {
  final Set<String> _processingIds = {};
  String? _statusFilter;

  Future<void> _openChat(InterestRequest request) async {
    try {
      final repo = ref.read(messagingRepositoryProvider);
      final existing = await repo.getExistingConversation(
        request.entrepreneurId,
        request.investorId,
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

  Future<void> _respondToRequest({
    required InterestRequest request,
    required bool accept,
  }) async {
    final requestId = request.id;
    if (requestId == null) return;

    setState(() => _processingIds.add(requestId));

    try {
      final repo = ref.read(entrepreneurRepositoryProvider);
      if (accept) {
        await repo.acceptInterestRequest(requestId);
      } else {
        await repo.rejectInterestRequest(requestId);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Interest request accepted. Conversation created!'
                : 'Interest request rejected.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Failed to accept request. Please try again.'
                : 'Failed to reject request. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(requestId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(interestRequestsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Interest Requests'),
      ),
      body: requestsAsync.when(
        loading: () =>
            const LoadingIndicator(message: 'Loading interest requests...'),
        error: (error, _) => ErrorDisplay(
          message: 'Failed to load interest requests. Please try again.',
          onRetry: () => ref.invalidate(interestRequestsStreamProvider),
        ),
        data: (requests) {
          if (requests.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No interest requests yet.',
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
                    for (final status in const ['pending', 'accepted', 'rejected']) ...[
                      FilterChip(
                        label: Text(
                          '${requestStatusLabels[status] ?? status} (${requests.where((r) => r.status == status).length})',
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
                          'No ${requestStatusLabels[_statusFilter] ?? ''} requests.',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final request = filtered[index];
                          final isProcessing = request.id != null &&
                              _processingIds.contains(request.id);
                          return FadeSlideIn(
                            index: index,
                            child: _InterestRequestCard(
                              request: request,
                              isProcessing: isProcessing,
                              onAccept: () => _respondToRequest(
                                  request: request, accept: true),
                              onReject: () => _respondToRequest(
                                  request: request, accept: false),
                              onMessage: request.status == 'accepted'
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

class _InterestRequestCard extends ConsumerWidget {
  final InterestRequest request;
  final bool isProcessing;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback? onMessage;

  const _InterestRequestCard({
    required this.request,
    required this.isProcessing,
    required this.onAccept,
    required this.onReject,
    this.onMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final investorAsync = ref.watch(investorProfileProvider(request.investorId));
    final proposalAsync = ref.watch(proposalDetailProvider(request.proposalId));

    final investorProfile = investorAsync.valueOrNull;
    final investorName = investorProfile?.displayName ?? 'Investor';
    final photoUrl = investorProfile?.profilePhotoUrl;
    final proposalName =
        proposalAsync.valueOrNull?.businessName ?? 'Proposal';

    final colorScheme = Theme.of(context).colorScheme;
    final isPending = request.status == 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => InvestorProfileViewScreen(
                          userId: request.investorId,
                        ),
                      ),
                    );
                  },
                  child: CircleAvatar(
                    radius: 24,
                    backgroundImage:
                        photoUrl != null ? NetworkImage(photoUrl) : null,
                    child:
                        photoUrl == null ? const Icon(Icons.person) : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => InvestorProfileViewScreen(
                            userId: request.investorId,
                          ),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          investorName,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          proposalName,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colorScheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
                _StatusBadge(status: request.status),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              request.message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              DateFormat.yMMMd().add_jm().format(request.submittedAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    key: ValueKey('reject_${request.id}'),
                    onPressed: isProcessing ? null : onReject,
                    child: const Text('Reject'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    key: ValueKey('accept_${request.id}'),
                    onPressed: isProcessing ? null : onAccept,
                    child: isProcessing
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Accept'),
                  ),
                ],
              ),
            ] else if (onMessage != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: onMessage,
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('Message Investor'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Color bg;
    Color fg;

    switch (status) {
      case 'accepted':
        bg = Colors.green.withValues(alpha: 0.15);
        fg = Colors.green.shade800;
        break;
      case 'rejected':
        bg = colorScheme.errorContainer;
        fg = colorScheme.onErrorContainer;
        break;
      case 'withdrawn':
        bg = colorScheme.surfaceContainerHighest;
        fg = colorScheme.onSurfaceVariant;
        break;
      default:
        bg = Colors.orange.withValues(alpha: 0.15);
        fg = Colors.orange.shade900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        requestStatusLabels[status] ?? status,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
