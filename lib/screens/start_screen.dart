import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../app/colors.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../providers/connectivity_provider.dart';
import '../providers/room_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/users_provider.dart';
import '../widgets/horizontal_stepper.dart';
import '../widgets/logo_mark.dart';
import '../services/permission_service.dart';
import 'main_shell.dart';


class StartScreen extends ConsumerStatefulWidget {
  const StartScreen({super.key});

  @override
  ConsumerState<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends ConsumerState<StartScreen> {
  int _currentStep = 0; // 0: Name, 1: Profile Selection, 2: Connect/Lobby
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _hostIpController = TextEditingController();
  UserRole _selectedRole = UserRole.copier;
  bool _isCopierHosting = true; // For Copier: host vs join
  String? _nameError;
  String? _joinError;
  bool _isJoining = false;
  bool _showManualIpInput = false;
  bool _isReturningUser = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _nameController.text = settings.displayName;
    _selectedRole = settings.selectedRole;
    _isReturningUser = settings.displayName.trim().isNotEmpty;
    _currentStep = _isReturningUser ? 1 : 0;

    // Ask for permissions once opened for the first time
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PermissionService.instance.requestInitialPermissionsIfNeeded();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    _hostIpController.dispose();
    super.dispose();
  }

  void _saveName() {
    final text = _nameController.text.trim();
    if (text.isNotEmpty) {
      ref.read(settingsProvider.notifier).setDisplayName(text);
      if (_nameError != null) {
        setState(() => _nameError = null);
      }
    }
  }

