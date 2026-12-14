import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/app_logo.dart';
import '../providers/auth_providers.dart';

/// Splash screen that displays an animated intro and handles initial routing.
///
/// Satisfies Requirements 5.1, 5.2, 5.3, 5.4, 5.5, 5.6:
/// - Requirement 5.1: Displays splash screen with app logo for a minimum duration
/// - Requirement 5.2: Routes authenticated users to role-appropriate dashboard
/// - Requirement 5.3: Routes unauthenticated users to login screen
/// - Requirement 5.4: Routes blocked users to login with suspension message
/// - Requirement 5.5: Routes users with incomplete profiles to profile creation
/// - Requirement 5.6: Displays error message with retry option on Firestore failure
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  bool _hasNavigated = false;
  bool _navigationQueued = false;
  bool _isExiting = false;
  bool _userSkipped = false;
  String? _pendingRoute;
  DateTime? _splashStartTime;
  final Completer<void> _skipCompleter = Completer<void>();

  late AnimationController _introController;
  late AnimationController _exitController;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _titleFade;
  late Animation<Offset> _titleSlide;
  late Animation<double> _taglineFade;
  late Animation<double> _progress;
  late Animation<double> _hintFade;

  @override
  void initState() {
    super.initState();
    _splashStartTime = DateTime.now();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _logoScale = Tween<double>(begin: 0.55, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.28, curve: Curves.easeOut),
      ),
    );
    _titleFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.28, 0.55, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.28, 0.58, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.42, 0.68, curve: Curves.easeOut),
      ),
    );
    _progress = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.18, 0.92, curve: Curves.easeInOut),
      ),
    );
    _hintFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.62, 0.88, curve: Curves.easeOut),
      ),
    );

    _introController.forward();
  }

  @override
  void dispose() {
    _introController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  /// Determines the route based on user's auth state, role, and profile completion.
  String _getRouteForUser(dynamic user) {
    if (user == null) {
      return '/login';
    }

    if (user.accountStatus == 'blocked') {
      return '/login';
    }

    if (!user.profileComplete) {
      return '/${user.role}/profile';
    }

    return '/${user.role}/dashboard';
  }

  /// Holds the splash until the intro has time to play, unless the user skips.
  Future<void> _ensureMinimumSplashTime() async {
    if (_userSkipped || _splashStartTime == null) return;

    final elapsed = DateTime.now().difference(_splashStartTime!);
    final minimumDuration = Duration(milliseconds: minSplashDuration);
    if (elapsed >= minimumDuration) return;

    await Future.any<void>([
      Future<void>.delayed(minimumDuration - elapsed),
      _skipCompleter.future,
    ]);
  }

  void _requestSkip() {
    if (_pendingRoute == null || _hasNavigated || _isExiting) return;
    final elapsed = _splashStartTime == null
        ? Duration.zero
        : DateTime.now().difference(_splashStartTime!);
    if (elapsed < const Duration(milliseconds: 700)) return;

    _userSkipped = true;
    if (!_skipCompleter.isCompleted) {
      _skipCompleter.complete();
    }
  }

  /// Performs navigation after the intro timing and a short exit animation.
  Future<void> _navigateToRoute(String route) async {
    if (_hasNavigated || _isExiting) return;

    await _ensureMinimumSplashTime();

    if (!mounted || _hasNavigated || _isExiting) return;

    _isExiting = true;
    _introController.stop();
    await _exitController.forward();

    if (!mounted || _hasNavigated) return;

    _hasNavigated = true;
    context.go(route);
  }

  void _queueNavigation(String route) {
    if (_navigationQueued || _hasNavigated) return;
    _navigationQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasNavigated) return;
      setState(() => _pendingRoute = route);
      _navigateToRoute(route);
    });
  }

  String _statusLabel(double t) {
    if (t < 0.35) return 'Opening InvestBridge';
    if (t < 0.7) return 'Checking your account';
    return 'Almost ready';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final currentUser = ref.watch(currentUserProvider);

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_introController, _exitController]),
        builder: (context, _) {
          final exitT = Curves.easeInCubic.transform(_exitController.value);
          return Opacity(
            opacity: 1 - exitT,
            child: Transform.scale(
              scale: 1 - (exitT * 0.04),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _requestSkip,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF040D18),
                            Color(0xFF071626),
                            Color(0xFF0B2B48),
                            Color(0xFF0C4A6E),
                          ],
                          stops: [0.0, 0.35, 0.72, 1.0],
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _SplashBackdropPainter(
                        progress: _introController.value,
                      ),
                    ),
                    SafeArea(
                      child: LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: IntrinsicHeight(
                              child: Column(
                                children: [
                                  const Spacer(flex: 3),
                                  _buildLogo(context),
                                  const SizedBox(height: 22),
                                  FadeTransition(
                                    opacity: _titleFade,
                                    child: SlideTransition(
                                      position: _titleSlide,
                                      child: ShaderMask(
                                        blendMode: BlendMode.srcIn,
                                        shaderCallback: (bounds) {
                                          final sweep =
                                              (_introController.value * 1.4 -
                                                      0.2)
                                                  .clamp(0.0, 1.0);
                                          return LinearGradient(
                                            begin: Alignment(
                                              -1.2 + sweep * 2.0,
                                              -0.2,
                                            ),
                                            end: Alignment(
                                              -0.2 + sweep * 2.0,
                                              0.2,
                                            ),
                                            colors: const [
                                              Colors.white,
                                              Color(0xFFFDE68A),
                                              Colors.white,
                                            ],
                                            stops: const [0.0, 0.5, 1.0],
                                          ).createShader(bounds);
                                        },
                                        child: Text(
                                          'InvestBridge',
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.5,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  FadeTransition(
                                    opacity: _taglineFade,
                                    child: Column(
                                      children: [
                                        Text(
                                          'Connecting Entrepreneurs & Investors',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: Colors.white
                                                    .withValues(alpha: 0.9),
                                                letterSpacing: 0.35,
                                              ),
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.07),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                            border: Border.all(
                                              color: const Color(0xFFFBBF24)
                                                  .withValues(alpha: 0.3),
                                            ),
                                          ),
                                          child: Text(
                                            'CAPITAL · VENTURES · GROWTH',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color:
                                                      const Color(0xFFFCD34D),
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 1.6,
                                                  fontSize: 10,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(flex: 2),
                                  _buildStateWidget(
                                    context,
                                    authState,
                                    currentUser,
                                  ),
                                  const SizedBox(height: 20),
                                  _buildFooter(context),
                                  const SizedBox(height: 22),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLogo(BuildContext context) {
    final t = _introController.value;
    final ring = ((t - 0.1) / 0.72).clamp(0.0, 1.0);
    final logoDraw = (t / 0.65).clamp(0.0, 1.0);
    final pulse = 1.0 + math.sin(t * math.pi * 2) * 0.025;

    return FadeTransition(
      opacity: _logoFade,
      child: ScaleTransition(
        scale: _logoScale,
        child: SizedBox(
          width: 188,
          height: 188,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer ambient bloom
              Container(
                width: 184 * pulse,
                height: 184 * pulse,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFF59E0B).withValues(alpha: 0.24 * ring),
                      const Color(0xFF22D3EE).withValues(alpha: 0.10 * ring),
                      Colors.transparent,
                    ],
                    stops: const [0.25, 0.62, 1.0],
                  ),
                ),
              ),
              // Rotating segmented golden & cyan orbital arcs
              CustomPaint(
                size: const Size.square(196),
                painter: _OrbitalHaloPainter(
                  progress: t,
                  opacity: ring,
                ),
              ),
              // Central glass medallion holding the recent animated AppLogo
              Container(
                width: 122,
                height: 122,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0E2944),
                      Color(0xFF071626),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.6),
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.28 * ring),
                      blurRadius: 32,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: const Color(0xFF22D3EE).withValues(alpha: 0.16 * ring),
                      blurRadius: 22,
                      offset: const Offset(0, -4),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Center(
                  child: AppLogo(
                    key: const ValueKey('app_logo'),
                    size: 84,
                    showBadge: false,
                    progress: logoDraw,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final canSkip = _pendingRoute != null && !_isExiting;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _progress.value,
              minHeight: 4.5,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFBBF24)),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _statusLabel(_introController.value),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  letterSpacing: 0.4,
                ),
          ),
          const SizedBox(height: 8),
          Opacity(
            opacity: canSkip ? _hintFade.value : 0,
            child: Text(
              'Tap anywhere to continue',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the appropriate widget based on auth and user state.
  Widget _buildStateWidget(
    BuildContext context,
    AsyncValue<dynamic> authState,
    AsyncValue<dynamic> currentUser,
  ) {
    if (authState.isLoading) {
      return _loadingMark(context);
    }

    if (authState.hasError) {
      _queueNavigation('/login');
      return _loadingMark(context);
    }

    if (authState.value == null) {
      _queueNavigation('/login');
      return _loadingMark(context);
    }

    if (currentUser.isLoading) {
      return _loadingMark(context);
    }

    if (currentUser.hasError) {
      return _buildErrorWidget(context);
    }

    final route = _getRouteForUser(currentUser.value);
    _queueNavigation(route);
    return _loadingMark(context);
  }

  Widget _loadingMark(BuildContext context) {
    return const SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(
        strokeWidth: 2.2,
        color: Colors.white,
      ),
    );
  }

  /// Builds error display with retry button (Requirement 5.6).
  Widget _buildErrorWidget(BuildContext context) {
    return FadeTransition(
      opacity: _titleFade,
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            size: 40,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            'Failed to load user data',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Please check your connection and try again',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              ref.invalidate(currentUserProvider);
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Theme.of(context).colorScheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitalHaloPainter extends CustomPainter {
  const _OrbitalHaloPainter({
    required this.progress,
    required this.opacity,
  });

  final double progress;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.01) return;
    final center = Offset(size.width / 2, size.height / 2);

    // Outer dashed golden arc rotating clockwise
    final outerRect = Rect.fromCircle(center: center, radius: size.width * 0.48);
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFBBF24).withValues(alpha: 0.42 * opacity);

    final startOuter = progress * math.pi * 1.1;
    canvas.drawArc(outerRect, startOuter, math.pi * 0.72, false, outerPaint);
    canvas.drawArc(
      outerRect,
      startOuter + math.pi,
      math.pi * 0.48,
      false,
      outerPaint,
    );

    // Inner cyan arc rotating counter-clockwise
    final innerRect = Rect.fromCircle(center: center, radius: size.width * 0.39);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF22D3EE).withValues(alpha: 0.48 * opacity);

    final startInner = -progress * math.pi * 1.4;
    canvas.drawArc(innerRect, startInner, math.pi * 0.85, false, innerPaint);
    canvas.drawArc(
      innerRect,
      startInner + math.pi * 1.15,
      math.pi * 0.42,
      false,
      innerPaint,
    );

    // Orbiting highlight dot on outer track
    final dotAngle = startOuter + math.pi * 0.72;
    final dotPos = Offset(
      center.dx + math.cos(dotAngle) * (size.width * 0.48),
      center.dy + math.sin(dotAngle) * (size.width * 0.48),
    );
    canvas.drawCircle(
      dotPos,
      3.5,
      Paint()..color = const Color(0xFFFDE68A).withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitalHaloPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.opacity != opacity;
  }
}

class _SplashBackdropPainter extends CustomPainter {
  _SplashBackdropPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Drifting atmospheric glow orbs
    final orbs = <_Orb>[
      _Orb(
        Alignment(-0.85 + progress * 0.14, -0.72 + math.sin(progress * math.pi) * 0.08),
        size.shortestSide * 0.56,
        0.16,
        const Color(0xFF22D3EE),
      ),
      _Orb(
        Alignment(0.92 - progress * 0.12, -0.18 + progress * 0.12),
        size.shortestSide * 0.48,
        0.15,
        const Color(0xFFF59E0B),
      ),
      _Orb(
        Alignment(-0.45, 0.92 - progress * 0.1),
        size.shortestSide * 0.65,
        0.14,
        const Color(0xFF1D4ED8),
      ),
      _Orb(
        Alignment(0.72, 0.80 - progress * 0.08),
        size.shortestSide * 0.34,
        0.16,
        const Color(0xFFFBBF24),
      ),
    ];

    for (final orb in orbs) {
      final center = orb.alignment.alongSize(size);
      final paint = Paint()
        ..color = orb.color.withValues(alpha: orb.alpha * (0.4 + progress * 0.6))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 56);
      canvas.drawCircle(center, orb.radius, paint);
    }

    // 2. Subtle architectural perspective bridge horizon & fintech bars
    final horizonY = size.height * 0.78;
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045 * (0.3 + 0.7 * progress))
      ..strokeWidth = 1.0;

    final vanish = Offset(size.width * 0.5, size.height * 0.42);
    for (var i = -4; i <= 4; i++) {
      final xBottom = size.width * 0.5 + i * size.width * 0.22;
      canvas.drawLine(vanish, Offset(xBottom, size.height), gridPaint);
    }
    for (var row = 0; row < 5; row++) {
      final y = horizonY + row * ((size.height - horizonY) / 5);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Translucent rising market volume columns
    final barCount = 10;
    final barWidth = size.width / (barCount * 1.9);
    for (var i = 0; i < barCount; i++) {
      final frac = (i + 1) / barCount;
      final grow = ((progress * 1.3) - (i * 0.04)).clamp(0.0, 1.0);
      final h = size.height * (0.08 + frac * 0.22) * Curves.easeOutCubic.transform(grow);
      final x = (i + 0.5) * (size.width / barCount) - barWidth / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, size.height - h, barWidth, h),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = const Color(0xFF22D3EE).withValues(alpha: 0.04 + frac * 0.03),
      );
    }

    // 3. Flowing golden-amber & cyan momentum ribbons sweeping behind the logo
    _drawFlowRibbon(
      canvas,
      size,
      start: Offset(-size.width * 0.08, size.height * 0.74),
      c1: Offset(size.width * 0.28, size.height * 0.58),
      c2: Offset(size.width * 0.62, size.height * 0.84),
      end: Offset(size.width * 1.08, size.height * 0.34),
      color: const Color(0xFFFBBF24),
      drawT: Curves.easeInOutCubic.transform(progress),
      width: 2.8,
      alpha: 0.28,
    );
    _drawFlowRibbon(
      canvas,
      size,
      start: Offset(-size.width * 0.06, size.height * 0.32),
      c1: Offset(size.width * 0.34, size.height * 0.16),
      c2: Offset(size.width * 0.68, size.height * 0.44),
      end: Offset(size.width * 1.08, size.height * 0.18),
      color: const Color(0xFF22D3EE),
      drawT: Curves.easeOutCubic.transform((progress * 1.1).clamp(0.0, 1.0)),
      width: 2.2,
      alpha: 0.22,
    );

    // 4. Ascending luminous particles
    for (var i = 0; i < 20; i++) {
      final seedX = ((i * 73 + 19) % 100) / 100.0;
      final seedY = ((i * 41 + 11) % 100) / 100.0;
      final speed = 0.16 + (i % 4) * 0.06;
      final y = ((seedY - progress * speed) % 1.0) * size.height;
      final x = seedX * size.width + math.sin(progress * math.pi * 2 + i) * 10;
      final radius = 1.4 + (i % 3) * 0.9;
      final particleColor = i.isEven
          ? const Color(0xFFFDE68A)
          : const Color(0xFF67E8F9);
      final fadeInOut = math.sin(progress * math.pi).clamp(0.25, 1.0);
      canvas.drawCircle(
        Offset(x, y < 0 ? y + size.height : y),
        radius,
        Paint()..color = particleColor.withValues(alpha: 0.38 * fadeInOut),
      );
    }
  }

  void _drawFlowRibbon(
    Canvas canvas,
    Size size, {
    required Offset start,
    required Offset c1,
    required Offset c2,
    required Offset end,
    required Color color,
    required double drawT,
    required double width,
    required double alpha,
  }) {
    if (drawT <= 0.01) return;
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);

    final metric = path.computeMetrics().first;
    final sub = metric.extractPath(0, metric.length * drawT);

    // Glow halo
    canvas.drawPath(
      sub,
      Paint()
        ..color = color.withValues(alpha: alpha * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // Core ribbon
    canvas.drawPath(
      sub,
      Paint()
        ..color = color.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _Orb {
  const _Orb(this.alignment, this.radius, this.alpha, this.color);

  final Alignment alignment;
  final double radius;
  final double alpha;
  final Color color;
}
