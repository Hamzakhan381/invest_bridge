import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/utils/constants.dart';
import '../../../shared/utils/validators.dart';
import '../data/proposal_repository.dart';
import '../domain/proposal_model.dart';
import '../providers/proposal_providers.dart';

/// Form screen for creating and editing business proposals.
///
/// When [proposalId] is null the screen operates in create mode.
/// When [proposalId] is a non-null string the screen loads the existing
/// proposal and operates in edit mode.
///
/// **Satisfies Requirements:** 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 9.7, 9.8, 9.11
class ProposalFormScreen extends ConsumerStatefulWidget {
  /// ID of the proposal to edit. Null for create mode.
  final String? proposalId;

  const ProposalFormScreen({super.key, this.proposalId});

  @override
  ConsumerState<ProposalFormScreen> createState() => _ProposalFormScreenState();
}

class _ProposalFormScreenState extends ConsumerState<ProposalFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // --- Basic Info ---
  final _businessNameController = TextEditingController();
  final _taglineController = TextEditingController();
  String? _selectedIndustry;
  String? _selectedCategory;
  String? _selectedBusinessStage;

  // --- Description ---
  final _descriptionController = TextEditingController();
  final _problemStatementController = TextEditingController();
  final _solutionController = TextEditingController();
  final _targetMarketController = TextEditingController();
  final _businessModelController = TextEditingController();

  // --- Funding ---
  final _fundingRequiredController = TextEditingController();
  String? _selectedCurrency;
  final _useOfFundsController = TextEditingController();

  // --- Media ---
  File? _businessLogoFile;
  File? _proposalImageFile;
  String? _existingBusinessLogoUrl;
  String? _existingProposalImageUrl;
  final List<File> _newSupportingDocuments = [];
  List<String> _existingSupportingDocumentUrls = [];

  // --- State ---
  String _selectedStatus = 'draft';
  bool _isLoading = false;
  bool _isInitializing = false;
  String? _errorMessage;
  Proposal? _originalProposal;

  bool get _isEditMode => widget.proposalId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      _loadProposal();
    }
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _taglineController.dispose();
    _descriptionController.dispose();
    _problemStatementController.dispose();
    _solutionController.dispose();
    _targetMarketController.dispose();
    _businessModelController.dispose();
    _fundingRequiredController.dispose();
    _useOfFundsController.dispose();
    super.dispose();
  }

  /// Loads an existing proposal in edit mode.
  ///
  /// **Validates**: Requirement 9.7
  Future<void> _loadProposal() async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      final repository = ref.read(proposalRepositoryProvider);
      final proposal = await repository.getProposal(widget.proposalId!);
      _originalProposal = proposal;
      _prefillFields(proposal);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load proposal. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isInitializing = false;
        });
      }
    }
  }

  /// Pre-fills all form fields from an existing [proposal].
  void _prefillFields(Proposal proposal) {
    _businessNameController.text = proposal.businessName;
    _taglineController.text = proposal.tagline;
    _selectedIndustry = proposal.industry;
    _selectedCategory = proposal.category;
    _selectedBusinessStage = proposal.businessStage;

    _descriptionController.text = proposal.description;
    _problemStatementController.text = proposal.problemStatement;
    _solutionController.text = proposal.solution;
    _targetMarketController.text = proposal.targetMarket;
    _businessModelController.text = proposal.businessModel;

    _fundingRequiredController.text = proposal.fundingRequired.toString();
    _selectedCurrency = proposal.currency;
    _useOfFundsController.text = proposal.useOfFunds;
    _selectedStatus = proposal.status;

    _existingBusinessLogoUrl = proposal.businessLogoUrl;
    _existingProposalImageUrl = proposal.proposalImageUrl;
    _existingSupportingDocumentUrls = List.from(proposal.supportingDocumentUrls);
  }

  // =========================================================================
  // Media picking
  // =========================================================================

  /// Opens the image picker for the business logo or proposal image.
  ///
  /// Enforces max 10 MB and JPEG/PNG/WebP only (Requirement 9.4).
  ///
  /// **Validates**: Requirements 9.4, 9.5
  Future<void> _pickImage({required bool isLogo}) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final file = File(picked.path);
    final bytes = await file.length();
    if (bytes > maxDocumentSize) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image must be smaller than 10 MB.')),
        );
      }
      return;
    }

    final ext = picked.path.split('.').last.toLowerCase();
    if (!allowedImageExtensions.contains(ext)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Only JPEG, PNG, and WebP images are allowed.')),
        );
      }
      return;
    }

    setState(() {
      if (isLogo) {
        _businessLogoFile = file;
        _existingBusinessLogoUrl = null;
      } else {
        _proposalImageFile = file;
        _existingProposalImageUrl = null;
      }
    });
  }

  /// Opens the file picker to add supporting documents.
  ///
  /// Enforces max 5 documents total, PDF/DOCX only, 10 MB per file.
  ///
  /// **Validates**: Requirements 9.4, 9.5
  Future<void> _pickDocuments() async {
    final totalDocs = _existingSupportingDocumentUrls.length + _newSupportingDocuments.length;
    if (totalDocs >= maxSupportingDocuments) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Maximum $maxSupportingDocuments supporting documents allowed.')),
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: allowedDocumentExtensions,
    );
    if (result == null) return;

    final remaining = maxSupportingDocuments - totalDocs;
    final filesToAdd = result.files.take(remaining);
    final oversized = <String>[];

    for (final pf in filesToAdd) {
      if (pf.path == null) continue;
      final file = File(pf.path!);
      final bytes = await file.length();
      if (bytes > maxDocumentSize) {
        oversized.add(pf.name);
        continue;
      }
      setState(() {
        _newSupportingDocuments.add(file);
      });
    }

    if (oversized.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${oversized.join(', ')} exceeded 10 MB and was skipped.')),
      );
    }
  }

  // =========================================================================
  // Submit
  // =========================================================================

  /// Validates and submits the form.
  ///
  /// - Uploads any new media files to Firebase Storage.
  /// - Calls [ProposalRepository.createProposal] or [ProposalRepository.updateProposal].
  /// - Shows success SnackBar and pops on success.
  /// - Shows error container on failure while retaining form data.
  ///
  /// **Validates**: Requirements 9.6, 9.7, 9.8, 9.11
  Future<void> _handleSubmit() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) return;

    if (_selectedIndustry == null) {
      setState(() => _errorMessage = 'Please select an industry.');
      return;
    }
    if (_selectedCategory == null) {
      setState(() => _errorMessage = 'Please select a category.');
      return;
    }
    if (_selectedBusinessStage == null) {
      setState(() => _errorMessage = 'Please select a business stage.');
      return;
    }
    if (_selectedCurrency == null) {
      setState(() => _errorMessage = 'Please select a currency.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(proposalRepositoryProvider);

      // Determine entrepreneur ID
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) throw Exception('User is not authenticated.');

      // Resolve IDs (create needs a temporary placeholder; we upload after create)
      String proposalId = _isEditMode ? widget.proposalId! : '';

      // For create mode we need an ID before uploading media.
      // We create the proposal first with placeholder URLs, then update.
      String? logoUrl = _existingBusinessLogoUrl;
      String? imageUrl = _existingProposalImageUrl;
      List<String> docUrls = List.from(_existingSupportingDocumentUrls);

      if (!_isEditMode) {
        // Create proposal without media to obtain the ID
        final placeholder = _buildProposal(
          userId: userId,
          logoUrl: null,
          imageUrl: null,
          docUrls: const [],
        );
        proposalId = await repository.createProposal(placeholder);
      }

      // Upload new media
      if (_businessLogoFile != null) {
        final uploaded =
            await repository.uploadBusinessLogo(proposalId, _businessLogoFile!);
        if (uploaded.isNotEmpty) logoUrl = uploaded;
      }
      if (_proposalImageFile != null) {
        final uploaded =
            await repository.uploadProposalImage(proposalId, _proposalImageFile!);
        if (uploaded.isNotEmpty) imageUrl = uploaded;
      }
      for (final doc in _newSupportingDocuments) {
        final url = await repository.uploadSupportingDocument(proposalId, doc);
        if (url.isNotEmpty) docUrls.add(url);
      }

      // Build final proposal with real URLs
      final finalProposal = _buildProposal(
        userId: userId,
        logoUrl: logoUrl,
        imageUrl: imageUrl,
        docUrls: docUrls,
      );

      if (_isEditMode) {
        await repository.updateProposal(proposalId, finalProposal);
      } else {
        // Update the already-created document with real media URLs
        await repository.updateProposal(proposalId, finalProposal);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode ? 'Proposal updated successfully.' : 'Proposal created successfully.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to save proposal. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  /// Builds a [Proposal] from the current form state.
  Proposal _buildProposal({
    required String userId,
    required String? logoUrl,
    required String? imageUrl,
    required List<String> docUrls,
  }) {
    final now = DateTime.now();
    return Proposal(
      id: _isEditMode ? widget.proposalId : null,
      entrepreneurId: userId,
      businessName: _businessNameController.text.trim(),
      tagline: _taglineController.text.trim(),
      industry: _selectedIndustry!,
      category: _selectedCategory!,
      businessStage: _selectedBusinessStage!,
      description: _descriptionController.text.trim(),
      problemStatement: _problemStatementController.text.trim(),
      solution: _solutionController.text.trim(),
      targetMarket: _targetMarketController.text.trim(),
      businessModel: _businessModelController.text.trim(),
      fundingRequired: double.parse(_fundingRequiredController.text.trim()),
      currency: _selectedCurrency!,
      useOfFunds: _useOfFundsController.text.trim(),
      status: _selectedStatus,
      businessLogoUrl: logoUrl,
      proposalImageUrl: imageUrl,
      supportingDocumentUrls: docUrls,
      createdAt: _originalProposal?.createdAt ?? now,
      updatedAt: now,
    );
  }

  // =========================================================================
  // Build helpers
  // =========================================================================

  /// Builds a labeled section header.
  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const Divider(),
        ],
      ),
    );
  }

  /// Builds a dropdown form field.
  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required Map<String, String> labels,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: items
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(labels[item] ?? item),
              ))
          .toList(),
      onChanged: onChanged,
      validator: validator ??
          (v) => v == null || v.isEmpty ? '$label is required' : null,
    );
  }

  /// Builds a standard text form field.
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int? maxLength,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: maxLines > 1,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: validator ??
          (v) => Validators.validateText(v, fieldName: label, maxLength: maxLength),
    );
  }

  // =========================================================================
  // Section widgets
  // =========================================================================

  Widget _buildBasicInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Basic Information'),
        _buildTextField(
          controller: _businessNameController,
          label: 'Business Name',
          maxLength: 100,
          validator: (v) => Validators.validateText(v, fieldName: 'Business Name', maxLength: 100),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _taglineController,
          label: 'Tagline',
          maxLength: 200,
          validator: (v) => Validators.validateText(v, fieldName: 'Tagline', maxLength: 200),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          label: 'Industry',
          value: _selectedIndustry,
          items: industries,
          labels: industryLabels,
          onChanged: (v) => setState(() => _selectedIndustry = v),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          label: 'Category',
          value: _selectedCategory,
          items: categories,
          labels: categoryLabels,
          onChanged: (v) => setState(() => _selectedCategory = v),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          label: 'Business Stage',
          value: _selectedBusinessStage,
          items: businessStages,
          labels: businessStageLabels,
          onChanged: (v) => setState(() => _selectedBusinessStage = v),
        ),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Description'),
        _buildTextField(
          controller: _descriptionController,
          label: 'Description',
          maxLength: 2000,
          maxLines: 5,
          validator: (v) => Validators.validateText(v, fieldName: 'Description', maxLength: 2000),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _problemStatementController,
          label: 'Problem Statement',
          maxLength: 1000,
          maxLines: 4,
          validator: (v) => Validators.validateText(v, fieldName: 'Problem Statement', maxLength: 1000),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _solutionController,
          label: 'Solution',
          maxLength: 1000,
          maxLines: 4,
          validator: (v) => Validators.validateText(v, fieldName: 'Solution', maxLength: 1000),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _targetMarketController,
          label: 'Target Market',
          maxLength: 500,
          maxLines: 3,
          validator: (v) => Validators.validateText(v, fieldName: 'Target Market', maxLength: 500),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _businessModelController,
          label: 'Business Model',
          maxLength: 500,
          maxLines: 3,
          validator: (v) => Validators.validateText(v, fieldName: 'Business Model', maxLength: 500),
        ),
      ],
    );
  }

  Widget _buildFundingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Funding'),
        _buildTextField(
          controller: _fundingRequiredController,
          label: 'Funding Required',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: Validators.validateFundingAmount,
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          label: 'Currency',
          value: _selectedCurrency,
          items: currencies,
          labels: currencyLabels,
          onChanged: (v) => setState(() => _selectedCurrency = v),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _useOfFundsController,
          label: 'Use of Funds',
          maxLength: 500,
          maxLines: 3,
          validator: (v) => Validators.validateText(v, fieldName: 'Use of Funds', maxLength: 500),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          label: 'Proposal Status',
          value: _selectedStatus == 'removed' ? 'closed' : _selectedStatus,
          items: _isEditMode
              ? const ['draft', 'published', 'closed']
              : const ['draft', 'published'],
          labels: proposalStatusLabels,
          onChanged: (v) {
            if (v != null) {
              setState(() => _selectedStatus = v);
            }
          },
        ),
      ],
    );
  }

  Widget _buildMediaSection() {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Media'),

        // Business Logo
        Text('Business Logo', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _ImagePickerTile(
          key: const ValueKey('logo-picker'),
          existingUrl: _existingBusinessLogoUrl,
          selectedFile: _businessLogoFile,
          onPick: () => _pickImage(isLogo: true),
          onRemoveExisting: () => setState(() => _existingBusinessLogoUrl = null),
          onRemoveNew: () => setState(() => _businessLogoFile = null),
          hint: 'Upload logo (JPEG/PNG/WebP, max 10 MB)',
        ),
        const SizedBox(height: 20),

        // Proposal Image
        Text('Proposal Image', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _ImagePickerTile(
          key: const ValueKey('image-picker'),
          existingUrl: _existingProposalImageUrl,
          selectedFile: _proposalImageFile,
          onPick: () => _pickImage(isLogo: false),
          onRemoveExisting: () => setState(() => _existingProposalImageUrl = null),
          onRemoveNew: () => setState(() => _proposalImageFile = null),
          hint: 'Upload image (JPEG/PNG/WebP, max 10 MB)',
        ),
        const SizedBox(height: 20),

        // Supporting Documents
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Supporting Documents', style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${_existingSupportingDocumentUrls.length + _newSupportingDocuments.length}/$maxSupportingDocuments',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Existing document chips
        if (_existingSupportingDocumentUrls.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _existingSupportingDocumentUrls.asMap().entries.map((entry) {
              final idx = entry.key;
              final url = entry.value;
              final filename = url.split('/').last.split('?').first;
              return Chip(
                key: ValueKey('existing-doc-$idx'),
                label: Text(filename, overflow: TextOverflow.ellipsis),
                avatar: const Icon(Icons.description_outlined, size: 16),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () {
                  setState(() {
                    _existingSupportingDocumentUrls.removeAt(idx);
                  });
                },
              );
            }).toList(),
          ),

        // New document chips
        if (_newSupportingDocuments.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _newSupportingDocuments.asMap().entries.map((entry) {
              final idx = entry.key;
              final file = entry.value;
              final filename = file.path.split(Platform.pathSeparator).last;
              return Chip(
                key: ValueKey('new-doc-$idx'),
                label: Text(filename, overflow: TextOverflow.ellipsis),
                avatar: const Icon(Icons.description_outlined, size: 16),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () {
                  setState(() {
                    _newSupportingDocuments.removeAt(idx);
                  });
                },
              );
            }).toList(),
          ),

        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed:
              _existingSupportingDocumentUrls.length + _newSupportingDocuments.length < maxSupportingDocuments
                  ? _pickDocuments
                  : null,
          icon: const Icon(Icons.attach_file),
          label: const Text('Add Documents (PDF/DOCX, max 10 MB)'),
        ),
      ],
    );
  }

  // =========================================================================
  // Build
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Proposal' : 'Create Proposal'),
        centerTitle: true,
      ),
      body: _isInitializing
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Error banner (retained on failure)
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(color: colorScheme.onErrorContainer),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      _buildBasicInfoSection(),
                      _buildDescriptionSection(),
                      _buildFundingSection(),
                      _buildMediaSection(),

                      const SizedBox(height: 32),

                      // Submit button
                      FilledButton(
                        onPressed: _isLoading ? null : _handleSubmit,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                _isEditMode ? 'Update Proposal' : 'Create Proposal',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

// =============================================================================
// Private sub-widgets
// =============================================================================

/// Tile for picking or displaying a single image (logo or proposal image).
class _ImagePickerTile extends StatelessWidget {
  final String? existingUrl;
  final File? selectedFile;
  final VoidCallback onPick;
  final VoidCallback onRemoveExisting;
  final VoidCallback onRemoveNew;
  final String hint;

  const _ImagePickerTile({
    super.key,
    required this.existingUrl,
    required this.selectedFile,
    required this.onPick,
    required this.onRemoveExisting,
    required this.onRemoveNew,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (selectedFile != null) {
      return Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              selectedFile!,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              selectedFile!.path.split(Platform.pathSeparator).last,
              style: Theme.of(context).textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close),
            onPressed: onRemoveNew,
          ),
        ],
      );
    }

    if (existingUrl != null) {
      return Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              existingUrl!,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 80,
                height: 80,
                color: colorScheme.surfaceContainerHighest,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Replace'),
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close),
            onPressed: onRemoveExisting,
          ),
        ],
      );
    }

    // No image selected
    return OutlinedButton.icon(
      onPressed: onPick,
      icon: const Icon(Icons.image_outlined),
      label: Text(hint),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
      ),
    );
  }
}
