import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../shared/utils/validators.dart';
import '../../../shared/utils/constants.dart';
import '../domain/investor_profile_model.dart';
import '../providers/investor_providers.dart';
import '../../auth/providers/auth_providers.dart';

/// Profile form screen for investors to create or edit their profile.
///
/// **Satisfies Requirements:**
/// - 8.1: Provides form with all required fields (Display Name, Profile Photo, Bio,
///        Investor Type, Preferred Industries, Min/Max Investment Amount, Currency)
/// - 8.2: Validates Display Name, Bio, and investment amounts using validators.dart;
///        validates max >= min investment amount
/// - 8.3: Displays inline error messages for validation failures
/// - 8.4: Saves investor profile data to Firestore investorProfiles collection
/// - 8.5: Accepts only JPEG, PNG, or WebP files of no more than 5 MB for profile photo
/// - 8.6: Uploads profile photo to Firebase Storage and displays success message
/// - 8.8: Displays error message and retains data if save fails
class InvestorProfileFormScreen extends ConsumerStatefulWidget {
  /// Whether this is edit mode (true) or create mode (false)
  final bool isEditMode;

  /// Existing profile data for edit mode pre-fill
  final InvestorProfile? existingProfile;

  const InvestorProfileFormScreen({
    super.key,
    this.isEditMode = false,
    this.existingProfile,
  });

  @override
  ConsumerState<InvestorProfileFormScreen> createState() =>
      _InvestorProfileFormScreenState();
}

