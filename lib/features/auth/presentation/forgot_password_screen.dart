import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/utils/validators.dart';
import '../../../shared/widgets/animated_button.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../data/auth_service.dart';
import '../providers/auth_providers.dart';

/// Forgot Password screen for requesting password reset emails.
/// 
/// **Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6**
/// 
/// - Requirement 3.1: Provides Forgot Password screen with Email input field and submit button
/// - Requirement 3.2: Validates email format before submission
/// - Requirement 3.3: Calls AuthService.sendPasswordResetEmail with valid email
/// - Requirement 3.4: Displays confirmation message after sending reset email
/// - Requirement 3.5: Displays same confirmation message for unregistered emails (prevents enumeration)
/// - Requirement 3.6: Displays error message if Firebase service fails
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  
  bool _isLoading = false;
  String? _errorMessage;
  bool _resetEmailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// Submit forgot password form and send reset email.
  /// 
  /// **Validates: Requirements 3.2, 3.3, 3.4, 3.5, 3.6**
  Future<void> _handlePasswordReset() async {
    // Clear previous messages
    setState(() {
      _errorMessage = null;
      _resetEmailSent = false;
    });

    // Requirement 3.2: Validate email format before submission
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider);

      // Requirement 3.3: Call AuthService.sendPasswordResetEmail
      await authService.sendPasswordResetEmail(
        _emailController.text.trim(),
      );

      // Requirement 3.4: Display confirmation message after sending
      // Requirement 3.5: Display same message regardless of whether email is registered
      // (prevents enumeration attacks)
      setState(() {
        _resetEmailSent = true;
        _isLoading = false;
      });

    } on AuthException catch (e) {
      // Requirement 3.6: Display error message if Firebase service fails
      // Only show error for actual service failures (network issues, rate limiting, etc.)
      // Note: Firebase Auth handles unregistered emails gracefully without throwing,
      // so this will only catch actual service errors
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      // Requirement 3.6: Display error for unexpected failures
      setState(() {
        _errorMessage = 'Failed to send reset email. Please try again.';
        _isLoading = false;
      });
    }
  }

  /// Navigate back to login screen.
  void _navigateToLogin() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot Password'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    index: 0,
                    child: Column(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.primaryContainer
                                .withValues(alpha: 0.65),
                          ),
                          child: Icon(
                            Icons.lock_reset,
                            size: 52,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Reset Password',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Enter your email address and we\'ll send you instructions to reset your password.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _resetEmailSent
                        ? Column(
                            key: const ValueKey('reset_sent'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      color: theme.colorScheme.primary,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Password reset email sent. Please check your inbox.',
                                        style: TextStyle(
                                          color: theme.colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              AnimatedButton(
                                onPressed: _navigateToLogin,
                                child: FilledButton(
                                  onPressed: _navigateToLogin,
                                  child: const Text('Back to Sign In'),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            key: const ValueKey('reset_form'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  hintText: 'Enter your email address',
                                  prefixIcon: Icon(Icons.email),
                                  border: OutlineInputBorder(),
                                ),
                                enabled: !_isLoading,
                                validator: Validators.validateEmail,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _handlePasswordReset(),
                              ),
                              const SizedBox(height: 16),
                              if (_errorMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.errorContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        color: theme.colorScheme.error,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: TextStyle(
                                            color: theme.colorScheme.onErrorContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              AnimatedButton(
                                onPressed:
                                    _isLoading ? null : _handlePasswordReset,
                                child: FilledButton(
                                  onPressed:
                                      _isLoading ? null : _handlePasswordReset,
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Colors.white),
                                          ),
                                        )
                                      : const Text('Send Reset Email'),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('Remember your password?'),
                                  TextButton(
                                    onPressed:
                                        _isLoading ? null : _navigateToLogin,
                                    child: const Text('Sign In'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
