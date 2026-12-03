import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Smooth fade + upward slide entrance animation for list cards and banners.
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
    final durationMs = 260 + (index.clamp(0, 6) * 45);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 14),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Cheerful sunny mascot sticker with gentle floating and rotating sun rays.
class SunnyMascotSticker extends StatefulWidget {
  const SunnyMascotSticker({super.key, this.size = 96});

  final double size;

  @override
  State<SunnyMascotSticker> createState() => _SunnyMascotStickerState();
}

class _SunnyMascotStickerState extends State<SunnyMascotSticker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final floatY = math.sin(t * 2 * math.pi) * 3.5;
        final rayAngle = t * 2 * math.pi;
        return Transform.translate(
          offset: Offset(0, floatY),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(painter: _SunnyMascotPainter(rayAngle: rayAngle)),
          ),
        );
      },
    );
  }
}

class _SunnyMascotPainter extends CustomPainter {
  const _SunnyMascotPainter({required this.rayAngle});

  final double rayAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.30;

    // Soft outer glow
    canvas.drawCircle(
      center,
      size.width * 0.46,
      Paint()..color = AppTheme.yellowSoft.withValues(alpha: 0.9),
    );

    // Sun rays (slowly rotating)
    final rayPaint = Paint()
      ..color = AppTheme.yellowPrimary
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 10; i++) {
      final angle = rayAngle + (i * 2 * math.pi) / 10;
      final start = Offset(
        center.dx + math.cos(angle) * (radius + size.width * 0.05),
        center.dy + math.sin(angle) * (radius + size.width * 0.05),
      );
      final end = Offset(
        center.dx + math.cos(angle) * (radius + size.width * 0.14),
        center.dy + math.sin(angle) * (radius + size.width * 0.14),
      );
      canvas.drawLine(start, end, rayPaint);
    }

    // Main yellow sun face
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = AppTheme.yellowBright,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppTheme.yellowPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Rosy cheeks
    final cheekPaint = Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.55);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.45, center.dy + radius * 0.18),
      radius * 0.14,
      cheekPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.45, center.dy + radius * 0.18),
      radius * 0.14,
      cheekPaint,
    );

    // Eyes
    final eyePaint = Paint()..color = AppTheme.inkDark;
    canvas.drawCircle(
      Offset(center.dx - radius * 0.30, center.dy - radius * 0.10),
      radius * 0.09,
      eyePaint,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.30, center.dy - radius * 0.10),
      radius * 0.09,
      eyePaint,
    );

    // Smile
    final smilePaint = Paint()
      ..color = AppTheme.inkDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + radius * 0.08),
        width: radius * 0.65,
        height: radius * 0.45,
      ),
      0.15 * math.pi,
      0.70 * math.pi,
      false,
      smilePaint,
    );

    // Sparkle star top-right
    _drawSparkle(
      canvas,
      Offset(size.width * 0.84, size.height * 0.18),
      size.width * 0.08,
      const Color(0xFF7C3AED),
    );
    // Sparkle star bottom-left
    _drawSparkle(
      canvas,
      Offset(size.width * 0.16, size.height * 0.80),
      size.width * 0.06,
      const Color(0xFF0284C7),
    );
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SunnyMascotPainter oldDelegate) =>
      oldDelegate.rayAngle != rayAngle;
}

/// Cute empty-state sticker with gentle floating animation.
class EmptyTasksSticker extends StatefulWidget {
  const EmptyTasksSticker({super.key, this.size = 104});

  final double size;

  @override
  State<EmptyTasksSticker> createState() => _EmptyTasksStickerState();
}

class _EmptyTasksStickerState extends State<EmptyTasksSticker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final dy = (_controller.value - 0.5) * 6;
        return Transform.translate(
          offset: Offset(0, dy),
          child: child,
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: AppTheme.yellowSoft,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.yellowBorder, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.yellowPrimary.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.assignment_turned_in_rounded,
              size: widget.size * 0.48,
              color: const Color(0xFFD97706),
            ),
            Positioned(
              top: widget.size * 0.14,
              right: widget.size * 0.16,
              child: Icon(
                Icons.auto_awesome,
                size: widget.size * 0.22,
                color: AppTheme.personalBadge,
              ),
            ),
            Positioned(
              bottom: widget.size * 0.16,
              left: widget.size * 0.16,
              child: Icon(
                Icons.wb_sunny_rounded,
                size: widget.size * 0.20,
                color: AppTheme.yellowPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Colorful sticker badge with icon and label.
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: filled ? color : color.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: filled ? Colors.white : color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: filled ? Colors.white : color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
