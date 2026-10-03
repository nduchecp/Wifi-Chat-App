import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../data/models.dart';

class FileBubble extends StatelessWidget {
  final FileAttachment file;
  final bool isSent;
  final VoidCallback? onOpen;
  final VoidCallback? onCancel;

  const FileBubble({
    super.key,
    required this.file,
    required this.isSent,
    this.onOpen,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isSent
        ? (isDark ? AppColors.darkSentBubbleText : AppColors.lightSentBubbleText)
        : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary);
    final secondaryTextColor = isSent
        ? Colors.white.withValues(alpha: 0.8)
        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary);
    final iconBoxColor = isSent
        ? Colors.white.withValues(alpha: 0.2)
        : (isDark ? AppColors.darkSurface : AppColors.lightSurface);

    return InkWell(
      onTap: file.isTransferring ? null : onOpen,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBoxColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIcons.file(),
                    size: 20,
                    color: primaryTextColor,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        file.formattedSize,
                        style: TextStyle(
                          fontFamily: AppTypography.fontBody,
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (file.isTransferring) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.x(),
                      size: 16,
                      color: primaryTextColor,
                    ),
                    onPressed: onCancel,
                  ),
                ],
              ],
            ),
            if (file.isTransferring) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: file.transferProgress,
                  minHeight: 4,
                  backgroundColor: iconBoxColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isSent ? Colors.white : (isDark ? AppColors.darkAccent : AppColors.lightAccent),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
