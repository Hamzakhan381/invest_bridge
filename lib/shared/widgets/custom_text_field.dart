import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A consistent custom text field widget used across the application.
///
/// This widget provides a standardized form field with Material Design 3 styling,
/// built-in validation, and consistent behavior across all forms.
///
/// **Validates: Requirements - Consistent UI across all screens**
class CustomTextField extends StatefulWidget {
  /// Controller for the text field
  final TextEditingController? controller;

  /// Label text to display
  final String label;

  /// Hint text to display when field is empty
  final String? hint;

  /// Initial value for the field (used when controller is not provided)
  final String? initialValue;

  /// Validation function that returns error message or null if valid
  final String? Function(String?)? validator;

  /// Callback when the field value changes
  final void Function(String)? onChanged;

  /// Callback when the field is submitted
  final void Function(String)? onFieldSubmitted;

  /// Whether the field is required (shows asterisk)
  final bool isRequired;

  /// Whether the field is a password field
  final bool isPassword;

  /// Whether the field is read-only
  final bool readOnly;

  /// Whether the field is enabled
  final bool enabled;

  /// Maximum number of lines (1 for single line, null for unlimited)
  final int? maxLines;

  /// Minimum number of lines
  final int? minLines;

  /// Maximum length of text
  final int? maxLength;

  /// Keyboard type
  final TextInputType? keyboardType;

  /// Text input action
  final TextInputAction? textInputAction;

  /// Text capitalization
  final TextCapitalization textCapitalization;

  /// Input formatters
  final List<TextInputFormatter>? inputFormatters;

  /// Prefix icon
  final IconData? prefixIcon;

  /// Suffix icon
  final IconData? suffixIcon;

  /// Suffix icon button callback
  final VoidCallback? onSuffixIconPressed;

  /// Helper text to display below the field
  final String? helperText;

  /// Auto-validate mode
  final AutovalidateMode? autovalidateMode;

  /// Focus node
  final FocusNode? focusNode;

  const CustomTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.initialValue,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.isRequired = false,
    this.isPassword = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixIconPressed,
    this.helperText,
    this.autovalidateMode,
    this.focusNode,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: widget.controller,
      initialValue: widget.initialValue,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      obscureText: _obscureText,
      readOnly: widget.readOnly,
      enabled: widget.enabled,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      autovalidateMode: widget.autovalidateMode,
      focusNode: widget.focusNode,
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: widget.isRequired ? '${widget.label} *' : widget.label,
        hintText: widget.hint,
        helperText: widget.helperText,
        helperMaxLines: 2,
        prefixIcon: widget.prefixIcon != null
            ? Icon(widget.prefixIcon)
            : null,
        suffixIcon: _buildSuffixIcon(),
        border: const OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: theme.colorScheme.outline,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: theme.colorScheme.primary,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: theme.colorScheme.error,
            width: 1,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: theme.colorScheme.error,
            width: 2,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        filled: !widget.enabled,
        fillColor: !widget.enabled
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)
            : null,
      ),
    );
  }

  Widget? _buildSuffixIcon() {
    // Password visibility toggle
    if (widget.isPassword) {
      return IconButton(
        icon: Icon(
          _obscureText ? Icons.visibility : Icons.visibility_off,
        ),
        onPressed: () {
          setState(() {
            _obscureText = !_obscureText;
          });
        },
        tooltip: _obscureText ? 'Show password' : 'Hide password',
      );
    }

    // Custom suffix icon with callback
    if (widget.suffixIcon != null && widget.onSuffixIconPressed != null) {
      return IconButton(
        icon: Icon(widget.suffixIcon),
        onPressed: widget.onSuffixIconPressed,
      );
    }

    // Static suffix icon
    if (widget.suffixIcon != null) {
      return Icon(widget.suffixIcon);
    }

    return null;
  }
}

/// A multi-line text field variant optimized for longer text input.
///
/// This widget is a convenience wrapper around CustomTextField configured
/// for multi-line input with appropriate defaults.
class MultiLineTextField extends StatelessWidget {
  /// Controller for the text field
  final TextEditingController? controller;

  /// Label text to display
  final String label;

  /// Hint text to display when field is empty
  final String? hint;

  /// Initial value for the field
  final String? initialValue;

  /// Validation function
  final String? Function(String?)? validator;

