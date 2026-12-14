import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../admin/presentation/report_submission_dialog.dart';
import '../../admin/providers/admin_providers.dart';
import '../../auth/providers/auth_providers.dart' show currentUserProvider;
import '../../entrepreneur/domain/entrepreneur_profile_model.dart';
import '../../entrepreneur/presentation/profile_view_screen.dart';
import '../../entrepreneur/providers/entrepreneur_providers.dart';
import '../../investor/presentation/send_interest_dialog.dart';
import '../../investor/providers/investor_providers.dart';
import '../../messaging/presentation/chat_screen.dart';
import '../../messaging/providers/messaging_providers.dart';
import '../../proposals/domain/interest_request_model.dart';
import '../providers/proposal_providers.dart';
import 'proposal_form_screen.dart';

/// Proposal detail screen for investors to view full proposal details.
/// 
/// Displays all proposal fields in organized sections, entrepreneur profile summary,
/// and an "Express Interest" button for investors to send interest requests.
/// 
/// **Requirements**: 11.3, 11.4, 11.5, 15.1, 15.2, 15.3, 15.4, 15.5, 15.6, 15.7, 15.8, 16.1, 16.4, 16.5
class ProposalDetailScreen extends ConsumerStatefulWidget {
  /// The ID of the proposal to display
  final String proposalId;

  const ProposalDetailScreen({
    super.key,
    required this.proposalId,
  });

  @override
  ConsumerState<ProposalDetailScreen> createState() => _ProposalDetailScreenState();
}

