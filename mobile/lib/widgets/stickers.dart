import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Rich, warm layered background with soft ambient glows and subtle geometric pattern.
class WorkodoBackground extends StatelessWidget {
  const WorkodoBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFEF3C7),
                Color(0xFFFFFBEB),
                Color(0xFFFEF9C3),
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
        ),
        Positioned(
          top: -90,
          right: -70,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppTheme.yellowBright.withValues(alpha: 0.35),
                  AppTheme.yellowBright.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -100,
          left: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppTheme.yellowPrimary.withValues(alpha: 0.16),
                  AppTheme.yellowPrimary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _SubtleGridPainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _SubtleGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.yellowPrimary.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    const spacing = 28.0;
    for (double x = 14; x < size.width; x += spacing) {
      for (double y = 14; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Smooth fade + subtle scale + upward slide entrance animation.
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
    final durationMs = 280 + (index.clamp(0, 6) * 50);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutQuart,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 16),
            child: Transform.scale(
              scale: 0.97 + (0.03 * value),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Sleek, modern Workodo geometric emblem with subtle pulsing halo and orbital ring.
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
      duration: const Duration(seconds: 4),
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
        final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);
        final orbitAngle = t * 2 * math.pi;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Subtle pulsing halo
              Container(
                width: widget.size * (0.86 + pulse * 0.10),
                height: widget.size * (0.86 + pulse * 0.10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.yellowBright.withValues(alpha: 0.35),
                      AppTheme.yellowPrimary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              // Thin orbital ring with moving accent dot
              Transform.rotate(
                angle: orbitAngle,
                child: SizedBox(
                  width: widget.size * 0.88,
                  height: widget.size * 0.88,
                  child: CustomPaint(painter: _OrbitRingPainter()),
                ),
              ),
              // Crisp dark-charcoal & gold rounded badge
              Container(
                width: widget.size * 0.64,
                height: widget.size * 0.64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1F2937),
                      Color(0xFF111827),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(widget.size * 0.20),
                  border: Border.all(
                    color: AppTheme.yellowBright,
                    width: 2.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.yellowPrimary.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  size: widget.size * 0.34,
                  color: AppTheme.yellowBright,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OrbitRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppTheme.yellowPrimary.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final dotPos = Offset(center.dx + radius, center.dy);
    canvas.drawCircle(
      dotPos,
      3.5,
      Paint()..color = const Color(0xFFD97706),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sleek modern empty-state illustration with gentle breathing motion.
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
        final scale = 0.97 + (_controller.value * 0.05);
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
          ),
          borderRadius: BorderRadius.circular(widget.size * 0.28),
          border: Border.all(color: AppTheme.yellowPrimary.withValues(alpha: 0.45), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppTheme.yellowPrimary.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(
          Icons.event_available_rounded,
          size: widget.size * 0.46,
          color: AppTheme.inkDark,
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
