import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../providers/connectivity_provider.dart';
import '../providers/room_provider.dart';
import '../widgets/logo_mark.dart';
import 'main_shell.dart';
import 'no_wifi_screen.dart';
import 'start_screen.dart';
import '../services/permission_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApp();
    });
  }

  Future<void> _initializeApp() async {
    final startTime = DateTime.now();

    // 1. Discover room state & load settings
    await ref.read(roomProvider.notifier).discover();

    // 2. Request initial permissions if opened for the first time
    await PermissionService.instance.requestInitialPermissionsIfNeeded();

    // 3. Minimum 1 second display
    final elapsed = DateTime.now().difference(startTime);
    if (elapsed.inMilliseconds < 1000) {
      await Future.delayed(
          Duration(milliseconds: 1000 - elapsed.inMilliseconds));
    }

    if (!mounted) return;

    final connectivity = ref.read(connectivityProvider);
    final roomState = ref.read(roomProvider);

    if (!connectivity.hasWifiOrHotspot) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const NoWifiScreen()),
      );
      return;
    }

    if (roomState.activeRoom != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const StartScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const LogoMark(size: 84),
            const SizedBox(height: 24),
            Text(
              'copy&paste',
              style: TextStyle(
                fontFamily: AppTypography.fontHeading,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Live notes, straight to the screen',
              style: TextStyle(
                fontFamily: AppTypography.fontBody,
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: textSecondary,
              ),
            ),

          ],
        ),
      ),
    );
  }
}
