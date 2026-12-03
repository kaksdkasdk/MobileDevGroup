import 'package:flutter/material.dart';

// A progress bar that slides to its value when it appears (small animation).
class AnimatedProgressBar extends StatelessWidget {
  final double value; // 0.0 to 1.0

  const AnimatedProgressBar({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) => LinearProgressIndicator(
        value: animatedValue,
        minHeight: 8,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
