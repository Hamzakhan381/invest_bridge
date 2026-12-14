import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/providers.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../proposals/data/proposal_repository.dart';
import '../../proposals/domain/proposal_model.dart';
import '../../proposals/presentation/proposal_detail_screen.dart';
import '../../proposals/presentation/widgets/proposal_card.dart';
import '../../proposals/providers/proposal_providers.dart';
import '../domain/investor_profile_model.dart';
import '../providers/investor_providers.dart';

enum _ProposalSort { newest, fundingAsc, fundingDesc }

final _optionalUserIdProvider = Provider.autoDispose<String?>((ref) {
  try {
    return ref.watch(currentUserIdProvider);
  } catch (_) {
    return null;
  }
});

final _optionalInvestorProfileProvider =
    FutureProvider.autoDispose<InvestorProfile?>((ref) async {
  try {
    return await ref.watch(currentInvestorProfileProvider.future);
  } catch (_) {
    return null;
  }
});

/// Discovery feed screen allowing Investors to browse, search, filter, sort,
/// and bookmark published business proposals with pagination.
///
/// **Validates: Requirements 14.1, 14.2, 14.3, 14.4, 14.5, 14.6**
class DiscoveryFeedScreen extends ConsumerStatefulWidget {
  const DiscoveryFeedScreen({super.key});

  @override
  ConsumerState<DiscoveryFeedScreen> createState() =>
      _DiscoveryFeedScreenState();
}

