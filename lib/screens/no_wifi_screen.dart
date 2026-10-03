import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../providers/connectivity_provider.dart';
import 'start_screen.dart';

class NoWifiScreen extends ConsumerWidget {
  const NoWifiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Auto-advance when WiFi connects
    ref.listen<ConnectivityStatus>(connectivityProvider, (prev, next) {
      if (next.hasWifiOrHotspot) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const StartScreen()),
        );
      }
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent =
        isDark ? AppColors.darkAccent : AppColors.lightAccent;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurface
                        : AppColors.lightSurface,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIcons.wifiSlash(),
                    size: 38,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "You're not connected to WiFi",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTypography.fontHeading,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'copy&paste needs a WiFi network or a hotspot. Connect, then come back.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTypography.fontBody,
                    fontSize: 15,
                    height: 1.4,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      // Bypass for testing / hotspot or proceed
                      ref
                          .read(connectivityProvider.notifier)
                          .forceSetConnected(true);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const StartScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangle(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'I Am Connected / Continue',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoundedRectangle extends RoundedRectangleBorder {
  const RoundedRectangle({super.borderRadius});
}
