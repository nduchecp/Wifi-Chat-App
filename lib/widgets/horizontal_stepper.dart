import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';

class StepperStepData {
  final String title;
  final IconData icon;

  const StepperStepData({required this.title, required this.icon});
}

class HorizontalStepper extends StatelessWidget {
  final int currentStep; // 0, 1, or 2
  final ValueChanged<int>? onStepTapped;
  final List<StepperStepData>? steps;

  const HorizontalStepper({
    super.key,
    required this.currentStep,
    this.onStepTapped,
    this.steps,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final dividerColor =
        isDark ? AppColors.darkDivider : AppColors.lightDivider;

    final stepList = steps ?? [
      StepperStepData(title: 'Name', icon: PhosphorIcons.user()),
      StepperStepData(title: 'Profile', icon: PhosphorIcons.identificationCard()),
      StepperStepData(title: 'Connect', icon: PhosphorIcons.broadcast()),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(stepList.length * 2 - 1, (index) {
          if (index.isOdd) {
            // Connector line
            final stepBefore = index ~/ 2;
            final isCompleted = stepBefore < currentStep;
            return Expanded(
              child: Container(
                height: 2.5,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: isCompleted ? accent : dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }

          // Step item
          final stepIndex = index ~/ 2;
          final step = stepList[stepIndex];
          final isActive = stepIndex == currentStep;
          final isPast = stepIndex < currentStep;

          final Color circleBg;
          final Color iconColor;
          final Border? border;

          if (isPast) {
            circleBg = accent;
            iconColor = Colors.white;
            border = null;
          } else if (isActive) {
            circleBg = accent.withValues(alpha: 0.15);
            iconColor = accent;
            border = Border.all(color: accent, width: 2);
          } else {
            circleBg = isDark ? const Color(0xFF1E212A) : const Color(0xFFF0F1F5);
            iconColor = textSecondary;
            border = Border.all(color: dividerColor, width: 1);
          }

          return GestureDetector(
            onTap: (onStepTapped != null && isPast)
                ? () => onStepTapped!(stepIndex)
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: circleBg,
                    shape: BoxShape.circle,
                    border: border,
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: isPast
                        ? const Icon(
                            Icons.check,
                            size: 18,
                            color: Colors.white,
                          )
                        : Icon(
                            step.icon,
                            size: 18,
                            color: iconColor,
                          ),

                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  step.title,
                  style: TextStyle(
                    fontFamily: AppTypography.fontHeading,
                    fontSize: 11,
                    fontWeight:
                        isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive
                        ? textPrimary
                        : (isPast ? textPrimary : textSecondary),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

