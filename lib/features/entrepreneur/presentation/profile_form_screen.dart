import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../shared/utils/validators.dart';
import '../../../shared/utils/constants.dart';
import '../domain/entrepreneur_profile_model.dart';
import '../providers/entrepreneur_providers.dart';
import '../../auth/providers/auth_providers.dart';

/// Profile form screen for entrepreneurs to create or edit their profile.
///
/// **Satisfies Requirements:**
/// - 7.1: Provides form with all required fields (Display Name, Profile Photo, Bio,
///        Professional Background, Location, Website URL, LinkedIn URL)
/// - 7.2: Validates Display Name and Bio using validators.dart
/// - 7.3: Validates Website URL and LinkedIn URL to start with https://
/// - 7.4: Displays inline error messages for validation failures
/// - 7.5: Saves profile data to Firestore entrepreneurProfiles collection
/// - 7.6: Accepts only JPEG, PNG, or WebP files of no more than 5 MB for profile photo
/// - 7.7: Uploads profile photo to Firebase Storage and displays success message
/// - 7.9: Displays error message and retains data if save fails
class EntrepreneurProfileFormScreen extends ConsumerStatefulWidget {
  /// Whether this is an edit mode (true) or create mode (false)
  final bool isEditMode;
  
  /// Existing profile data for edit mode
  final EntrepreneurProfile? existingProfile;

  const EntrepreneurProfileFormScreen({
    super.key,
    this.isEditMode = false,
    this.existingProfile,
  });

  @override
  ConsumerState<EntrepreneurProfileFormScreen> createState() =>
      _EntrepreneurProfileFormScreenState();
}

class _EntrepreneurProfileFormScreenState
    extends ConsumerState<EntrepreneurProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _professionalBackgroundController = TextEditingController();
  final _locationController = TextEditingController();
  final _websiteUrlController = TextEditingController();
  final _linkedInUrlController = TextEditingController();

  File? _selectedProfilePhoto;
  String? _existingProfilePhotoUrl;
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
      _professionalBackgroundController.text = profile.professionalBackground;
      _locationController.text = profile.location;
      _websiteUrlController.text = profile.websiteUrl ?? '';
      _linkedInUrlController.text = profile.linkedInUrl ?? '';
      _existingProfilePhotoUrl = profile.profilePhotoUrl;
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    _professionalBackgroundController.dispose();
    _locationController.dispose();
    _websiteUrlController.dispose();
    _linkedInUrlController.dispose();
    super.dispose();
  }

  /// Handles profile photo selection from device gallery.
  ///
  /// Requirements:
  /// - 7.6: Accepts only JPEG, PNG, or WebP files of no more than 5 MB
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

  /// Handles form submission and profile save.
  ///
  /// Requirements:
  /// - 7.5: Saves profile data to Firestore entrepreneurProfiles collection
  /// - 7.7: Uploads profile photo to Firebase Storage if provided
  /// - 7.9: Displays error message and retains data if save fails
  Future<void> _handleSaveProfile() async {
    // Clear any previous error messages
    setState(() {
      _errorMessage = null;
    });

    // Validate the form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(entrepreneurRepositoryProvider);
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
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: _displayNameController.text.trim(),
        profilePhotoUrl: profilePhotoUrl,
        bio: _bioController.text.trim(),
        professionalBackground: _professionalBackgroundController.text.trim(),
        location: _locationController.text.trim(),
        websiteUrl: _websiteUrlController.text.trim().isEmpty
            ? null
            : _websiteUrlController.text.trim(),
        linkedInUrl: _linkedInUrlController.text.trim().isEmpty
            ? null
            : _linkedInUrlController.text.trim(),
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

      // Show success message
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

      // Navigate back or to dashboard
      ref.invalidate(currentUserProvider);
      if (widget.isEditMode) {
        Navigator.pop(context);
      } else {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          router.go(routeEntrepreneurDashboard);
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
      // Handle validation errors from repository
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      // Handle any other errors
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
                // Header text
                if (!widget.isEditMode) ...[
                  Text(
                    'Complete Your Profile',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Help investors learn more about you and your background.',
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
                  validator: (value) => Validators.validateDisplayName(value),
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

                // Professional Background Field (Required)
                TextFormField(
                  controller: _professionalBackgroundController,
                  decoration: InputDecoration(
                    labelText: 'Professional Background *',
                    hintText: 'Your experience, education, and expertise',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.work_outline),
                    helperText: 'Maximum $maxProfessionalBackgroundLength characters',
                    alignLabelWithHint: true,
                  ),
                  maxLength: maxProfessionalBackgroundLength,
                  maxLines: 4,
                  validator: (value) => Validators.validateText(
                    value,
                    fieldName: 'Professional Background',
                    maxLength: maxProfessionalBackgroundLength,
                    required: true,
                  ),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                // Location Field (Required)
                TextFormField(
                  controller: _locationController,
                  decoration: InputDecoration(
                    labelText: 'Location *',
                    hintText: 'City, Country',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    helperText: 'Maximum $maxLocationLength characters',
                  ),
                  maxLength: maxLocationLength,
                  validator: (value) => Validators.validateText(
                    value,
                    fieldName: 'Location',
                    maxLength: maxLocationLength,
                    required: true,
                  ),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                // Website URL Field (Optional)
                TextFormField(
                  controller: _websiteUrlController,
                  decoration: InputDecoration(
                    labelText: 'Website URL',
                    hintText: 'https://yourwebsite.com',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.language),
                    helperText: 'Must start with https://',
                  ),
                  maxLength: maxUrlLength,
                  keyboardType: TextInputType.url,
                  validator: (value) => Validators.validateUrl(value),
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 16),

                // LinkedIn URL Field (Optional)
                TextFormField(
                  controller: _linkedInUrlController,
                  decoration: InputDecoration(
                    labelText: 'LinkedIn URL',
                    hintText: 'https://linkedin.com/in/yourprofile',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.link),
                    helperText: 'Must start with https://',
                  ),
                  maxLength: maxUrlLength,
                  keyboardType: TextInputType.url,
                  validator: (value) => Validators.validateUrl(value),
                  textInputAction: TextInputAction.done,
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