  /// Callback when the field value changes
  final void Function(String)? onChanged;

  /// Whether the field is required
  final bool isRequired;

  /// Whether the field is enabled
  final bool enabled;

  /// Maximum length of text
  final int? maxLength;

  /// Minimum number of lines
  final int minLines;

  /// Maximum number of lines
  final int? maxLines;

  /// Helper text to display below the field
  final String? helperText;

  /// Auto-validate mode
  final AutovalidateMode? autovalidateMode;

  const MultiLineTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.initialValue,
    this.validator,
    this.onChanged,
    this.isRequired = false,
    this.enabled = true,
    this.maxLength,
    this.minLines = 3,
    this.maxLines = 6,
    this.helperText,
    this.autovalidateMode,
  });

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      controller: controller,
      label: label,
      hint: hint,
      initialValue: initialValue,
      validator: validator,
      onChanged: onChanged,
      isRequired: isRequired,
      enabled: enabled,
      maxLength: maxLength,
      minLines: minLines,
      maxLines: maxLines,
      helperText: helperText,
      autovalidateMode: autovalidateMode,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      textCapitalization: TextCapitalization.sentences,
    );
  }
}

/// A search field variant optimized for search input.
///
/// This widget provides a search-specific text field with appropriate styling,
/// clear button, and search icon.
class SearchTextField extends StatelessWidget {
  /// Controller for the search field
  final TextEditingController? controller;

  /// Hint text to display
  final String hint;

  /// Callback when search text changes
  final void Function(String)? onChanged;

  /// Callback when search is submitted
  final void Function(String)? onSubmitted;

  /// Callback when clear button is pressed
  final VoidCallback? onClear;

  /// Focus node
  final FocusNode? focusNode;

  const SearchTextField({
    super.key,
    this.controller,
    this.hint = 'Search...',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      controller: controller,
      label: '',
      hint: hint,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      prefixIcon: Icons.search,
      suffixIcon: (controller?.text.isNotEmpty ?? false) ? Icons.clear : null,
      onSuffixIconPressed: () {
        controller?.clear();
        onClear?.call();
      },
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.search,
      focusNode: focusNode,
    );
  }
}

/// A numeric input field variant optimized for number input.
///
/// This widget provides a numeric-specific text field with appropriate keyboard
/// and input formatting.
class NumericTextField extends StatelessWidget {
  /// Controller for the text field
  final TextEditingController? controller;

  /// Label text to display
  final String label;

  /// Hint text to display when field is empty
  final String? hint;

  /// Initial value for the field
  final String? initialValue;

  /// Validation function
  final String? Function(String?)? validator;

  /// Callback when the field value changes
  final void Function(String)? onChanged;

  /// Whether the field is required
  final bool isRequired;

  /// Whether to allow decimal values
  final bool allowDecimal;

  /// Whether to allow negative values
  final bool allowNegative;

  /// Maximum length of text
  final int? maxLength;

  /// Prefix text (e.g., currency symbol)
  final String? prefix;

  /// Suffix text (e.g., unit)
  final String? suffix;

  /// Helper text
  final String? helperText;

  /// Auto-validate mode
  final AutovalidateMode? autovalidateMode;

  const NumericTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.initialValue,
    this.validator,
    this.onChanged,
    this.isRequired = false,
    this.allowDecimal = true,
    this.allowNegative = false,
    this.maxLength,
    this.prefix,
    this.suffix,
    this.helperText,
    this.autovalidateMode,
  });

  @override
  Widget build(BuildContext context) {
    // Build regex pattern based on options
    String pattern = r'[0-9]';
    if (allowDecimal) {
      pattern += r'\.';
    }
    if (allowNegative) {
      pattern += r'\-';
    }

    return CustomTextField(
      controller: controller,
      label: label,
      hint: hint,
      initialValue: initialValue,
      validator: validator,
      onChanged: onChanged,
      isRequired: isRequired,
      maxLength: maxLength,
      helperText: helperText,
      autovalidateMode: autovalidateMode,
      keyboardType: TextInputType.numberWithOptions(
        decimal: allowDecimal,
        signed: allowNegative,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[$pattern]')),
      ],
      prefixIcon: prefix != null ? null : Icons.numbers,
      textInputAction: TextInputAction.done,
    );
  }
}