class _DiscoveryFeedScreenState extends ConsumerState<DiscoveryFeedScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minFundingController = TextEditingController();
  final TextEditingController _maxFundingController = TextEditingController();

  Timer? _debounceTimer;
  String _searchQuery = '';
  String? _selectedIndustry;
  String? _selectedCategory;
  String? _selectedBusinessStage;
  double? _minFunding;
  double? _maxFunding;
  _ProposalSort _sort = _ProposalSort.newest;
  bool _onlySaved = false;
  bool _matchPreferences = false;

  List<Proposal> _proposals = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _loadInitialProposals();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _minFundingController.dispose();
    _maxFundingController.dispose();
    super.dispose();
  }

  bool get _hasActiveQueryOrFilters {
    return _searchQuery.isNotEmpty ||
        _selectedIndustry != null ||
        _selectedCategory != null ||
        _selectedBusinessStage != null ||
        _minFunding != null ||
        _maxFunding != null;
  }

  int get _activeFilterCount {
    var count = 0;
    if (_selectedIndustry != null) count++;
    if (_selectedCategory != null) count++;
    if (_selectedBusinessStage != null) count++;
    if (_minFunding != null || _maxFunding != null) count++;
    return count;
  }

  Future<void> _loadInitialProposals() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(proposalRepositoryProvider);
      List<Proposal> results;

      if (_hasActiveQueryOrFilters) {
        results = await repo.searchProposals(
          _searchQuery,
          filters: ProposalFilters(
            industry: _selectedIndustry,
            category: _selectedCategory,
            businessStage: _selectedBusinessStage,
            minFunding: _minFunding,
            maxFunding: _maxFunding,
          ),
        );
      } else {
        results = await repo.getPublishedProposals(limit: proposalsPerPage);
      }

      if (!mounted) return;
      setState(() {
        _proposals = results;
        _hasMore = !_hasActiveQueryOrFilters && results.length >= proposalsPerPage;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load proposals. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreProposals() async {
    if (_isLoadingMore || !_hasMore || _proposals.isEmpty) return;
    final lastId = _proposals.last.id;
    if (lastId == null) return;

    setState(() => _isLoadingMore = true);

    try {
      final repo = ref.read(proposalRepositoryProvider);
      final more = await repo.getPublishedProposals(
        limit: proposalsPerPage,
        startAfter: lastId,
      );

      if (!mounted) return;
      setState(() {
        _proposals = [..._proposals, ...more];
        _hasMore = more.length >= proposalsPerPage;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load more proposals.')),
      );
    }
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      const Duration(milliseconds: searchDebounceMs),
      () {
        final trimmed = value.trim();
        if (trimmed != _searchQuery) {
          _searchQuery = trimmed;
          _loadInitialProposals();
        }
      },
    );
  }

  void _applyFundingRange() {
    final minVal = double.tryParse(_minFundingController.text.trim());
    final maxVal = double.tryParse(_maxFundingController.text.trim());
    setState(() {
      _minFunding = (minVal != null && minVal >= 0) ? minVal : null;
      _maxFunding =
          (maxVal != null && maxVal <= 999999999) ? maxVal : null;
    });
    _loadInitialProposals();
  }

  void _clearAllFilters() {
    _searchController.clear();
    _minFundingController.clear();
    _maxFundingController.clear();
    setState(() {
      _searchQuery = '';
      _selectedIndustry = null;
      _selectedCategory = null;
      _selectedBusinessStage = null;
      _minFunding = null;
      _maxFunding = null;
      _onlySaved = false;
      _matchPreferences = false;
      _sort = _ProposalSort.newest;
    });
    _loadInitialProposals();
  }

  List<Proposal> _visibleProposals(
    Set<String> savedIds,
    List<String>? preferredIndustries,
    double? prefMin,
    double? prefMax,
  ) {
    var list = _proposals.where((p) {
      if (_onlySaved && (p.id == null || !savedIds.contains(p.id))) {
        return false;
      }
      if (_matchPreferences) {
        final indMatch = preferredIndustries == null ||
            preferredIndustries.isEmpty ||
            preferredIndustries.any(
              (ind) => ind.toLowerCase() == p.industry.toLowerCase(),
            );
        final minMatch = prefMin == null || p.fundingRequired >= prefMin;
        final maxMatch = prefMax == null || p.fundingRequired <= prefMax;
        if (!indMatch || !minMatch || !maxMatch) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case _ProposalSort.newest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case _ProposalSort.fundingAsc:
        list.sort((a, b) => a.fundingRequired.compareTo(b.fundingRequired));
        break;
      case _ProposalSort.fundingDesc:
        list.sort((a, b) => b.fundingRequired.compareTo(a.fundingRequired));
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(_optionalUserIdProvider);
    final savedIds = ref.watch(savedProposalsProvider(userId));
    final investorProfile =
        ref.watch(_optionalInvestorProfileProvider).valueOrNull;

    final visible = _visibleProposals(
      savedIds,
      investorProfile?.preferredIndustries,
      investorProfile?.minInvestmentAmount,
      investorProfile?.maxInvestmentAmount,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Proposals'),
        actions: [
          PopupMenuButton<_ProposalSort>(
            tooltip: 'Sort proposals',
            initialValue: _sort,
            icon: const Icon(Icons.sort),
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _ProposalSort.newest,
                child: Text('Newest First'),
              ),
              PopupMenuItem(
                value: _ProposalSort.fundingAsc,
                child: Text('Funding: Low to High'),
              ),
              PopupMenuItem(
                value: _ProposalSort.fundingDesc,
                child: Text('Funding: High to Low'),
              ),
            ],
          ),
          IconButton(
            key: const Key('toggle_filters_button'),
            tooltip: 'Filters',
            icon: Badge(
              isLabelVisible: _activeFilterCount > 0,
              label: Text('$_activeFilterCount'),
              child: Icon(
                _showFilters ? Icons.filter_list_off : Icons.filter_list,
              ),
            ),
            onPressed: () {
              setState(() => _showFilters = !_showFilters);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              key: const Key('discovery_search_field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by business name or tagline...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _searchQuery = '';
                          _loadInitialProposals();
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {});
                _onSearchChanged(value);
              },
            ),
          ),

          // Quick view chips (Saved / Match Preferences)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    _onlySaved ? Icons.bookmark : Icons.bookmark_border,
                    size: 16,
                  ),
                  label: Text('Saved (${savedIds.length})'),
                  selected: _onlySaved,
                  onSelected: (v) => setState(() => _onlySaved = v),
                ),
                if (investorProfile != null) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
                    label: const Text('Matches My Criteria'),
                    selected: _matchPreferences,
                    onSelected: (v) => setState(() => _matchPreferences = v),
                  ),
                ],
              ],
            ),
          ),

          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: _showFilters
                ? _buildFilterPanel()
                : const SizedBox.shrink(),
          ),

          Expanded(
            child: _buildBody(visible, savedIds, userId),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      key: const Key('industry_filter_dropdown'),
                      initialValue: _selectedIndustry,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Industry',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All Industries'),
                        ),
                        ...industries.map(
                          (ind) => DropdownMenuItem<String?>(
                            value: ind,
                            child: Text(industryLabels[ind] ?? ind),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedIndustry = value);
                        _loadInitialProposals();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      key: const Key('category_filter_dropdown'),
                      initialValue: _selectedCategory,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All Categories'),
                        ),
                        ...categories.map(
                          (cat) => DropdownMenuItem<String?>(
                            value: cat,
                            child: Text(categoryLabels[cat] ?? cat),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedCategory = value);
                        _loadInitialProposals();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                key: const Key('stage_filter_dropdown'),
                initialValue: _selectedBusinessStage,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Business Stage',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All Stages'),
                  ),
                  ...businessStages.map(
                    (stage) => DropdownMenuItem<String?>(
                      value: stage,
                      child: Text(businessStageLabels[stage] ?? stage),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _selectedBusinessStage = value);
                  _loadInitialProposals();
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('min_funding_field'),
                      controller: _minFundingController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Min Funding',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      key: const Key('max_funding_field'),
                      controller: _maxFundingController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Max Funding',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: const Key('apply_funding_button'),
                    onPressed: _applyFundingRange,
                    child: const Text('Apply'),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _clearAllFilters,
                  child: const Text('Clear Filters'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    List<Proposal> visible,
    Set<String> savedIds,
    String? userId,
  ) {
    if (_isLoading) {
      return const LoadingIndicator(message: 'Loading proposals...');
    }

    if (_errorMessage != null) {
      return ErrorDisplay(
        message: _errorMessage!,
        onRetry: _loadInitialProposals,
      );
    }

    if (visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _onlySaved ? Icons.bookmark_border : Icons.search_off,
                size: 56,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                _onlySaved
                    ? 'No saved proposals yet.'
                    : 'No proposals match your criteria.',
                textAlign: TextAlign.center,
              ),
              if (_onlySaved || _matchPreferences || _hasActiveQueryOrFilters)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextButton(
                    onPressed: _clearAllFilters,
                    child: const Text('Reset Filters'),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitialProposals,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: visible.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == visible.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: _isLoadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        key: const Key('load_more_button'),
                        onPressed: _loadMoreProposals,
                        child: const Text('Load More'),
                      ),
              ),
            );
          }

          final proposal = visible[index];
          final isBookmarked =
              proposal.id != null && savedIds.contains(proposal.id);

          return FadeSlideIn(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ProposalCard(
                proposal: proposal,
                isBookmarked: isBookmarked,
                onBookmarkToggle: proposal.id == null
                    ? null
                    : () => ref
                        .read(savedProposalsProvider(userId).notifier)
                        .toggle(proposal.id!),
                onTap: () {
                  if (proposal.id == null) return;
                  final router = GoRouter.maybeOf(context);
                  if (router != null) {
                    router.push('/investor/proposals/${proposal.id}');
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ProposalDetailScreen(proposalId: proposal.id!),
                      ),
                    );
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
