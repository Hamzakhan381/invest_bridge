import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../domain/proposal_model.dart';
import '../../../../app/theme.dart';
import '../../../../shared/utils/constants.dart';

/// A reusable card widget that displays a proposal summary.
///
/// Displays key proposal information in a compact, Material 3 styled card
/// suitable for list display. Shows business logo, name, tagline, industry,
/// category, business stage, funding information, and an optional bookmark
/// button for investors.
///
/// **Requirements**: 10.1, 11.1, 14.1
class ProposalCard extends StatefulWidget {
  /// The proposal to display
  final Proposal proposal;

  /// Optional callback invoked when the card is tapped
  final VoidCallback? onTap;

  /// Whether this proposal is bookmarked by the current investor.
  final bool isBookmarked;

  /// Optional callback to toggle bookmark state. When null, no bookmark icon is shown.
  final VoidCallback? onBookmarkToggle;

  const ProposalCard({
    super.key,
    required this.proposal,
    this.onTap,
    this.isBookmarked = false,
    this.onBookmarkToggle,
  });

  @override
  State<ProposalCard> createState() => _ProposalCardState();
}

class _ProposalCardState extends State<ProposalCard> {
  bool _pressed = false;

  Proposal get proposal => widget.proposal;

  /// Formats a number with comma separators for readability
  /// Example: 50000 -> "50,000"
  String _formatAmount(double amount) {
    final formatter = NumberFormat('#,###');
    return formatter.format(amount.round());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brand = context.brandColors;
    final hasLogo =
        proposal.businessLogoUrl != null && proposal.businessLogoUrl!.isNotEmpty;

    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: Card(
          elevation: 0,
          color: colorScheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: brand.cardBorder),
          ),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top row: Logo, Business Name, and optional Bookmark
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: colorScheme.primaryContainer,
                        backgroundImage: hasLogo
                            ? NetworkImage(proposal.businessLogoUrl!)
                            : null,
                        child: !hasLogo
                            ? Icon(
                                Icons.business,
                                size: 24,
                                color: colorScheme.onPrimaryContainer,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              proposal.businessName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              proposal.tagline,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (widget.onBookmarkToggle != null)
                        IconButton(
                          key: ValueKey('bookmark_${proposal.id}'),
                          tooltip: widget.isBookmarked
                              ? 'Remove bookmark'
                              : 'Save proposal',
                          visualDensity: VisualDensity.compact,
                          onPressed: widget.onBookmarkToggle,
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: Icon(
                              widget.isBookmarked
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              key: ValueKey(widget.isBookmarked),
                              color: widget.isBookmarked
                                  ? brand.goldAccent
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Industry and Category Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChip(
                        context,
                        industryLabels[proposal.industry] ?? proposal.industry,
                        Icons.category_outlined,
                      ),
                      _buildChip(
                        context,
                        categoryLabels[proposal.category] ?? proposal.category,
                        Icons.label_outline,
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Business Stage Chip
                  _buildChip(
                    context,
                    businessStageLabels[proposal.businessStage] ??
                        proposal.businessStage,
                    Icons.trending_up,
                  ),

                  const SizedBox(height: 12),

                  // Funding Required
                  Row(
                    children: [
                      Icon(
                        Icons.attach_money,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${proposal.currency} ${_formatAmount(proposal.fundingRequired)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds a small chip widget for displaying category information
  Widget _buildChip(BuildContext context, String label, IconData icon) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSecondaryContainer,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
