import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/providers.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_button.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../../shared/utils/validators.dart';
import '../data/auth_service.dart';
import '../providers/auth_providers.dart';
import 'forgot_password_screen.dart';
import 'registration_screen.dart';

/// Login screen for authenticated user sign-in.
/// 
/// **Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7**
/// 
/// - Requirement 2.1: Provides login form with Email, Password, show/hide toggle, and "Forgot Password" link
/// - Requirement 2.2: Validates email and password format before submission
/// - Requirement 2.3: Displays inline validation errors
/// - Requirement 2.4: Authenticates user and routes to dashboard if profile complete
/// - Requirement 2.5: Routes to profile creation if profile incomplete
/// - Requirement 2.6: Displays error for invalid credentials
/// - Requirement 2.7: Displays error for blocked accounts
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  late final AnimationController _enterController;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _enterController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _reveal({
    required double begin,
    required double end,
    required Widget child,
  }) {
    final interval = Interval(begin, end, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: _enterController,
      child: child,
      builder: (context, child) {
        final t = interval.transform(_enterController.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 18),
            child: child,
          ),
        );
      },
    );
  }

  /// Submit login form and authenticate user.
  /// 
  /// **Validates: Requirements 2.2, 2.3, 2.4, 2.5, 2.6, 2.7**
  Future<void> _handleLogin() async {
    // Clear previous error message
    setState(() {
      _errorMessage = null;
    });

    // Requirement 2.2: Validate form fields
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider);
      final authRepository = ref.read(authRepositoryProvider);

      // Requirement 2.4: Authenticate with Firebase Auth
      await authService.signInWithEmailAndPassword(
        _emailController.text.trim(),
        _passwordController.text,
      );

      // After successful authentication, fetch user document from Firestore
      final firebaseUser = authService.getCurrentUser();
      if (firebaseUser == null) {
        throw Exception('Authentication succeeded but user is null');
      }

      final user = await authRepository.getUserDocument(firebaseUser.uid);
      
      if (user == null) {
        throw Exception('User document not found');
      }

      // Requirement 2.7: Check if account is blocked
      if (user.accountStatus == 'blocked') {
        // Sign out the user immediately
        await authService.signOut();
        
        setState(() {
          _errorMessage = 'Your account has been suspended. Please contact support.';
          _isLoading = false;
        });
        return;
      }

      // Successfully authenticated with active account
      // Navigation will be handled by router/splash screen based on:
      // - Requirement 2.4: Profile complete -> dashboard
      // - Requirement 2.5: Profile incomplete -> profile creation
      
      // The auth state provider will trigger navigation automatically
      if (!mounted) return;
      
      // Note: In a full implementation with GoRouter, the router's redirect logic
      // would handle navigation based on user.role and user.profileComplete.
      // For now, we'll show a success message or navigate manually.
      
      if (user.profileComplete) {
        // Navigate to role-appropriate dashboard
        _navigateToDashboard(user.role);
      } else {
        // Navigate to profile creation screen
        _navigateToProfileCreation(user.role);
      }

    } on AuthException catch (e) {
      // Requirement 2.6: Display error for invalid credentials
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'An unexpected error occurred. Please try again.';
        _isLoading = false;
      });
    }
  }

  /// Navigate to dashboard based on user role.
  void _navigateToDashboard(String role) {
    ref.invalidate(currentUserProvider);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/$role/dashboard');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login successful! Welcome to $role dashboard.')),
      );
    }
  }

  /// Navigate to profile creation screen based on user role.
  void _navigateToProfileCreation(String role) {
    ref.invalidate(currentUserProvider);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/$role/profile');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please complete your $role profile.')),
      );
    }
  }

  /// Navigate to forgot password screen.
  void _navigateToForgotPassword() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(routeForgotPassword);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const ForgotPasswordScreen(),
        ),
      );
    }
  }

  /// Navigate to registration screen.
  void _navigateToRegistration() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(routeRegister);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const RegistrationScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDemoMode = ref.watch(isDemoModeProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign In'),
        centerTitle: true,
        actions: const [
          ThemeModeToggleButton(),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _reveal(
                    begin: 0,
                    end: 0.45,
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.22),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const AppLogo(
                            size: 86,
                            animate: true,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'InvestBridge',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Investor-Entrepreneur Connector',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sign in to continue',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Email field
                  // Requirement 2.1: Email input field
                  _reveal(
                    begin: 0.15,
                    end: 0.6,
                    child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'Enter your email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    enabled: !_isLoading,
                    validator: Validators.validateEmail, // Requirement 2.2
                    textInputAction: TextInputAction.next,
                  ),
                  ),
                  const SizedBox(height: 16),

                  // Password field with show/hide toggle
                  // Requirement 2.1: Password input field with show/hide toggle
                  _reveal(
                    begin: 0.28,
                    end: 0.72,
                    child: TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'Enter your password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      // Requirement 2.1: Show/hide password toggle
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    enabled: !_isLoading,
                    validator: (value) => Validators.validatePassword(
                      value,
                      minLength: 1, // For login, just check not empty
                    ), // Requirement 2.2
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleLogin(),
                  ),
                  ),
                  const SizedBox(height: 8),

                  // Forgot Password link
                  // Requirement 2.1: "Forgot Password" link
                  _reveal(
                    begin: 0.4,
                    end: 0.82,
                    child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading ? null : _navigateToForgotPassword,
                      child: const Text('Forgot Password?'),
                    ),
                  ),
                  ),
                  const SizedBox(height: 8),

                  // Error message display
                  // Requirement 2.3, 2.6, 2.7: Display error messages
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _errorMessage != null
                        ? Padding(
                            key: ValueKey(_errorMessage),
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Container(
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
                          )
                        : const SizedBox.shrink(),
                  ),

                  // Sign In button
                  _reveal(
                    begin: 0.5,
                    end: 1,
                    child: AnimatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      child: FilledButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text('Sign In'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Registration link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Don't have an account?"),
                      TextButton(
                        onPressed: _isLoading ? null : _navigateToRegistration,
                        child: const Text('Sign Up'),
                      ),
                    ],
                  ),
                  if (isDemoMode) ...[
                    const SizedBox(height: 16),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Offline Demo Mode (No Firebase Needed)',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap a role below to explore all screens, or Sign Up as a new user:',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : () {
                                          _emailController.text =
                                              'entrepreneur@demo.com';
                                          _passwordController.text =
                                              'password123';
                                          _handleLogin();
                                        },
                                  child: const Text('Entrepreneur'),
                                ),
                                OutlinedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : () {
                                          _emailController.text =
                                              'investor@demo.com';
                                          _passwordController.text =
                                              'password123';
                                          _handleLogin();
                                        },
                                  child: const Text('Investor'),
                                ),
                                OutlinedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : () {
                                          _emailController.text =
                                              'admin@demo.com';
                                          _passwordController.text =
                                              'password123';
                                          _handleLogin();
                                        },
                                  child: const Text('Admin'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}
