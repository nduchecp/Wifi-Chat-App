import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../data/models.dart';
import 'chats_tab.dart';
import 'chat_screen.dart';
import 'settings_tab.dart';
import 'users_tab.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;
  Chat? _selectedChatForDesktop;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent =
        isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final surface =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final dividerColor =
        isDark ? AppColors.darkDivider : AppColors.lightDivider;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        if (isWide) {
          // Responsive Windows / Desktop Split View
          return Scaffold(
            backgroundColor:
                isDark ? AppColors.darkBackground : AppColors.lightBackground,
            body: Row(
              children: [
                // Left Master Pane (360px wide)
                SizedBox(
                  width: 360,
                  child: Column(
                    children: [
                      Expanded(
                        child: IndexedStack(
                          index: _currentIndex,
                          children: [
                            ChatsTab(
                              onChatSelected: (chat) {
                                setState(() => _selectedChatForDesktop = chat);
                              },
                            ),
                            UsersTab(
                              onChatSelected: (chat) {
                                setState(() => _selectedChatForDesktop = chat);
                              },
                            ),
                            const SettingsTab(),
                          ],
                        ),
                      ),
                      _buildBottomNav(
                        isDark: isDark,
                        surface: surface,
                        dividerColor: dividerColor,
                        accent: accent,
                        textSecondary: textSecondary,
                      ),
                    ],
                  ),
                ),
                VerticalDivider(width: 1, color: dividerColor),
                // Right Detail Pane
                Expanded(
                  child: _selectedChatForDesktop != null
                      ? ChatScreen(
                          chatId: _selectedChatForDesktop!.id,
                          title: _selectedChatForDesktop!.title,
                          isGroup: _selectedChatForDesktop!.isGroup,
                          peer: _selectedChatForDesktop!.peer,
                        )
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                PhosphorIcons.chats(),
                                size: 56,
                                color: textSecondary.withValues(alpha: 0.4),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Select a chat to start messaging',
                                style: TextStyle(
                                  fontFamily: AppTypography.fontHeading,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          );
        }

        // Standard Mobile Phone Layout
        return Scaffold(
          backgroundColor:
              isDark ? AppColors.darkBackground : AppColors.lightBackground,
          body: IndexedStack(
            index: _currentIndex,
            children: const [
              ChatsTab(),
              UsersTab(),
              SettingsTab(),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(
            isDark: isDark,
            surface: isDark ? AppColors.darkBackground : AppColors.lightBackground,
            dividerColor: dividerColor,
            accent: accent,
            textSecondary: textSecondary,
          ),
        );
      },
    );
  }

  Widget _buildBottomNav({
    required bool isDark,
    required Color surface,
    required Color dividerColor,
    required Color accent,
    required Color textSecondary,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: dividerColor, width: 1)),
      ),
      child: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        backgroundColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: 0.12),
        elevation: 0,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: Icon(PhosphorIcons.chatCircle(), color: textSecondary),
            selectedIcon: Icon(
              PhosphorIcons.chatCircle(PhosphorIconsStyle.fill),
              color: accent,
            ),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIcons.users(), color: textSecondary),
            selectedIcon: Icon(
              PhosphorIcons.users(PhosphorIconsStyle.fill),
              color: accent,
            ),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIcons.gear(), color: textSecondary),
            selectedIcon: Icon(
              PhosphorIcons.gear(PhosphorIconsStyle.fill),
              color: accent,
            ),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
