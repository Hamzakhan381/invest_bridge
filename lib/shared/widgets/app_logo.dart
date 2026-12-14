import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// InvestBridge mark: a sleek bridge arch & connected pillars fused with an
/// ascending golden-amber growth chart arrow over subtle fintech market bars.
///
/// Drawn in sharp vector form at any size, with optional progressive draw-in
/// animation for the splash and sign-in screens.
class AppLogo extends StatefulWidget {
  final double size;
  final Color markColor;
  final Color accentColor;
  final Color? backgroundColor;
  final bool showBadge;
  final bool animate;
  final double? progress;

  const AppLogo({
    super.key,
    this.size = 96,
    this.markColor = Colors.white,
    this.accentColor = const Color(0xFFF59E0B),
    this.backgroundColor,
    this.showBadge = true,
    this.animate = false,
    this.progress,
  });

  @override
  State<AppLogo> createState() => _AppLogoState();
}

class _AppLogoState extends State<AppLogo> with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      )..forward();
    }
  }

  @override
  void didUpdateWidget(covariant AppLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      )..forward();
    } else if (!widget.animate && _controller != null) {
      _controller!.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget paintLogo(double effectiveProgress) {
      return Semantics(
        label: 'InvestBridge logo',
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _AppLogoPainter(
            markColor: widget.markColor,
            accentColor: widget.accentColor,
            backgroundColor: widget.backgroundColor,
            showBadge: widget.showBadge,
            progress: effectiveProgress.clamp(0.0, 1.0),
          ),
        ),
      );
    }

    if (_controller != null && widget.progress == null) {
      return AnimatedBuilder(
        animation: _controller!,
        builder: (context, _) {
          final curved = Curves.easeOutCubic.transform(_controller!.value);
          return paintLogo(curved);
        },
      );
    }

    return paintLogo(widget.progress ?? 1.0);
  }
}

class _AppLogoPainter extends CustomPainter {
  final Color markColor;
  final Color accentColor;
  final Color? backgroundColor;
  final bool showBadge;
  final double progress;

