import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../providers/chats_provider.dart';
import '../providers/room_provider.dart';
import '../providers/users_provider.dart';
import '../widgets/avatar.dart';
import '../widgets/search_field.dart';
import 'chat_screen.dart';

class UsersTab extends ConsumerStatefulWidget {
  final Function(Chat chat)? onChatSelected;

  const UsersTab({super.key, this.onChatSelected});

  @override
  ConsumerState<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<UsersTab> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(usersProvider);
    final roomState = ref.watch(roomProvider);
    final room = roomState.activeRoom;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent =
        isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final dividerColor =
        isDark ? AppColors.darkDivider : AppColors.lightDivider;

    final filteredUsers = users.where((u) {
      if (_searchQuery.isEmpty) return true;
      return u.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    // Sort: online first, then offline
    filteredUsers.sort((a, b) {
      if (a.isOnline && !b.isOnline) return -1;
      if (!a.isOnline && b.isOnline) return 1;
      return a.name.compareTo(b.name);
    });

    final activeCount = users.where((u) => u.isOnline).length;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Text(
                    'Users',
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Active ($activeCount)',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: SearchField(
                hintText: 'Search people...',
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),

            const SizedBox(height: 12),

            // Active Now Section Label
            if (filteredUsers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Text(
                  'ACTIVE NOW',
                  style: TextStyle(
                    fontFamily: AppTypography.fontHeading,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: textSecondary,
                  ),
                ),
              ),

            // User List or Empty State
            Expanded(
              child: filteredUsers.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: (isDark
                                        ? AppColors.darkSurface
                                        : AppColors.lightSurface),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                PhosphorIcons.usersThree(),
                                size: 40,
                                color: textSecondary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No other devices yet',
                              style: TextStyle(
                                fontFamily: AppTypography.fontHeading,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              room != null
                                  ? 'Share PIN ${room.pin} with people on your Wi-Fi network to start chatting.'
                                  : 'Connect devices to your room to chat.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: AppTypography.fontBody,
                                fontSize: 14,
                                height: 1.4,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filteredUsers.length,
                      separatorBuilder: (_, __) => Divider(
                        color: dividerColor,
                        height: 1,
                        indent: 72,
                      ),
                      itemBuilder: (context, index) {
                        final user = filteredUsers[index];
                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          leading: Avatar(
                            name: user.name,
                            size: 48,
                            showOnline: true,
                            isOnline: user.isOnline,
                          ),
                          title: Row(
                            children: [
                              Text(
                                user.name,
                                style: TextStyle(
                                  fontFamily: AppTypography.fontHeading,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: user.isOnline
                                      ? textPrimary
                                      : textSecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                user.deviceType == DeviceType.desktop
                                    ? PhosphorIcons.desktop()
                                    : PhosphorIcons.deviceMobile(),
                                size: 16,
                                color: textSecondary,
                              ),
                            ],
                          ),
                          subtitle: Text(
                            user.isOnline ? 'Active on Wi-Fi' : 'Offline',
                            style: TextStyle(
                              fontFamily: AppTypography.fontBody,
                              fontSize: 13,
                              color: textSecondary,
                            ),
                          ),
                          trailing: Icon(
                            PhosphorIcons.chatCircle(PhosphorIconsStyle.regular),
                            size: 20,
                            color: accent,
                          ),
                          onTap: () => _openPrivateChat(user),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPrivateChat(User user) {
    final chat =
        ref.read(chatsProvider.notifier).getOrCreatePrivateChat(user);
    if (widget.onChatSelected != null) {
      widget.onChatSelected!(chat);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: chat.id,
            title: chat.title,
            isGroup: false,
            peer: user,
          ),
        ),
      );
    }
  }
}
