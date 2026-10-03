import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../providers/chats_provider.dart';
import '../providers/room_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/users_provider.dart';
import '../widgets/avatar.dart';
import '../widgets/search_field.dart';
import '../widgets/unread_badge.dart';
import 'chat_screen.dart';

class ChatsTab extends ConsumerStatefulWidget {
  final Function(Chat chat)? onChatSelected; // For Windows split-view

  const ChatsTab({super.key, this.onChatSelected});

  @override
  ConsumerState<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends ConsumerState<ChatsTab> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final roomState = ref.watch(roomProvider);
    final users = ref.watch(usersProvider);
    final chats = ref.watch(chatsProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent =
        isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final dividerColor =
        isDark ? AppColors.darkDivider : AppColors.lightDivider;

    final room = roomState.activeRoom;
    final pin = room?.pin ?? '';
    final deviceCount = room?.deviceCount ?? 1;

    // Filter chats
    final filteredChats = chats.where((c) {
      if (_searchQuery.isEmpty) return true;
      return c.title.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final everyoneChat = chats.firstWhere(
      (c) => c.id == 'everyone',
      orElse: () => Chat(
        id: 'everyone',
        title: 'Everyone',
        isGroup: true,
        updatedAt: DateTime.now(),
      ),
    );

    final privateChats =
        filteredChats.where((c) => c.id != 'everyone').toList();

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Top Header: Avatar, "Chats", Room Info Badge
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Avatar(
                    name: settings.displayName.isNotEmpty
                        ? settings.displayName
                        : 'Me',
                    size: 38,
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Chats',
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (pin.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(PhosphorIcons.key(), size: 14, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            'PIN: $pin',
                            style: TextStyle(
                              fontFamily: AppTypography.fontHeading,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '• $deviceCount',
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

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: SearchField(
                hintText: 'Search chats...',
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),

            const SizedBox(height: 8),

            // Active Now horizontal strip (matching inspiration screens)
            if (users.isNotEmpty) ...[
              SizedBox(
                height: 84,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final u = users[index];
                    return GestureDetector(
                      onTap: () => _openPrivateChat(u),
                      child: Container(
                        width: 64,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Avatar(
                              name: u.name,
                              size: 44,
                              showOnline: true,
                              isOnline: u.isOnline,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              u.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTypography.fontBody,
                                fontSize: 11,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Divider(
                color: dividerColor,
                height: 1,
                thickness: 0.8,
              ),
            ],

            // Chat list
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  // Pinned "Everyone" Room
                  _buildChatRow(
                    chat: everyoneChat,
                    title: 'Everyone',
                    isEveryone: true,
                    isDark: isDark,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    dividerColor: dividerColor,
                    onTap: () => _openChat(everyoneChat),
                  ),

                  // Private Chats
                  for (final chat in privateChats)
                    _buildChatRow(
                      chat: chat,
                      title: chat.title,
                      isEveryone: false,
                      isDark: isDark,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      dividerColor: dividerColor,
                      onTap: () => _openChat(chat),
                    ),

                  // Empty state for private chats
                  if (privateChats.isEmpty && _searchQuery.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 36),
                      child: Center(
                        child: Text(
                          'No private chats yet.\nTap a contact in the Users tab to chat 1-on-1.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTypography.fontBody,
                            fontSize: 14,
                            height: 1.4,
                            color: textSecondary.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatRow({
    required Chat chat,
    required String title,
    required bool isEveryone,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color dividerColor,
    required VoidCallback onTap,
  }) {
    final lastMsg = chat.lastMessage;
    final timeStr = lastMsg != null
        ? DateFormat('HH:mm').format(lastMsg.timestamp)
        : '';
    final preview = lastMsg != null
        ? (lastMsg.isDeleted ? 'Message deleted' : lastMsg.content)
        : (isEveryone ? 'Room for everyone on Wi-Fi' : 'Start chatting');

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 72,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                if (isEveryone)
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: (isDark
                              ? AppColors.darkAccent
                              : AppColors.lightAccent)
                          .withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIcons.users(PhosphorIconsStyle.fill),
                      color: isDark
                          ? AppColors.darkAccent
                          : AppColors.lightAccent,
                      size: 24,
                    ),
                  )
                else
                  Avatar(
                    name: title,
                    size: 48,
                    showOnline: true,
                    isOnline: chat.peer?.isOnline ?? true,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTypography.fontHeading,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          if (timeStr.isNotEmpty)
                            Text(
                              timeStr,
                              style: TextStyle(
                                fontFamily: AppTypography.fontBody,
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTypography.fontBody,
                                fontSize: 13,
                                color: textSecondary,
                              ),
                            ),
                          ),
                          if (chat.unreadCount > 0)
                            UnreadBadge(count: chat.unreadCount),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openChat(Chat chat) {
    if (widget.onChatSelected != null) {
      widget.onChatSelected!(chat);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: chat.id,
            title: chat.title,
            isGroup: chat.isGroup,
            peer: chat.peer,
          ),
        ),
      );
    }
  }

  void _openPrivateChat(User user) {
    final chat =
        ref.read(chatsProvider.notifier).getOrCreatePrivateChat(user);
    _openChat(chat);
  }
}
