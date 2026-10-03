import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../providers/chats_provider.dart';
import '../providers/room_provider.dart';
import '../services/p2p_network_service.dart';
import '../widgets/avatar.dart';
import '../widgets/input_bar.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String title;
  final bool isGroup;
  final bool isReadOnly;
  final User? peer;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.title,
    this.isGroup = false,
    this.isReadOnly = false,
    this.peer,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  Message? _replyingTo;

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSendMessage(String text) {
    ref.read(messagesFamilyProvider(widget.chatId).notifier).sendTextMessage(
          text: text,
          replyTo: _replyingTo,
        );
    setState(() => _replyingTo = null);
    _scrollToBottom();
  }

  void _showAttachmentSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(PhosphorIcons.image(), color: accent),
                  ),
                  title: const Text('Send Photo (up to 5 MB)'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _simulateSendFile('camera_photo.jpg', 850 * 1024);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(PhosphorIcons.fileText(), color: accent),
                  ),
                  title: const Text('Send Document / File (up to 5 MB)'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _simulateSendFile('shared_document.pdf', 2400 * 1024);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _simulateSendFile(String fileName, int sizeBytes) {
    // 5 MB rule enforcement
    if (sizeBytes > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Files over 5 MB cannot be shared.'),
          backgroundColor: AppColors.lightDanger,
        ),
      );
      return;
    }

    ref.read(messagesFamilyProvider(widget.chatId).notifier).sendFileMessage(
          fileName: fileName,
          sizeBytes: sizeBytes,
        );
    _scrollToBottom();
  }

  void _showMessageOptions(Message message) {
    if (widget.isReadOnly) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final danger = isDark ? AppColors.darkDanger : AppColors.lightDanger;

    showModalBottomSheet(
      context: context,
      backgroundColor:
          isDark ? AppColors.darkSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(PhosphorIcons.arrowBendUpLeft()),
                title: const Text('Reply'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _replyingTo = message);
                },
              ),
              ListTile(
                leading: Icon(PhosphorIcons.copy()),
                title: const Text('Copy Text'),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: message.content));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Message copied to clipboard'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              if (!message.isDeleted)
                ListTile(
                  leading: Icon(PhosphorIcons.trash(), color: danger),
                  title: Text('Delete for Everyone',
                      style: TextStyle(color: danger)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDelete(message);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _confirmDelete(Message message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final danger = isDark ? AppColors.darkDanger : AppColors.lightDanger;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text(
          'This will remove the message on your device and for everyone in this room.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(messagesFamilyProvider(widget.chatId).notifier)
                  .deleteMessage(message.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(messagesFamilyProvider(widget.chatId));
    final roomState = ref.watch(roomProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    String subtitle = '';
    if (widget.isGroup) {
      final count = roomState.activeRoom?.deviceCount ?? 1;
      subtitle = '$count device${count == 1 ? '' : 's'} on Wi-Fi';
    } else if (widget.peer != null) {
      subtitle = widget.peer!.isOnline ? 'Active now' : 'Offline';
    }

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Avatar(
              name: widget.title,
              size: 38,
              showOnline: !widget.isGroup,
              isOnline: widget.peer?.isOnline ?? true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: AppTypography.fontBody,
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages list or Empty State
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            PhosphorIcons.chatsCircle(),
                            size: 48,
                            color: textSecondary.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.isReadOnly
                                ? 'No messages in this chat'
                                : 'No messages yet. Say hello.',
                            style: TextStyle(
                              fontFamily: AppTypography.fontBody,
                              fontSize: 15,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final p2p = P2PNetworkService.instance;
                      final myUserId = p2p.selfUserId;
                      final isSent = (myUserId != null && myUserId.isNotEmpty && msg.senderId == myUserId) ||
                          (p2p.isHosting && msg.senderId == 'host') ||
                          msg.senderId == 'self';

                      // Date header check
                      bool showDateHeader = false;
                      if (index == 0) {
                        showDateHeader = true;
                      } else {
                        final prevMsg = messages[index - 1];
                        if (msg.timestamp.day != prevMsg.timestamp.day) {
                          showDateHeader = true;
                        }
                      }

                      return Column(
                        children: [
                          if (showDateHeader)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkSurface
                                      : AppColors.lightSurface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _formatDateHeader(msg.timestamp),
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontBody,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          MessageBubble(
                            message: msg,
                            isSent: isSent,
                            showSenderName: !isSent,
                            showAvatar: !isSent,
                            onLongPress: () => _showMessageOptions(msg),
                            onReplyTap: () {
                              if (msg.replyTo != null) {
                                // Jump or highlight could be added
                              }
                            },
                          ),
                        ],
                      );
                    },
                  ),
          ),

          // Input Bar (Hidden if read-only)
          if (!widget.isReadOnly)
            InputBar(
              onSend: _handleSendMessage,
              onAttach: _showAttachmentSheet,
              replyingTo: _replyingTo,
              onCancelReply: () => setState(() => _replyingTo = null),
            ),
        ],
      ),
    );
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) return 'Today';
    if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }
    return DateFormat('MMMM d, y').format(date);
  }
}