  const _AppLogoPainter({
    required this.markColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.showBadge,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 100.0;
    canvas.save();
    canvas.translate(
      (size.width - 100 * u) / 2,
      (size.height - 100 * u) / 2,
    );

    final badgeRect = Rect.fromLTWH(0, 0, 100 * u, 100 * u);
    final badgeRRect = RRect.fromRectAndRadius(
      badgeRect,
      Radius.circular(22 * u),
    );

    // 1. Optional deep fintech gradient badge
    if (backgroundColor != null || showBadge) {
      if (backgroundColor != null) {
        canvas.drawRRect(badgeRRect, Paint()..color = backgroundColor!);
      } else {
        final bgPaint = Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(100 * u, 100 * u),
            const [
              Color(0xFF071626),
              Color(0xFF0B2B48),
              Color(0xFF0C4A6E),
            ],
            const [0.0, 0.55, 1.0],
          );
        canvas.drawRRect(badgeRRect, bgPaint);

        // Subtle cyan-teal top-right and center glow
        canvas.save();
        canvas.clipRRect(badgeRRect);
        canvas.drawCircle(
          Offset(76 * u, 26 * u),
          28 * u,
          Paint()
            ..color = accentColor.withValues(alpha: 0.14 * progress)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 12 * u),
        );
        canvas.drawCircle(
          Offset(48 * u, 56 * u),
          30 * u,
          Paint()
            ..color = const Color(0xFF22D3EE).withValues(alpha: 0.10 * progress)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 14 * u),
        );
        canvas.restore();
      }
    }

    // 2. Subtle background bar chart columns (fintech depth)
    final barPhase = (progress / 0.45).clamp(0.0, 1.0);
    if (barPhase > 0) {
      final bars = <(double x, double topY)>[
        (16, 56),
        (30, 48),
        (44, 42),
        (58, 34),
        (72, 26),
      ];
      final barPaint = Paint()
        ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.12 * barPhase);
      for (final (bx, topY) in bars) {
        final fullH = 76 - topY;
        final h = fullH * barPhase;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bx * u, (76 - h) * u, 7 * u, h * u),
            Radius.circular(2 * u),
          ),
          barPaint,
        );
      }
    }

    // 3. Bridge arch, pillars & connection nodes
    final bridgePhase = ((progress - 0.05) / 0.5).clamp(0.0, 1.0);
    if (bridgePhase > 0) {
      final bridgePaint = Paint()
        ..color = markColor.withValues(alpha: 0.92 * bridgePhase)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.4 * u
        ..strokeCap = StrokeCap.round;

      final archPath = Path()
        ..moveTo(24.5 * u, 72 * u)
        ..arcTo(
          Rect.fromCenter(
            center: Offset(50 * u, 72 * u),
            width: 51 * u,
            height: 60 * u,
          ),
          math.pi,
          math.pi,
          false,
        );
      final archMetrics = archPath.computeMetrics().first;
      canvas.drawPath(
        archMetrics.extractPath(0, archMetrics.length * bridgePhase),
        bridgePaint,
      );

      // Left & right bridge pillars
      final pillarPaint = Paint()
        ..color = markColor.withValues(alpha: 0.94 * bridgePhase);
      final pillarH = 25 * bridgePhase;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(21.5 * u, (76 - pillarH) * u, 6 * u, pillarH * u),
          Radius.circular(2.4 * u),
        ),
        pillarPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(72.5 * u, (76 - pillarH) * u, 6 * u, pillarH * u),
          Radius.circular(2.4 * u),
        ),
        pillarPaint,
      );

      // Horizon deck line
      final deckPaint = Paint()
        ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.9 * bridgePhase)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2 * u
        ..strokeCap = StrokeCap.round;
      final midX = 50 * u;
      final halfSpan = 35 * u * bridgePhase;
      canvas.drawLine(
        Offset(midX - halfSpan, 76.5 * u),
        Offset(midX + halfSpan, 76.5 * u),
        deckPaint,
      );

      // Connection nodes at pillar bases
      for (final nx in [24.5 * u, 75.5 * u]) {
        canvas.drawCircle(
          Offset(nx, 76.5 * u),
          4.2 * u * bridgePhase,
          Paint()..color = const Color(0xFF22D3EE),
        );
        canvas.drawCircle(
          Offset(nx, 76.5 * u),
          2.0 * u * bridgePhase,
          Paint()..color = Colors.white,
        );
      }
    }

    // 4. Shaded area + bold golden-amber ascending zigzag growth arrow
    final chartPhase = ((progress - 0.18) / 0.82).clamp(0.0, 1.0);
    if (chartPhase > 0) {
      final zigPts = <Offset>[
        Offset(14 * u, 68 * u),
        Offset(32 * u, 50 * u),
        Offset(45 * u, 61 * u),
        Offset(63 * u, 39 * u),
        Offset(72 * u, 47 * u),
        Offset(81.0 * u, 29.5 * u),
      ];

      final zigPath = Path()..moveTo(zigPts.first.dx, zigPts.first.dy);
      for (var i = 1; i < zigPts.length; i++) {
        zigPath.lineTo(zigPts[i].dx, zigPts[i].dy);
      }

      final metrics = zigPath.computeMetrics().first;
      final partialPath = metrics.extractPath(0, metrics.length * chartPhase);

      // Area fill underneath zigzag
      if (chartPhase > 0.15) {
        final areaPath = Path.from(zigPath)
          ..lineTo(zigPts.last.dx, 76.5 * u)
          ..lineTo(zigPts.first.dx, 76.5 * u)
          ..close();
        canvas.save();
        canvas.clipRect(
          Rect.fromLTWH(0, 0, 14 * u + (75 * u * chartPhase), 100 * u),
        );
        canvas.drawPath(
          areaPath,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(50 * u, 25 * u),
              Offset(50 * u, 77 * u),
              [
                accentColor.withValues(alpha: 0.24 * chartPhase),
                accentColor.withValues(alpha: 0.02),
              ],
            ),
        );
        canvas.restore();
      }

      // Soft amber glow
      canvas.drawPath(
        partialPath,
        Paint()
          ..color = accentColor.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9.0 * u
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.2 * u),
      );

      // Dark separation shadow for contrast over white arch
      canvas.drawPath(
        partialPath.shift(Offset(0, 1.3 * u)),
        Paint()
          ..color = const Color(0xFF071626).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.4 * u
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Main amber-gold stroke
      canvas.drawPath(
        partialPath,
        Paint()
          ..shader = ui.Gradient.linear(
            zigPts.first,
            zigPts.last,
            [accentColor, const Color(0xFFFBBF24)],
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.8 * u
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Bright highlight core
      canvas.drawPath(
        partialPath,
        Paint()
          ..color = const Color(0xFFFDE047).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * u
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Upward arrowhead at peak once line reaches near tip
      final headPhase = ((chartPhase - 0.72) / 0.28).clamp(0.0, 1.0);
      if (headPhase > 0) {
        final tip = Offset(86.8 * u, 18.8 * u);
        final prev = Offset(72 * u, 47 * u);
        final dir = tip - prev;
        final len = dir.distance;
        final ux = dir.dx / len;
        final uy = dir.dy / len;
        final px = -uy;
        final py = ux;

        final arrowLen = 12.2 * u * headPhase;
        final halfW = 7.0 * u * headPhase;
        final base = Offset(tip.dx - ux * arrowLen, tip.dy - uy * arrowLen);
        final left = Offset(base.dx + px * halfW, base.dy + py * halfW);
        final right = Offset(base.dx - px * halfW, base.dy - py * halfW);

        final headPath = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(left.dx, left.dy)
          ..lineTo(right.dx, right.dy)
          ..close();

        canvas.drawPath(
          headPath.shift(Offset(0, 1.1 * u)),
          Paint()..color = const Color(0xFF071626).withValues(alpha: 0.65),
        );
        canvas.drawPath(
          headPath,
          Paint()..color = const Color(0xFFFBBF24),
        );
      }
    }

    // 5. Crisp metallic rim on badge
    if (backgroundColor == null && showBadge) {
      canvas.drawRRect(
        badgeRRect.deflate(0.8 * u),
        Paint()
          ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * u,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AppLogoPainter oldDelegate) {
    return oldDelegate.markColor != markColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.showBadge != showBadge ||
        oldDelegate.progress != progress;
  }
}
