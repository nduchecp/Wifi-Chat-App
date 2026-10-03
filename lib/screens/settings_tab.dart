import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../providers/room_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/avatar.dart';
import 'past_rooms_screen.dart';
import 'start_screen.dart';

class SettingsTab extends ConsumerStatefulWidget {
  const SettingsTab({super.key});

  @override
  ConsumerState<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<SettingsTab> {
  final TextEditingController _nameController = TextEditingController();
  bool _isEditingName = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = ref.read(settingsProvider).displayName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveName() {
    final text = _nameController.text.trim();
    if (text.isNotEmpty) {
      ref.read(settingsProvider.notifier).setDisplayName(text);
    }
    setState(() => _isEditingName = false);
  }

  void _confirmLeaveOrEnd(bool isOwner) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final danger = isDark ? AppColors.darkDanger : AppColors.lightDanger;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isOwner ? 'End room for everyone?' : 'Leave room?'),
        content: Text(
          isOwner
              ? 'You created this room. Ending it will disconnect all devices and close the room for everyone.'
              : 'You will be disconnected from this room and return to the start screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (isOwner) {
                await ref.read(roomProvider.notifier).endRoom();
              } else {
                await ref.read(roomProvider.notifier).leaveRoom();
              }
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const StartScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: danger,
              foregroundColor: Colors.white,
            ),
            child: Text(isOwner ? 'End Room' : 'Leave Room'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final roomState = ref.watch(roomProvider);
    final room = roomState.activeRoom;
    final isOwner = roomState.isOwner;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent =
        isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final danger =
        isDark ? AppColors.darkDanger : AppColors.lightDanger;
    final surface =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final dividerColor =
        isDark ? AppColors.darkDivider : AppColors.lightDivider;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Profile Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Avatar(
                  name: settings.displayName.isNotEmpty
                      ? settings.displayName
                      : 'Me',
                  size: 54,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _isEditingName
                      ? Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _nameController,
                                autofocus: true,
                                style: TextStyle(
                                  fontFamily: AppTypography.fontHeading,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 4),
                                ),
                                onSubmitted: (_) => _saveName(),
                              ),
                            ),
                            IconButton(
                              icon: Icon(PhosphorIcons.check(), color: accent),
                              onPressed: _saveName,
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              settings.displayName.isNotEmpty
                                  ? settings.displayName
                                  : 'Tap to set your name',
                              style: TextStyle(
                                fontFamily: AppTypography.fontHeading,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isOwner ? 'Room Owner' : 'Participant',
                              style: TextStyle(
                                fontFamily: AppTypography.fontBody,
                                fontSize: 13,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                ),
                if (!_isEditingName)
                  IconButton(
                    icon: Icon(PhosphorIcons.pencilSimple(), size: 18),
                    color: textSecondary,
                    onPressed: () {
                      _nameController.text = settings.displayName;
                      setState(() => _isEditingName = true);
                    },
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // THEME SELECTOR
          _buildSectionHeader('THEME', textSecondary),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _buildThemeOption(
                  title: 'System',
                  icon: PhosphorIcons.deviceMobile(),
                  isSelected: settings.themeMode == ThemeMode.system,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .setThemeMode(ThemeMode.system),
                  accent: accent,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                _buildThemeOption(
                  title: 'Light',
                  icon: PhosphorIcons.sun(),
                  isSelected: settings.themeMode == ThemeMode.light,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .setThemeMode(ThemeMode.light),
                  accent: accent,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                _buildThemeOption(
                  title: 'Dark',
                  icon: PhosphorIcons.moon(),
                  isSelected: settings.themeMode == ThemeMode.dark,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .setThemeMode(ThemeMode.dark),
                  accent: accent,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // PREFERENCES
          _buildSectionHeader('PREFERENCES', textSecondary),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    'Save received files automatically',
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Small files (<1 MB) save immediately to app cache',
                    style: TextStyle(
                      fontFamily: AppTypography.fontBody,
                      fontSize: 12,
                      color: textSecondary,
                    ),
                  ),
                  activeColor: accent,
                  value: settings.autoSaveFiles,
                  onChanged: (val) => ref
                      .read(settingsProvider.notifier)
                      .setAutoSaveFiles(val),
                ),
                Divider(color: dividerColor, height: 1),
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Icon(PhosphorIcons.clockCounterClockwise(),
                      color: accent),
                  title: Text(
                    'Past Rooms',
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Browse archives of completed room sessions',
                    style: TextStyle(
                      fontFamily: AppTypography.fontBody,
                      fontSize: 12,
                      color: textSecondary,
                    ),
                  ),
                  trailing: Icon(PhosphorIcons.caretRight(),
                      size: 16, color: textSecondary),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PastRoomsScreen()),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ACTIVE ROOM INFO & LEAVE/END BUTTON
          if (room != null) ...[
            _buildSectionHeader('ROOM', textSecondary),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Room PIN',
                        style: TextStyle(
                          fontFamily: AppTypography.fontBody,
                          fontSize: 14,
                          color: textSecondary,
                        ),
                      ),
                      Text(
                        room.pin,
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Connected Devices',
                        style: TextStyle(
                          fontFamily: AppTypography.fontBody,
                          fontSize: 14,
                          color: textSecondary,
                        ),
                      ),
                      Text(
                        '${room.deviceCount} device(s)',
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmLeaveOrEnd(isOwner),
                      icon: Icon(
                        isOwner ? PhosphorIcons.power() : PhosphorIcons.signOut(),
                        color: danger,
                      ),
                      label: Text(
                        isOwner ? 'End Room for Everyone' : 'Leave Room',
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: danger,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: danger.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: AppTypography.fontHeading,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: color,
        ),
      ),
    );
  }

  Widget _buildThemeOption({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required Color accent,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppTypography.fontHeading,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
