import 'package:flutter/material.dart';

class LogoMark extends StatelessWidget {
  final double size;
  final bool useAssetImage;

  const LogoMark({
    super.key,
    this.size = 72,
    this.useAssetImage = true,
  });

  @override
  Widget build(BuildContext context) {
    if (useAssetImage) {
      return Image.asset(
        'assets/images/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildVector(context),
      );
    }
    return _buildVector(context);
  }

  Widget _buildVector(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greyBubbleColor =
        isDark ? const Color(0xFF232730) : const Color(0xFFE2E6EE);
    final blueBubbleColor =
        isDark ? const Color(0xFF5B79F5) : const Color(0xFF4F6EF0);

    final bubbleW = size * 0.654;
    final bubbleH = size * 0.523;
    final rLarge = Radius.circular(bubbleH * 0.46);
    final rSmall = Radius.circular(bubbleH * 0.16);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Back / grey bubble (top-left)
          Positioned(
            left: 0,
            top: size * 0.08,
            child: Container(
              width: bubbleW,
              height: bubbleH,
              decoration: BoxDecoration(
                color: greyBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: rLarge,
                  topRight: rLarge,
                  bottomLeft: rLarge,
                  bottomRight: rSmall,
                ),
              ),
            ),
          ),
          // Front / blue accent bubble (bottom-right)
          Positioned(
            right: 0,
            bottom: size * 0.08,
            child: Container(
              width: bubbleW,
              height: bubbleH,
              decoration: BoxDecoration(
                color: blueBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: rLarge,
                  topRight: rLarge,
                  bottomLeft: rLarge,
                  bottomRight: rSmall,
                ),
                boxShadow: [
                  BoxShadow(
                    color: blueBubbleColor.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