class _InvestorProfileFormScreenState
    extends ConsumerState<InvestorProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _minInvestmentController = TextEditingController();
  final _maxInvestmentController = TextEditingController();

  File? _selectedProfilePhoto;
  String? _existingProfilePhotoUrl;
  String? _selectedInvestorType;
  final List<String> _selectedIndustries = [];
  String? _selectedCurrency;
  bool _isLoading = false;
  String? _errorMessage;

  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();

    // Pre-fill form if in edit mode
    if (widget.isEditMode && widget.existingProfile != null) {
      final profile = widget.existingProfile!;
      _displayNameController.text = profile.displayName;
      _bioController.text = profile.bio;
      _minInvestmentController.text =
          profile.minInvestmentAmount.toString();
      _maxInvestmentController.text =
          profile.maxInvestmentAmount.toString();
      _selectedInvestorType = profile.investorType;
      _selectedIndustries.addAll(profile.preferredIndustries);
      _selectedCurrency = profile.currency;
      _existingProfilePhotoUrl = profile.profilePhotoUrl;
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    _minInvestmentController.dispose();
    _maxInvestmentController.dispose();
    super.dispose();
  }

  /// Handles profile photo selection from device gallery.
  ///
  /// Requirement 8.5: Accepts only JPEG, PNG, or WebP files of no more than 5 MB.
  Future<void> _pickProfilePhoto() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      final File imageFile = File(pickedFile.path);

      // Validate file size (max 5 MB)
      final fileSize = await imageFile.length();
      if (fileSize > maxImageSize) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'Profile photo size exceeds the maximum allowed size of 5 MB. '
              'Current size: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
        });
        return;
      }

      // Validate file format
      final fileName = pickedFile.path.split('/').last.toLowerCase();
      final fileExtension = fileName.split('.').last;

      if (!allowedImageExtensions.contains(fileExtension)) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'Invalid image format. Only JPEG, PNG, and WebP formats are allowed. '
              'Current format: $fileExtension';
        });
        return;
      }

      setState(() {
        _selectedProfilePhoto = imageFile;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to pick image. Please try again.';
      });
    }
  }

  /// Toggles an industry chip selection.
  void _toggleIndustry(String industry) {
    setState(() {
      if (_selectedIndustries.contains(industry)) {
        _selectedIndustries.remove(industry);
      } else {
        _selectedIndustries.add(industry);
      }
    });
  }

  /// Handles form submission and profile save.
  ///
  /// Requirements:
  /// - 8.4: Saves profile data to Firestore investorProfiles collection
  /// - 8.6: Uploads profile photo to Firebase Storage if provided
  /// - 8.8: Displays error message and retains data if save fails
  Future<void> _handleSaveProfile() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validate preferred industries selection
    if (_selectedIndustries.isEmpty) {
      setState(() {
        _errorMessage = 'Please select at least one preferred industry.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(investorRepositoryProvider);

      // Resolve authenticated user ID reliably even if authStateProvider hasn't been watched yet
      final userId = ref.read(currentUserIdProvider) ??
          (await ref.read(authStateProvider.future))?.uid;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      String? profilePhotoUrl = _existingProfilePhotoUrl;

      // Upload profile photo if a new one was selected
      if (_selectedProfilePhoto != null) {
        profilePhotoUrl = await repository.uploadProfilePhoto(
          userId,
          _selectedProfilePhoto!,
        );
      }

      // Create the profile model
      final profile = InvestorProfile(
        userId: userId,
        displayName: _displayNameController.text.trim(),
        profilePhotoUrl: profilePhotoUrl,
        bio: _bioController.text.trim(),
        investorType: _selectedInvestorType!,
        preferredIndustries: List<String>.from(_selectedIndustries),
        minInvestmentAmount:
            double.parse(_minInvestmentController.text.trim()),
        maxInvestmentAmount:
            double.parse(_maxInvestmentController.text.trim()),
        currency: _selectedCurrency!,
        updatedAt: DateTime.now(),
      );

      // Save or update the profile
      if (widget.isEditMode) {
        await repository.updateProfile(userId, profile);
      } else {
        await repository.createProfile(userId, profile);

        // Update user document to mark profile as complete
        final authRepository = ref.read(authRepositoryProvider);
        await authRepository.updateUserDocument(
          uid: userId,
          updates: {'profileComplete': true},
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditMode
                ? msgProfileUpdated
                : 'Profile created successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );

      ref.invalidate(currentUserProvider);
      if (widget.isEditMode) {
        Navigator.pop(context);
      } else {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          router.go(routeInvestorDashboard);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Welcome! You can now access your dashboard.'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      }
    } on ArgumentError catch (e) {
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to save profile. Please try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditMode ? 'Edit Profile' : 'Create Profile',
        ),
        backgroundColor: colorScheme.surface,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header for create mode
                if (!widget.isEditMode) ...[
                  Text(
                    'Complete Your Investor Profile',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Help entrepreneurs learn more about you and your investment preferences.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Profile Photo Picker
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _pickProfilePhoto,
                        child: CircleAvatar(
                          radius: 60,
                          backgroundColor: colorScheme.primaryContainer,
                          backgroundImage: _selectedProfilePhoto != null
                              ? FileImage(_selectedProfilePhoto!)
                              : (_existingProfilePhotoUrl != null
                                  ? NetworkImage(_existingProfilePhotoUrl!)
                                  : null) as ImageProvider?,
                          child: (_selectedProfilePhoto == null &&
                                  _existingProfilePhotoUrl == null)
                              ? Icon(
                                  Icons.person,
                                  size: 60,
                                  color: colorScheme.onPrimaryContainer,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _pickProfilePhoto,
                        icon: const Icon(Icons.camera_alt),
                        label: Text(
                          _selectedProfilePhoto != null ||
                                  _existingProfilePhotoUrl != null
                              ? 'Change Photo'
                              : 'Add Photo',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Max 5 MB • JPEG, PNG, or WebP',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Display Name Field (Required)
                TextFormField(
                  controller: _displayNameController,
                  decoration: InputDecoration(
                    labelText: 'Display Name *',
                    hintText: 'How you want to be known',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.badge),
                    helperText: 'Maximum $maxDisplayNameLength characters',
                  ),
                  maxLength: maxDisplayNameLength,
                  validator: Validators.validateDisplayName,
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                // Bio Field (Required)
                TextFormField(
                  controller: _bioController,
                  decoration: InputDecoration(
                    labelText: 'Bio *',
                    hintText: 'Brief introduction about yourself',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.info_outline),
                    helperText: 'Maximum $maxBioLength characters',
                    alignLabelWithHint: true,
                  ),
                  maxLength: maxBioLength,
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Bio is required';
                    }
                    return Validators.validateBio(value);
                  },
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                // Investor Type Dropdown (Required)
                DropdownButtonFormField<String>(
                  initialValue: _selectedInvestorType,
                  decoration: const InputDecoration(
                    labelText: 'Investor Type *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business_center),
                  ),
                  items: investorTypes.map((type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(investorTypeLabels[type] ?? type),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedInvestorType = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Investor type is required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Preferred Industries (Required, Multi-select chips)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preferred Industries *',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select at least one industry',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: industries.map((industry) {
                        final isSelected =
                            _selectedIndustries.contains(industry);
                        return FilterChip(
                          label: Text(industryLabels[industry] ?? industry),
                          selected: isSelected,
                          onSelected: (_) => _toggleIndustry(industry),
                          selectedColor: colorScheme.primaryContainer,
                          checkmarkColor: colorScheme.onPrimaryContainer,
                        );
                      }).toList(),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Minimum Investment Amount (Required)
                TextFormField(
                  controller: _minInvestmentController,
                  decoration: const InputDecoration(
                    labelText: 'Minimum Investment Amount *',
                    hintText: 'e.g. 10000',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.arrow_downward),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  validator: Validators.validateFundingAmount,
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                // Maximum Investment Amount (Required)
                TextFormField(
                  controller: _maxInvestmentController,
                  decoration: const InputDecoration(
                    labelText: 'Maximum Investment Amount *',
                    hintText: 'e.g. 500000',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.arrow_upward),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  validator: (value) {
                    final baseError = Validators.validateFundingAmount(value);
                    if (baseError != null) return baseError;

                    // Validate max >= min
                    final rangeError = Validators.validateInvestmentRange(
                      _minInvestmentController.text,
                      value,
                    );
                    return rangeError;
                  },
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                // Currency Dropdown (Required)
                DropdownButtonFormField<String>(
                  initialValue: _selectedCurrency,
                  decoration: const InputDecoration(
                    labelText: 'Currency *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.currency_exchange),
                  ),
                  items: currencies.map((currency) {
                    return DropdownMenuItem<String>(
                      value: currency,
                      child: Text(currencyLabels[currency] ?? currency),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCurrency = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Currency is required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // Error Message Display
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Save Button
                FilledButton(
                  onPressed: _isLoading ? null : _handleSaveProfile,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          widget.isEditMode ? 'Update Profile' : 'Save Profile',
                          style: const TextStyle(fontSize: 16),
                        ),
                ),

                const SizedBox(height: 24),

                // Required fields note
                Text(
                  '* Required fields',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