  void _showEditNameDialog() {
    final editController = TextEditingController(text: _nameController.text.trim());
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
        final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
        final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

        return AlertDialog(
          backgroundColor: surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Edit Your Name',
            style: TextStyle(
              fontFamily: AppTypography.fontHeading,
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: textPrimary,
            ),
          ),
          content: TextField(
            controller: editController,
            autofocus: true,
            style: TextStyle(
              color: textPrimary,
              fontFamily: AppTypography.fontBody,
            ),
            decoration: InputDecoration(
              hintText: 'Enter your name',
              hintStyle: TextStyle(color: textSecondary),
              prefixIcon: Icon(PhosphorIcons.user(), color: accent),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                final newName = editController.text.trim();
                if (newName.isNotEmpty) {
                  setState(() {
                    _nameController.text = newName;
                  });
                  ref.read(settingsProvider.notifier).setDisplayName(newName);
                  Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _goToStep(int step) {
    if (step > _currentStep && _currentStep == 0) {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        setState(() => _nameError = 'Please enter your name to continue');
        return;
      }
      _saveName();
    }

    if (step == 2 && _selectedRole == UserRole.copier && _isCopierHosting) {
      // Auto-create room for copier host if not already active
      final active = ref.read(roomProvider).activeRoom;
      if (active == null) {
        ref.read(roomProvider.notifier).createRoom();
      }
    }

    setState(() {
      _currentStep = step;
    });
  }

  Future<void> _handlePasterJoin(String pin, {String? manualHostIp}) async {
    final cleanPin = pin.trim();
    if (cleanPin.length < 4) {
      setState(() => _joinError = 'Enter a valid 4-digit code');
      return;
    }

    setState(() {
      _isJoining = true;
      _joinError = null;
    });

    final effectiveHostIp = (manualHostIp != null && manualHostIp.trim().isNotEmpty)
        ? manualHostIp.trim()
        : (_hostIpController.text.trim().isNotEmpty ? _hostIpController.text.trim() : null);

    final success = await ref.read(roomProvider.notifier).joinRoom(
      cleanPin,
      hostIp: effectiveHostIp,
    );

    if (!mounted) return;
    setState(() => _isJoining = false);

    if (success) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } else {
      final roomState = ref.read(roomProvider);
      setState(() {
        _joinError = roomState.errorMessage ?? 'Room PIN not found or host not reachable on this Wi-Fi/Hotspot';
        _showManualIpInput = true; // Auto-reveal manual IP field if discovery couldn't find host
      });
    }
  }



  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Top Branding Header
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const LogoMark(size: 58),
                  const SizedBox(height: 8),
                  Text(
                    'copy&paste',
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Live notes, straight to the screen',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTypography.fontBody,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Horizontal Stepper Bar
            HorizontalStepper(
              currentStep: _isReturningUser
                  ? (_currentStep - 1).clamp(0, 1)
                  : _currentStep,
              steps: _isReturningUser
                  ? [
                      StepperStepData(
                        title: 'Role',
                        icon: PhosphorIcons.identificationCard(),
                      ),
                      StepperStepData(
                        title: 'Lobby',
                        icon: PhosphorIcons.broadcast(),
                      ),
                    ]
                  : null,
              onStepTapped: (index) {
                if (_isReturningUser) {
                  _goToStep(index + 1);
                } else {
                  _goToStep(index);
                }
              },
            ),
            const SizedBox(height: 8),

            // Step Content
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _buildCurrentStep(
                  isDark: isDark,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  accent: accent,
                  surfaceColor: surfaceColor,
                ),
              ),
                ),
          ],
        ),
      ),
    );

  }

  Widget _buildCurrentStep({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required Color surfaceColor,
  }) {
    switch (_currentStep) {
      case 0:
        return _buildNameStep(
          isDark: isDark,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          accent: accent,
          surfaceColor: surfaceColor,
        );
      case 1:
        return _buildProfileStep(
          isDark: isDark,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          accent: accent,
          surfaceColor: surfaceColor,
        );
      case 2:
      default:
        return _buildConnectStep(
          isDark: isDark,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          accent: accent,
          surfaceColor: surfaceColor,
        );
    }
  }

  // -------------------------------------------------------------
  // STEP 1: NAME ENTRY
  // -------------------------------------------------------------
  Widget _buildNameStep({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required Color surfaceColor,
  }) {
    final connectivity = ref.watch(connectivityProvider);
    final roomState = ref.watch(roomProvider);
    final hasDiscoveredRoom = roomState.discoveredRoom != null;

    return SingleChildScrollView(
      key: const ValueKey<int>(0),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 12),



          // Name Field
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Your Name',
              style: TextStyle(
                fontFamily: AppTypography.fontHeading,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: _nameError != null
                  ? Border.all(color: AppColors.danger, width: 1.5)
                  : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _nameController,
              onChanged: (val) => _saveName(),
              style: TextStyle(
                fontFamily: AppTypography.fontHeading,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Enter your display name',
                hintStyle: TextStyle(
                  fontFamily: AppTypography.fontBody,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: textSecondary,
                ),
                border: InputBorder.none,
                icon: Icon(
                  PhosphorIcons.user(),
                  size: 20,
                  color: textSecondary,
                ),
              ),
            ),
          ),
          if (_nameError != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _nameError!,
                style: const TextStyle(
                  fontFamily: AppTypography.fontBody,
                  fontSize: 12,
                  color: AppColors.danger,
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Wi-Fi Status Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasDiscoveredRoom
                      ? PhosphorIcons.broadcast(PhosphorIconsStyle.fill)
                      : (connectivity.isHotspotHost
                          ? PhosphorIcons.broadcast()
                          : (connectivity.hasWifiOrHotspot
                              ? PhosphorIcons.wifiHigh()
                              : PhosphorIcons.wifiSlash())),
                  size: 16,
                  color: hasDiscoveredRoom
                      ? AppColors.onlineDot
                      : (connectivity.hasWifiOrHotspot
                          ? (connectivity.isHotspotHost ? accent : accent)
                          : textSecondary),
                ),
                const SizedBox(width: 8),
                Text(
                  hasDiscoveredRoom
                      ? 'Active room detected on Wi-Fi'
                      : connectivity.statusDescription,
                  style: TextStyle(
                    fontFamily: AppTypography.fontBody,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),


          const SizedBox(height: 48),

          // Primary Continue Button (Replaces old buttons)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => _goToStep(1),
              icon: const SizedBox.shrink(),
              label: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Continue',
                    style: const TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(PhosphorIcons.arrowRight(), size: 18),
                ],
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 2: PROFILE SELECTION ("HOW WILL YOU USE COPY AND PASTE")
  // -------------------------------------------------------------
  Widget _buildProfileStep({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required Color surfaceColor,
  }) {
    return SingleChildScrollView(
      key: const ValueKey<int>(1),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How will you use copy&paste?',
            style: TextStyle(
              fontFamily: AppTypography.fontHeading,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Select your role for this session to get started.',
            style: TextStyle(
              fontFamily: AppTypography.fontBody,
              fontSize: 14,
              color: textSecondary,
            ),
          ),
          if (_nameController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIcons.userCircle(PhosphorIconsStyle.fill),
                    size: 18,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Signed in as ',
                    style: TextStyle(
                      fontFamily: AppTypography.fontBody,
                      fontSize: 13,
                      color: textSecondary,
                    ),
                  ),
                  Text(
                    _nameController.text.trim(),
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _showEditNameDialog,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        PhosphorIcons.pencilSimple(),
                        size: 12,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),

          // Card 1: AS COPIER
          _buildRoleCard(
            role: UserRole.copier,
            title: 'AS COPIER',
            badge: 'Media Desk / Presentation',
            icon: PhosphorIcons.copy(PhosphorIconsStyle.fill),
            description:
                'The copier does not type notes, they watch the live notes that the Pasters are typing, and then copy the relevant text to be used somewhere else.',
            canHostText: 'Can host the room lobby or join',
            isSelected: _selectedRole == UserRole.copier,
            accent: accent,
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            onTap: () {
              setState(() => _selectedRole = UserRole.copier);
              ref.read(settingsProvider.notifier).setSelectedRole(UserRole.copier);
            },
          ),

          const SizedBox(height: 18),

          // Card 2: AS PASTER
          _buildRoleCard(
            role: UserRole.paster,
            title: 'AS PASTER',
            badge: 'Live Notes Typist',
            icon: PhosphorIcons.deviceMobile(PhosphorIconsStyle.fill),
            description:
                'Pasters write and broadcast notes to the room so the Copier can review them and display them on the church screen.',
            canHostText: 'Join only (Lobby is hosted by Copier)',
            isSelected: _selectedRole == UserRole.paster,
            accent: accent,
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            onTap: () {
              setState(() => _selectedRole = UserRole.paster);
              ref.read(settingsProvider.notifier).setSelectedRole(UserRole.paster);
            },
          ),

          const SizedBox(height: 32),

          // Bottom Buttons
          Row(
            children: [
              if (!_isReturningUser) ...[
                Expanded(
                  flex: 1,
                  child: OutlinedButton(
                    onPressed: () => _goToStep(0),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: surfaceColor, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                flex: _isReturningUser ? 1 : 2,
                child: ElevatedButton.icon(
                  onPressed: () => _goToStep(2),
                  icon: const SizedBox.shrink(),
                  label: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Continue',
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(PhosphorIcons.arrowRight(), size: 18),
                    ],
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildRoleCard({
    required UserRole role,
    required String title,
    required String badge,
    required IconData icon,
    required String description,
    required String canHostText,
    required bool isSelected,
    required Color accent,
    required Color surfaceColor,
    required Color textPrimary,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? accent : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accent
                        : accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 24,
                    color: isSelected ? Colors.white : accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? accent.withValues(alpha: 0.15)
                              : Colors.grey.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontFamily: AppTypography.fontHeading,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? accent : textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Radio indicator
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? accent : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? accent : textSecondary.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              description,
              style: TextStyle(
                fontFamily: AppTypography.fontBody,
                fontSize: 13.5,
                height: 1.45,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  role == UserRole.copier
                      ? PhosphorIcons.checkCircle()
                      : PhosphorIcons.info(),
                  size: 14,
                  color: accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    canHostText,
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 3: LOBBY & CONNECT (HOST OR JOIN)
  // -------------------------------------------------------------
  Widget _buildConnectStep({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required Color surfaceColor,
  }) {
    if (_selectedRole == UserRole.copier) {
      return _buildCopierLobby(
        isDark: isDark,
        textPrimary: textPrimary,
        textSecondary: textSecondary,
        accent: accent,
        surfaceColor: surfaceColor,
      );
    } else {
      return _buildPasterLobby(
        isDark: isDark,
        textPrimary: textPrimary,
        textSecondary: textSecondary,
        accent: accent,
        surfaceColor: surfaceColor,
      );
    }
  }

  // COPIER LOBBY (CAN HOST OR JOIN)
  Widget _buildCopierLobby({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required Color surfaceColor,
  }) {
    final roomState = ref.watch(roomProvider);
    final room = roomState.activeRoom;
    final pin = room?.pin ?? '4829';

    return SingleChildScrollView(
      key: const ValueKey<String>('copier_lobby'),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Segmented Host vs Join for Copier
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _isCopierHosting = true);
                      if (room == null) {
                        ref.read(roomProvider.notifier).createRoom();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _isCopierHosting ? accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Host Room (Lobby)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _isCopierHosting ? Colors.white : textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _isCopierHosting = false);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: !_isCopierHosting ? accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Join Another Room',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: !_isCopierHosting ? Colors.white : textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_isCopierHosting) ...[
            // Host Lobby View
            Text(
              'Your Copier Room is Ready',
              style: TextStyle(
                fontFamily: AppTypography.fontHeading,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pasters enter this 4-digit code to join',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.fontBody,
                fontSize: 13,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 24),

            // Prominent 4-Digit Room PIN Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: accent.withValues(alpha: 0.35),
                  width: 1.5,
                ),
                boxShadow: isDark
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.08),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(PhosphorIcons.hash(PhosphorIconsStyle.bold), size: 14, color: accent),
                      const SizedBox(width: 6),
                      Text(
                        'ROOM PIN',
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.0,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    pin,
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 10,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: pin));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('PIN copied to clipboard'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(PhosphorIcons.copy(), size: 15, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            'Copy PIN',
                            style: TextStyle(
                              fontFamily: AppTypography.fontHeading,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Host Local IP Display
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(PhosphorIcons.broadcast(), size: 13, color: textSecondary),
                        const SizedBox(width: 6),
                        Text(
                          'Host IP: ${roomState.hostIp ?? "Detecting..."}',
                          style: TextStyle(
                            fontFamily: AppTypography.fontBody,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Phone Hotspot Setup Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      PhosphorIcons.broadcast(PhosphorIconsStyle.fill),
                      size: 20,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Phone Hotspot Setup (Recommended)',
                          style: TextStyle(
                            fontFamily: AppTypography.fontHeading,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Turn on Personal Hotspot on this host phone. Pasters connect to your hotspot Wi-Fi and enter the PIN. (Works without internet!)',
                          style: TextStyle(
                            fontFamily: AppTypography.fontBody,
                            fontSize: 12,
                            height: 1.35,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Connected Members Live List
            Builder(
              builder: (ctx) {
                final connectedUsers = ref.watch(usersProvider);
                final hostCount = connectedUsers.where((u) => u.role == UserRole.copier || u.isOwner).length;
                final pasterCount = connectedUsers.where((u) => u.role == UserRole.paster).length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Connected Devices (${hostCount > 0 ? hostCount : 1} Host, $pasterCount Pasters)',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (connectedUsers.isEmpty)
                      _buildSingleMemberTile(
                        name: '${_nameController.text.isNotEmpty ? _nameController.text : "You"} (Host / Copier)',
                        subtitle: 'Media Desk • Ready for incoming notes',
                        badgeText: 'HOSTING',
                        badgeColor: AppColors.onlineDot,
                        accent: accent,
                        surfaceColor: surfaceColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      )
                    else
                      ...connectedUsers.map((user) {
                        final isHost = user.role == UserRole.copier || user.isOwner;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _buildSingleMemberTile(
                            name: '${user.name} ${isHost ? "(Host)" : ""}',
                            subtitle: isHost ? 'Media Desk • Host' : 'Live Typist • Connected via Wi-Fi/Hotspot',
                            badgeText: isHost ? 'HOSTING' : 'PASTER',
                            badgeColor: isHost ? AppColors.onlineDot : accent,
                            accent: accent,
                            surfaceColor: surfaceColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            // Navigation Buttons (Back & Enter Room)
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: OutlinedButton(
                    onPressed: () => _goToStep(1),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: surfaceColor, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const MainShell()),
                        (route) => false,
                      );
                    },
                    icon: Icon(PhosphorIcons.doorOpen(), size: 20),
                    label: const Text(
                      'Enter Room Dashboard',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Copier Join Option
            _buildJoinPinInputView(
              isDark: isDark,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              accent: accent,
              surfaceColor: surfaceColor,
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // PASTER LOBBY (JOIN ONLY - 4-DIGIT PIN)
  Widget _buildPasterLobby({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required Color surfaceColor,
  }) {
    final roomState = ref.watch(roomProvider);
    final hasDiscoveredRoom = roomState.discoveredRoom != null;
    final discoveredPin = roomState.discoveredRoom?.pin ?? '';

    return SingleChildScrollView(
      key: const ValueKey<String>('paster_lobby'),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info Banner explaining Paster can only join
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIcons.info(PhosphorIconsStyle.fill),
                  size: 20,
                  color: Colors.amber.shade700,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pasters Join Rooms Only',
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Hosting is done by the Copier. As a Paster, connect to the Copier’s Phone Hotspot to join.',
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
          const SizedBox(height: 14),

          // Phone Hotspot Connection Notice
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIcons.broadcast(PhosphorIconsStyle.fill),
                    size: 18,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Phone Hotspot Connection (Recommended)',
                        style: TextStyle(
                          fontFamily: AppTypography.fontHeading,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Connect your phone’s Wi-Fi to the Copier’s Personal Hotspot, then enter the 4-digit code below.',
                        style: TextStyle(
                          fontFamily: AppTypography.fontBody,
                          fontSize: 12,
                          height: 1.35,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Active mDNS Room Card if detected
          if (hasDiscoveredRoom) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.onlineDot.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.onlineDot.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.onlineDot.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.wifi_tethering,
                      color: AppColors.onlineDot,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Copier Room Detected!',
                          style: TextStyle(
                            fontFamily: AppTypography.fontHeading,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onlineDot,
                          ),
                        ),
                        Text(
                          'Room PIN: $discoveredPin',
                          style: TextStyle(
                            fontFamily: AppTypography.fontBody,
                            fontSize: 12,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _handlePasterJoin(discoveredPin),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.onlineDot,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Join Now'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
          ],

          // ENTER 4-DIGIT PIN
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(PhosphorIcons.keyboard(), size: 20, color: accent),
                    const SizedBox(width: 8),
                    Text(
                      'Enter 4-Digit Room Code',
                      style: TextStyle(
                        fontFamily: AppTypography.fontHeading,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter the 4-digit code shown on the Copier’s screen',
                  style: TextStyle(
                    fontFamily: AppTypography.fontBody,
                    fontSize: 12,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                // 4-Digit PIN input
                TextField(
                  controller: _pinController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(
                    fontFamily: AppTypography.fontHeading,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 8,
                    color: textPrimary,
                  ),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••',
                    hintStyle: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontSize: 22,
                      letterSpacing: 8,
                      color: textSecondary.withValues(alpha: 0.5),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? Colors.black.withValues(alpha: 0.3)
                        : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: accent.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: accent, width: 2),
                    ),
                  ),
                ),
                if (_joinError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _joinError!,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontBody,
                      fontSize: 12,
                      color: AppColors.danger,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => setState(() => _showManualIpInput = !_showManualIpInput),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _showManualIpInput ? PhosphorIcons.caretUp() : PhosphorIcons.caretDown(),
                        size: 13,
                        color: accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _showManualIpInput ? 'Hide Manual Host IP' : 'Trouble connecting? Enter Host IP',
                        style: TextStyle(
                          fontFamily: AppTypography.fontBody,
                          fontSize: 12,
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showManualIpInput) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _hostIpController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(
                      fontFamily: AppTypography.fontBody,
                      fontSize: 14,
                      color: textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'e.g. 192.168.1.15',
                      hintStyle: TextStyle(
                        fontFamily: AppTypography.fontBody,
                        fontSize: 13,
                        color: textSecondary.withValues(alpha: 0.5),
                      ),
                      labelText: 'Host IP (shown on Copier screen)',
                      labelStyle: TextStyle(
                        fontFamily: AppTypography.fontBody,
                        fontSize: 13,
                        color: textSecondary,
                      ),
                      prefixIcon: Icon(PhosphorIcons.broadcast(), size: 18, color: accent),
                      filled: true,
                      fillColor: isDark
                          ? Colors.black.withValues(alpha: 0.2)
                          : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: accent.withValues(alpha: 0.3),
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => _goToStep(1),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textPrimary,
                            side: BorderSide(
                              color: isDark ? Colors.white24 : Colors.black12,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Back',
                            style: TextStyle(
                              fontFamily: AppTypography.fontHeading,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isJoining
                              ? null
                              : () => _handlePasterJoin(_pinController.text, manualHostIp: _hostIpController.text),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isJoining
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Join Room',
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontHeading,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // Join PIN helper view for Copier wishing to join another room
  Widget _buildJoinPinInputView({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required Color surfaceColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            'Join Another Room',
            style: TextStyle(
              fontFamily: AppTypography.fontHeading,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter the 4-digit PIN provided by the active host',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.fontBody,
              fontSize: 13,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: TextStyle(
              fontFamily: AppTypography.fontHeading,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
              color: textPrimary,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              counterText: '',
              hintText: '••••',
              filled: true,
              fillColor: isDark
                  ? Colors.black.withValues(alpha: 0.3)
                  : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: accent.withValues(alpha: 0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: accent, width: 2),
              ),
            ),
          ),
          if (_joinError != null) ...[
            const SizedBox(height: 8),
            Text(
              _joinError!,
              style: const TextStyle(
                fontFamily: AppTypography.fontBody,
                fontSize: 12,
                color: AppColors.danger,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  onPressed: () => _goToStep(1),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrimary,
                    side: BorderSide(
                      color: isDark ? Colors.white24 : Colors.black12,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Back',
                    style: TextStyle(
                      fontFamily: AppTypography.fontHeading,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isJoining
                      ? null
                      : () => _handlePasterJoin(_pinController.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isJoining
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Join as Copier',
                          style: TextStyle(
                            fontFamily: AppTypography.fontHeading,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSingleMemberTile({
    required String name,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
    required Color accent,
    required Color surfaceColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontFamily: AppTypography.fontHeading,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: AppTypography.fontBody,
                    fontSize: 11,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontFamily: AppTypography.fontHeading,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: badgeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
