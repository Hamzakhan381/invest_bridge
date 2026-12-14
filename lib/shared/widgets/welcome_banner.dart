import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Gradient header with subtle animated market-growth line artwork used at
/// the top of role dashboards.
class WelcomeBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? badgeLabel;
  final IconData? badgeIcon;

  const WelcomeBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.badgeLabel,
    this.badgeIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.brandColors;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: brand.bannerGradient,
              ),
              boxShadow: [
                BoxShadow(
                  color: brand.navyDeep.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BannerGrowthPainter(
                      progress: progress,
                      goldColor: const Color(0xFFFBBF24),
                      cyanColor: const Color(0xFF22D3EE),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badgeLabel != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: const Color(0xFFFBBF24)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (badgeIcon != null) ...[
                                Icon(
                                  badgeIcon,
                                  size: 13,
                                  color: const Color(0xFFFBBF24),
                                ),
                                const SizedBox(width: 5),
                              ],
                              Text(
                                badgeLabel!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.86),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BannerGrowthPainter extends CustomPainter {
  final double progress;
  final Color goldColor;
  final Color cyanColor;

  const _BannerGrowthPainter({
    required this.progress,
    required this.goldColor,
    required this.cyanColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Soft cyan orb top-right
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.18),
      size.height * 0.52,
      Paint()
        ..color = cyanColor.withValues(alpha: 0.08 * progress)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    );

    // Subtle ascending market zigzag line on the right side
    final pts = [
      Offset(size.width * 0.54, size.height * 0.86),
      Offset(size.width * 0.65, size.height * 0.62),
      Offset(size.width * 0.74, size.height * 0.72),
      Offset(size.width * 0.85, size.height * 0.42),
      Offset(size.width * 0.92, size.height * 0.50),
      Offset(size.width * 0.98, size.height * 0.20),
    ];

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }

    final metric = path.computeMetrics().first;
    final partial = metric.extractPath(0, metric.length * progress);

    canvas.drawPath(
      partial,
      Paint()
        ..color = goldColor.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _BannerGrowthPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