class _ProposalDetailScreenState extends ConsumerState<ProposalDetailScreen> {
  /// Opens a URL in the browser or appropriate app.
  /// 
  /// **Validates**: Requirement 15.3 - Opens supporting documents for viewing/downloading
  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open document')),
        );
      }
    }
  }

  /// Opens [SendInterestDialog] to enter a personalized message and send an interest request.
  ///
  /// **Validates**: Requirements 16.1, 16.2, 16.3, 16.4, 16.5, 16.6, 16.7
  Future<void> _showInterestDialog(
    String proposalId,
    String entrepreneurId,
    String proposalName,
  ) async {
    final sent = await SendInterestDialog.show(
      context: context,
      proposalId: proposalId,
      entrepreneurId: entrepreneurId,
      proposalName: proposalName,
    );
    if (sent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Interest request sent successfully')),
      );
      setState(() {});
    }
  }

  /// Builds a section header with consistent styling.
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// Builds a field label and value pair.
  Widget _buildField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  /// Builds the status badge for existing interest requests.
  /// 
  /// **Validates**: Requirements 15.5, 15.6, 15.7
  Widget _buildStatusBadge(String status) {
    Color color;
    String label;

    switch (status) {
      case 'pending':
        color = Colors.orange;
        label = 'Request Pending';
        break;
      case 'accepted':
        color = Colors.green;
        label = 'Connected';
        break;
      case 'rejected':
        color = Colors.red;
        label = 'Request Rejected';
        break;
      default:
        color = Colors.grey;
        label = status;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Requirement 15.1: Load proposal using ProposalRepository.getProposal via FutureProvider
    final proposalAsync = ref.watch(proposalDetailProvider(widget.proposalId));
    final loadedProposal = proposalAsync.valueOrNull;
    final showOpenActions = loadedProposal != null &&
        loadedProposal.status != 'closed' &&
        loadedProposal.status != 'removed';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Proposal Details'),
        actions: [
          if (showOpenActions)
            Consumer(
              builder: (context, ref, _) {
                final currentUser = ref.watch(currentUserProvider).valueOrNull;
                final currentUserId = ref.watch(currentUserIdProvider);
                final savedIds =
                    ref.watch(savedProposalsProvider(currentUserId));
                final isInvestor = currentUser?.role == 'investor';
                final isBookmarked = loadedProposal.id != null &&
                    savedIds.contains(loadedProposal.id);
                final canReport = currentUser != null &&
                    currentUser.uid != loadedProposal.entrepreneurId;

                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isInvestor && loadedProposal.id != null)
                      IconButton(
                        tooltip:
                            isBookmarked ? 'Remove bookmark' : 'Save proposal',
                        icon: Icon(
                          isBookmarked
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          color: isBookmarked
                              ? context.brandColors.goldAccent
                              : null,
                        ),
                        onPressed: () => ref
                            .read(
                              savedProposalsProvider(currentUserId).notifier,
                            )
                            .toggle(loadedProposal.id!),
                      ),
                    if (canReport)
                      IconButton(
                        key: const Key('report_proposal_button'),
                        icon: const Icon(Icons.flag_outlined),
                        tooltip: 'Report Proposal',
                        onPressed: () {
                          if (loadedProposal.id == null) return;
                          ReportSubmissionDialog.show(
                            context,
                            reportedProposalId: loadedProposal.id,
                            subjectLabel: loadedProposal.businessName,
                          );
                        },
                      ),
                  ],
                );
              },
            ),
        ],
      ),
      body: proposalAsync.when(
        // Requirement 15.9: Show loading indicator while loading
        loading: () => const Center(child: CircularProgressIndicator()),
        
        // Requirement 15.9: Show error message if load fails
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  'Failed to load proposal',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(proposalDetailProvider(widget.proposalId)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        
        data: (proposal) {
          // Requirement 15.8: Check if proposal is closed or removed
          if (proposal.status == 'closed' || proposal.status == 'removed') {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text(
                      'This proposal is closed',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            );
          }

          // Load entrepreneur profile via provider
          final entrepreneurRepo = ref.read(entrepreneurRepositoryProvider);
          final currentUser = ref.watch(currentUserProvider).valueOrNull;
          final isAdmin = currentUser?.role == 'admin';

          return FutureBuilder<EntrepreneurProfile>(
            future: entrepreneurRepo.getProfile(proposal.entrepreneurId),
            builder: (context, entrepreneurSnapshot) {
              // Check for existing interest request
              final userId = ref.watch(currentUserIdProvider);

              return FutureBuilder<InterestRequest?>(
                future: userId != null
                    ? ref
                        .read(investorRepositoryProvider)
                        .getExistingRequest(userId, widget.proposalId)
                    : Future.value(null),
                builder: (context, requestSnapshot) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Requirement 15.1, 15.4: Show business logo and proposal image
                        if (proposal.businessLogoUrl != null &&
                            proposal.businessLogoUrl!.isNotEmpty)
                          Center(
                            child: FadeSlideIn(
                              index: 0,
                              child: Container(
                                height: 120,
                                width: 120,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(
                                    proposal.businessLogoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stack) =>
                                        const Icon(Icons.business, size: 64),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        
                        const SizedBox(height: 16),

                        // Business name and tagline
                        Text(
                          proposal.businessName,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        
                        const SizedBox(height: 8),
                        
                        Text(
                          proposal.tagline,
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[700],
                            fontStyle: FontStyle.italic,
                          ),
                        ),

                        const Divider(height: 32),

                        // Requirement 15.2, 15.6: Show entrepreneur profile summary
                        if (entrepreneurSnapshot.hasData) ...[
                          _buildSectionHeader('Entrepreneur'),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundImage: entrepreneurSnapshot.data!.profilePhotoUrl != null
                                    ? NetworkImage(entrepreneurSnapshot.data!.profilePhotoUrl!)
                                    : null,
                                child: entrepreneurSnapshot.data!.profilePhotoUrl == null
                                    ? const Icon(Icons.person, size: 30)
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entrepreneurSnapshot.data!.displayName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      entrepreneurSnapshot.data!.bio,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          EntrepreneurProfileViewScreen(
                                        userId: proposal.entrepreneurId,
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('View Profile'),
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                        ],

                        // Requirement 15.1: Basic Info section
                        _buildSectionHeader('Basic Information'),
                        _buildField('Industry', proposal.industry),
                        _buildField('Category', proposal.category),
                        _buildField('Business Stage', _formatBusinessStage(proposal.businessStage)),
                        _buildField(
                          'Funding Required',
                          '${proposal.currency} ${_formatCurrency(proposal.fundingRequired)}',
                        ),

                        // Requirement 15.1: Description section
                        _buildSectionHeader('Description'),
                        Text(
                          proposal.description,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),

                        // Requirement 15.1: Problem/Solution/Target/Model section
                        _buildSectionHeader('Problem Statement'),
                        Text(
                          proposal.problemStatement,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),

                        _buildSectionHeader('Solution'),
                        Text(
                          proposal.solution,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),

                        _buildSectionHeader('Target Market'),
                        Text(
                          proposal.targetMarket,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),

                        _buildSectionHeader('Business Model'),
                        Text(
                          proposal.businessModel,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),

                        // Requirement 15.1: Funding section
                        _buildSectionHeader('Use of Funds'),
                        Text(
                          proposal.useOfFunds,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),

                        // Requirement 15.1, 15.4: Show proposal image
                        if (proposal.proposalImageUrl != null &&
                            proposal.proposalImageUrl!.isNotEmpty) ...[
                          _buildSectionHeader('Visual'),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              proposal.proposalImageUrl!,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) =>
                                  Container(
                                    height: 200,
                                    color: Colors.grey[300],
                                    child: const Icon(Icons.image, size: 64),
                                  ),
                            ),
                          ),
                        ],

                        // Requirement 15.3: Show supporting documents as downloadable links
                        if (proposal.supportingDocumentUrls.isNotEmpty) ...[
                          _buildSectionHeader('Supporting Documents'),
                          ...proposal.supportingDocumentUrls.map((url) {
                            final fileName = _extractFileName(url);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.insert_drive_file),
                                title: Text(fileName),
                                trailing: const Icon(Icons.download),
                                onTap: () => _launchUrl(url),
                              ),
                            );
                          }),
                        ],

                        const SizedBox(height: 32),

                        // Requirement 15.4, 15.5, 15.6, 15.7, 16.1: Show interest button, status badge, or owner/admin actions
                        if (isAdmin)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _handleRemoveProposal(proposal.businessName),
                              icon: Icon(
                                Icons.delete_forever,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              label: Text(
                                'Remove Proposal',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          )
                        else if (userId != null &&
                            userId == proposal.entrepreneurId)
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ProposalFormScreen(
                                      proposalId: widget.proposalId,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Edit Proposal'),
                            ),
                          )
                        else if (requestSnapshot.hasData &&
                            requestSnapshot.data != null) ...[
                          _buildStatusBadge(requestSnapshot.data!.status),
                          if (requestSnapshot.data!.status == 'accepted' &&
                              userId != null) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => _openConversation(
                                  userId,
                                  proposal.entrepreneurId,
                                ),
                                icon: const Icon(Icons.chat_outlined),
                                label: const Text('Message Founder'),
                              ),
                            ),
                          ],
                        ] else if (userId != null &&
                            (currentUser == null ||
                                currentUser.role == 'investor'))
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _showInterestDialog(
                                widget.proposalId,
                                proposal.entrepreneurId,
                                proposal.businessName,
                              ),
                              icon: const Icon(Icons.favorite_border),
                              label: const Text('Send Interest'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                textStyle: const TextStyle(fontSize: 18),
                              ),
                            ),
                          )
                        else if (userId != null)
                          const SizedBox(
                            width: double.infinity,
                            child: Card(
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text(
                                  'Viewing as Entrepreneur',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 15),
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(
                            width: double.infinity,
                            child: Card(
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text(
                                  'Please log in to express interest',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                        
                        const SizedBox(height: 24),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  /// Formats business stage enum to readable text.
  String _formatBusinessStage(String stage) {
    switch (stage.toLowerCase()) {
      case 'idea':
        return 'Idea';
      case 'prototype':
        return 'Prototype';
      case 'mvp':
        return 'MVP';
      case 'early_revenue':
        return 'Early Revenue';
      case 'growth':
        return 'Growth';
      default:
        return stage;
    }
  }

  /// Formats currency amount with thousand separators.
  String _formatCurrency(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');
    final integerPart = parts[0];
    final decimalPart = parts[1];
    
    // Add thousand separators
    final buffer = StringBuffer();
    for (int i = 0; i < integerPart.length; i++) {
      if (i > 0 && (integerPart.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(integerPart[i]);
    }
    
    return '${buffer.toString()}.$decimalPart';
  }

  /// Opens or creates the conversation between this investor and founder.
  Future<void> _openConversation(
    String investorId,
    String entrepreneurId,
  ) async {
    try {
      final messagingRepo = ref.read(messagingRepositoryProvider);
      final existing = await messagingRepo.getExistingConversation(
        investorId,
        entrepreneurId,
        widget.proposalId,
      );
      final convId = existing?.id ??
          await messagingRepo.createConversation(
            entrepreneurId,
            investorId,
            widget.proposalId,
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

  /// Admin-only action to remove a proposal (Requirements 24.3-24.6).
  Future<void> _handleRemoveProposal(String businessName) async {
    final confirmed = await RemoveProposalConfirmationDialog.show(
      context: context,
      proposalName: businessName,
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(adminRepositoryProvider).removeProposal(widget.proposalId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Proposal removed')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to remove proposal. Please try again.'),
        ),
      );
    }
  }

  /// Extracts filename from a URL.
  String _extractFileName(String url) {
    final uri = Uri.parse(url);
    final segments = uri.pathSegments;
    if (segments.isNotEmpty) {
      final lastSegment = segments.last;
      // Decode URL encoding
      return Uri.decodeComponent(lastSegment);
    }
    return 'Document';
  }
}
