/// Validation utilities for form inputs across the application.
///
/// Each validator returns `String?` where:
/// - `null` indicates the value is valid
/// - A non-null String contains the error message to display
class Validators {
  /// Validates email format.
  ///
  /// **Validates: Requirements 1.2, 2.2, 3.2**
  ///
  /// Rules:
  /// - Email is required (not null or empty)
  /// - Must contain exactly one `@` symbol
  /// - Domain portion (after @) must contain at least one `.`
  /// - Cannot contain whitespace
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    
    // Check for whitespace
    if (value.contains(' ')) {
      return 'Email cannot contain whitespace';
    }
    
    // Check for exactly one @
    if (!value.contains('@')) {
      return 'Email must contain @';
    }
    
    final parts = value.split('@');
    if (parts.length != 2) {
      return 'Email must contain exactly one @';
    }
    
    // Check domain has at least one period
    if (!parts[1].contains('.')) {
      return 'Email domain must contain a period';
    }
    
    return null;
  }

  /// Validates password format.
  ///
  /// **Validates: Requirements 1.2, 2.2**
  ///
  /// Rules:
  /// - Password is required
  /// - Minimum length: 8 characters (default)
  /// - Maximum length: 128 characters (default)
  static String? validatePassword(
    String? value, {
    int minLength = 8,
    int maxLength = 128,
  }) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    
    if (value.length > maxLength) {
      return 'Password must not exceed $maxLength characters';
    }
    
    return null;
  }

  /// Validates that the confirm password matches the original password.
  ///
  /// **Validates: Requirements 1.2**
  ///
  /// Rules:
  /// - Confirm password is required
  /// - Must match the password exactly
  static String? validateConfirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    
    if (value != password) {
      return 'Passwords do not match';
    }
    
    return null;
  }

  /// Validates display name for user profiles.
  ///
  /// **Validates: Requirements 7.2, 8.2**
  ///
  /// Rules:
  /// - Display name is required
  /// - Maximum length: 100 characters (default)
  static String? validateDisplayName(String? value, {int maxLength = 100}) {
    if (value == null || value.isEmpty) {
      return 'Display name is required';
    }
    
    if (value.length > maxLength) {
      return 'Display name must not exceed $maxLength characters';
    }
    
    return null;
  }

  /// Validates bio text field.
  ///
  /// **Validates: Requirements 7.2, 8.2**
  ///
  /// Rules:
  /// - Bio is optional (can be null or empty)
  /// - Maximum length: 500 characters (default)
  static String? validateBio(String? value, {int maxLength = 500}) {
    if (value != null && value.length > maxLength) {
      return 'Bio must not exceed $maxLength characters';
    }
    
    return null;
  }

  /// Validates URL format.
  ///
  /// **Validates: Requirements 7.2**
  ///
  /// Rules:
  /// - URL is optional (can be null or empty)
  /// - If provided, must start with `https://`
  static String? validateUrl(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Optional field
    }
    
    if (!value.startsWith('https://')) {
      return 'URL must start with https://';
    }
    
    return null;
  }

  /// Validates funding amount for proposals.
  ///
  /// **Validates: Requirements 9.2**
  ///
  /// Rules:
  /// - Amount is required
  /// - Must be a valid number
  /// - Must be greater than 0
  /// - Maximum: 999,999,999.99
  static String? validateFundingAmount(String? value) {
    if (value == null || value.isEmpty) {
      return 'Funding amount is required';
    }
    
    final amount = double.tryParse(value);
    
    if (amount == null) {
      return 'Invalid amount';
    }
    
    if (amount <= 0) {
      return 'Amount must be greater than 0';
    }
    
    if (amount > 999999999.99) {
      return 'Amount exceeds maximum allowed';
    }
    
    return null;
  }

  /// Validates investment range (minimum and maximum amounts).
  ///
  /// **Validates: Requirements 8.2**
  ///
  /// Rules:
  /// - If both values provided, maximum must be >= minimum
  static String? validateInvestmentRange(String? minValue, String? maxValue) {
    if (minValue == null || maxValue == null) {
      return null;
    }
    
    final min = double.tryParse(minValue);
    final max = double.tryParse(maxValue);
    
    if (min != null && max != null && min > max) {
      return 'Maximum must be greater than or equal to minimum';
    }
    
    return null;
  }

  /// Validates message text for interest requests and chat messages.
  ///
  /// **Validates: Requirements 16.2, 19.2**
  ///
  /// Rules:
  /// - Message is required
  /// - Cannot be empty or only whitespace
  /// - Maximum length: 500 characters (default)
  static String? validateMessage(String? value, {int maxLength = 500}) {
    if (value == null || value.trim().isEmpty) {
      return 'Message cannot be empty';
    }
    
    if (value.length > maxLength) {
      return 'Message must not exceed $maxLength characters';
    }
    
    return null;
  }

  /// Generic text field validator.
  ///
  /// **Validates: Requirements 1.2, 2.2, 3.2, 7.2, 8.2, 9.2**
  ///
  /// Rules:
  /// - If required, field cannot be null or empty
  /// - If maxLength specified, must not exceed it
  static String? validateText(
    String? value, {
    required String fieldName,
    int? maxLength,
    bool required = true,
  }) {
    if (required && (value == null || value.isEmpty)) {
      return '$fieldName is required';
    }
    
    if (maxLength != null && value != null && value.length > maxLength) {
      return '$fieldName must not exceed $maxLength characters';
    }
    
    return null;
  }
}
