import 'package:flutter/material.dart';
import '../app/colors.dart';

class OnlineDot extends StatelessWidget {
  final double size;
  final double borderWidth;

  const OnlineDot({
    super.key,
    this.size = 12,
    this.borderWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBackground : AppColors.lightBackground;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.onlineDot,
        shape: BoxShape.circle,
        border: Border.all(
          color: bgColor,
          width: borderWidth,
        ),
      ),
    );
  }
}
