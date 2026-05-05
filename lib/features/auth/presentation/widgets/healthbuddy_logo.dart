import 'package:flutter/material.dart';

class HealthBuddyLogo extends StatefulWidget {
  const HealthBuddyLogo({
    super.key,
    this.size = 92,
  });

  final double size;

  @override
  State<HealthBuddyLogo> createState() => _HealthBuddyLogoState();
}

class _HealthBuddyLogoState extends State<HealthBuddyLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      reverseDuration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        final scale = 1.0 + (0.08 * t);
        return Transform.scale(
          scale: scale,
          child: Container(
            height: widget.size,
            width: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  colors.primary.withOpacity(0.16),
                  colors.secondary.withOpacity(0.12),
                ],
              ),
              border: Border.all(color: colors.primary.withOpacity(0.35)),
            ),
            child: Icon(
              Icons.favorite,
              color: colors.primary,
              size: widget.size * 0.46,
            ),
          ),
        );
      },
    );
  }
}
