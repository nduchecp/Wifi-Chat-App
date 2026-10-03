import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../providers/room_provider.dart';
import 'chat_screen.dart';

class PastRoomsScreen extends ConsumerWidget {
  const PastRoomsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomState = ref.watch(roomProvider);
    final pastRooms = roomState.pastRooms;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent =
        isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final dividerColor =
        isDark ? AppColors.darkDivider : AppColors.lightDivider;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Past Rooms'),
      ),
      body: pastRooms.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      PhosphorIcons.archive(),
                      size: 48,
                      color: textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No past rooms yet.',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'When a room ends, its chats and files will be archived here on this device.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTypography.fontBody,
                        fontSize: 14,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: pastRooms.length,
              separatorBuilder: (_, __) => Divider(
                color: dividerColor,
                height: 1,
                indent: 64,
              ),
              itemBuilder: (context, index) {
                final room = pastRooms[index];
                final dateStr =
                    DateFormat('MMM d, y • HH:mm').format(room.createdAt);

                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIcons.door(),
                      size: 22,
                      color: accent,
                    ),
                  ),
                  title: Text(
                    'Room PIN: ${room.pin}',
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '$dateStr • ${room.deviceCount} devices',
                    style: TextStyle(
                      fontFamily: AppTypography.fontBody,
                      fontSize: 13,
                      color: textSecondary,
                    ),
                  ),
                  trailing: Icon(
                    PhosphorIcons.caretRight(),
                    size: 18,
                    color: textSecondary,
                  ),
                  onTap: () {
                    // Open read-only view of Everyone room
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          chatId: 'everyone',
                          title: 'Past Room: ${room.pin}',
                          isGroup: true,
                          isReadOnly: true,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
