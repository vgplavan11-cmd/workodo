import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Clean, full-bleed warm-alabaster canvas with zero visual clutter.
class WorkodoBackground extends StatelessWidget {
  const WorkodoBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.background,
      child: child,
    );
  }
}

/// Smooth fade + upward slide entrance animation.
class AnimatedStaggerEntry extends StatelessWidget {
  const AnimatedStaggerEntry({
    super.key,
    required this.child,
    this.index = 0,
  });

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    final durationMs = 240 + (index.clamp(0, 6) * 45);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutQuart,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// "Progress Arc Check" Workodo logo:
/// Rounded-square black tile containing a thick #FFC400 gold progress arc
/// with a bold, crisp white checkmark intersecting through the top-right gap.
class SunnyMascotSticker extends StatelessWidget {
  const SunnyMascotSticker({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0C),
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyDark.withValues(alpha: 0.18),
            blurRadius: size * 0.24,
            offset: Offset(0, size * 0.10),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size(size, size),
        painter: const _ProgressArcCheckPainter(),
      ),
    );
  }
}

/// Micro squircle emblem for screen headers.
class WorkodoMicroLogo extends StatelessWidget {
  const WorkodoMicroLogo({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0C),
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      child: CustomPaint(
        size: Size(size, size),
        painter: const _ProgressArcCheckPainter(),
      ),
    );
  }
}

class _ProgressArcCheckPainter extends CustomPainter {
  const _ProgressArcCheckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.52);
    final radius = size.width * 0.30;
    final arcStroke = size.width * 0.105;

    // Thick gold/yellow (#FFC400) progress arc with opening at top-right
    final arcPaint = Paint()
      ..color = AppTheme.yellowPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = arcStroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -0.06 * math.pi,
      1.70 * math.pi,
      false,
      arcPaint,
    );

    // Bold, crisp white checkmark intersecting through the arc gap
    final checkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.115
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter;

    final path = Path()
      ..moveTo(size.width * 0.37, size.height * 0.48)
      ..lineTo(size.width * 0.49, size.height * 0.60)
      ..lineTo(size.width * 0.80, size.height * 0.27);

    canvas.drawPath(path, checkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Minimalist empty-state icon container in Tactile Bento style.
class EmptyTasksSticker extends StatelessWidget {
  const EmptyTasksSticker({super.key, this.size = 84});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        Icons.event_available_rounded,
        size: size * 0.44,
        color: AppTheme.inkMuted,
      ),
    );
  }
}

/// Muted pastel status/priority pill without heavy borders.
class StickerBadge extends StatelessWidget {
  const StickerBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled
            ? color.withValues(alpha: 0.16)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
