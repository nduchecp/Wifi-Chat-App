import 'package:flutter/material.dart';
import '../app/theme.dart';
import 'online_dot.dart';

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  final bool showOnline;
  final bool isOnline;
  final Color? backgroundColor;

  const Avatar({
    super.key,
    required this.name,
    this.size = 48,
    this.showOnline = false,
    this.isOnline = true,
    this.backgroundColor,
  });

  String _getInitials(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return '?';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }

  Color _getColorForName(String raw) {
    if (backgroundColor != null) return backgroundColor!;
    const palette = [
      Color(0xFF4F6EF0),
      Color(0xFF8B5CF6),
      Color(0xFFEC4899),
      Color(0xFFF97316),
      Color(0xFF10B981),
      Color(0xFF06B6D4),
    ];
    int hash = 0;
    for (int i = 0; i < raw.length; i++) {
      hash = raw.codeUnitAt(i) + ((hash << 5) - hash);
    }
    return palette[hash.abs() % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColorForName(name);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              _getInitials(name),
              style: TextStyle(
                fontFamily: AppTypography.fontHeading,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.38,
                color: color,
              ),
            ),
          ),
          if (showOnline && isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: OnlineDot(
                size: size * 0.26,
                borderWidth: 2,
              ),
            ),
        ],
      ),
    );
  }
}
