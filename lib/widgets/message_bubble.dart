import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../data/models.dart';
import 'avatar.dart';
import 'file_bubble.dart';
import 'tick_icon.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isSent;
  final bool showSenderName;
  final bool showAvatar;
  final VoidCallback? onLongPress;
  final VoidCallback? onReplyTap;
  final VoidCallback? onFileOpen;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isSent,
    this.showSenderName = false,
    this.showAvatar = false,
    this.onLongPress,
    this.onReplyTap,
    this.onFileOpen,
  });

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url.startsWith('http') ? url : 'https://$url');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Color _getSenderColor(String name) {
    const colors = [
      Color(0xFF4F6EF0), // Blue Accent
      Color(0xFF8B5CF6), // Purple
      Color(0xFFEC4899), // Pink
      Color(0xFFF97316), // Orange
      Color(0xFF06B6D4), // Cyan
      Color(0xFF6366F1), // Indigo
      Color(0xFFF59E0B), // Amber
    ];
    final hash = name.codeUnits.fold<int>(0, (prev, elem) => prev + elem);
    return colors[hash.abs() % colors.length];
  }

  Widget _buildRoleBadge(String? role, bool isDark) {
    final cleanRole = (role ?? 'Paster').toUpperCase();
    final isHost = cleanRole == 'HOST' || cleanRole == 'COPIER';
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final Color badgeBg = isHost
        ? accent.withValues(alpha: 0.16)
        : secondary.withValues(alpha: 0.14);

    final Color badgeBorder = isHost
        ? accent.withValues(alpha: 0.5)
        : secondary.withValues(alpha: 0.35);

    final Color badgeText = isHost ? accent : secondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: badgeBorder, width: 0.8),
      ),
      child: Text(
        isHost ? 'HOST' : 'PASTER',
        style: TextStyle(
          fontFamily: AppTypography.fontHeading,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: badgeText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    // Tokens from design.md
    final bubbleColor = isSent
        ? (isDark ? AppColors.darkSentBubble : AppColors.lightSentBubble)
        : (isDark
            ? AppColors.darkReceivedBubble
            : AppColors.lightReceivedBubble);

    final textColor = isSent
        ? (isDark ? AppColors.darkSentBubbleText : AppColors.lightSentBubbleText)
        : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary);

    final secondaryColor = isSent
        ? Colors.white.withValues(alpha: 0.75)
        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary);

    final timeString = DateFormat('HH:mm').format(message.timestamp);

    // Design spec: radius 18, with smaller 4px radius on corner nearest sender
    final borderRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft:
          isSent ? const Radius.circular(18) : const Radius.circular(4),
      bottomRight:
          isSent ? const Radius.circular(4) : const Radius.circular(18),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Row(
        mainAxisAlignment:
            isSent ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isSent && showAvatar) ...[
            Avatar(name: message.senderName, size: 28),
            const SizedBox(width: 8),
          ] else if (!isSent && !showAvatar) ...[
            const SizedBox(width: 36),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: onLongPress,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: (screenWidth * 0.75).clamp(240.0, 520.0),
                ),
                decoration: BoxDecoration(
                  color: message.isDeleted
                      ? (isDark
                          ? AppColors.darkSurface
                          : AppColors.lightSurface)
                      : bubbleColor,
                  borderRadius: borderRadius,
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sender Name + Host/Paster role badge
                    if (!isSent && showSenderName) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                '~ ${message.senderName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTypography.fontHeading,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: _getSenderColor(message.senderName),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildRoleBadge(message.senderRole, isDark),
                          ],
                        ),
                      ),
                    ],

                    // Reply quote block
                    if (message.replyTo != null && !message.isDeleted) ...[
                      GestureDetector(
                        onTap: onReplyTap,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSent
                                ? Colors.black.withValues(alpha: 0.12)
                                : (isDark
                                    ? Colors.black.withValues(alpha: 0.25)
                                    : Colors.black.withValues(alpha: 0.05)),
                            borderRadius: BorderRadius.circular(8),
                            border: Border(
                              left: BorderSide(
                                color: isSent
                                    ? Colors.white.withValues(alpha: 0.85)
                                    : _getSenderColor(
                                        message.replyTo!.senderName),
                                width: 3.5,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message.replyTo!.senderName,
                                style: TextStyle(
                                  fontFamily: AppTypography.fontHeading,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isSent
                                      ? Colors.white
                                      : _getSenderColor(
                                          message.replyTo!.senderName),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                message.replyTo!.content,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTypography.fontBody,
                                  fontSize: 12,
                                  color: secondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Main message content
                    if (message.isDeleted) ...[
                      Text(
                        'Message deleted',
                        style: TextStyle(
                          fontFamily: AppTypography.fontBody,
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          color: secondaryColor,
                        ),
                      ),
                    ] else if (message.type == MessageType.file &&
                        message.file != null) ...[
                      FileBubble(
                        file: message.file!,
                        isSent: isSent,
                        onOpen: onFileOpen,
                      ),
                    ] else if (message.type == MessageType.link) ...[
                      InkWell(
                        onTap: () => _launchUrl(message.content),
                        child: Text(
                          message.content,
                          style: TextStyle(
                            fontFamily: AppTypography.fontBody,
                            fontSize: 15,
                            decoration: TextDecoration.underline,
                            decorationColor: isSent
                                ? Colors.white
                                : (isDark
                                    ? AppColors.darkAccent
                                    : AppColors.lightAccent),
                            color: isSent
                                ? Colors.white
                                : (isDark
                                    ? AppColors.darkAccent
                                    : AppColors.lightAccent),
                          ),
                        ),
                      ),
                    ] else ...[
                      Text(
                        message.content,
                        style: AppTypography.messageText(textColor),
                      ),
                    ],

                    const SizedBox(height: 3),

                    // Timestamp and Delivery Status
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Spacer(),
                        Text(
                          timeString,
                          style: TextStyle(
                            fontFamily: AppTypography.fontBody,
                            fontSize: 11,
                            color: secondaryColor,
                          ),
                        ),
                        if (isSent) ...[
                          const SizedBox(width: 4),
                          TickIcon(
                            status: message.status,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: 13,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
