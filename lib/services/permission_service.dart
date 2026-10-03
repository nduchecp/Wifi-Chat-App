import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized service for managing app runtime network permissions on Android and iOS.
/// Handles requesting local network / nearby Wi-Fi device permissions on first launch.
class PermissionService {
  static final PermissionService instance = PermissionService._internal();
  PermissionService._internal();

  static const String _firstTimePermissionKey = 'has_requested_initial_permissions_v1';

  /// Check if initial permissions were requested on first launch; if not, request them now.
  Future<void> requestInitialPermissionsIfNeeded() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final hasRequested = prefs.getBool(_firstTimePermissionKey) ?? false;
      if (!hasRequested) {
        debugPrint('[PermissionService] First launch detected: requesting initial permissions');
        await requestAllInitialPermissions();
        await prefs.setBool(_firstTimePermissionKey, true);
      }
    } catch (e) {
      debugPrint('[PermissionService] Error requesting initial permissions: $e');
    }
  }

  /// Request all core permissions needed by copy&paste on first launch
  Future<Map<Permission, PermissionStatus>> requestAllInitialPermissions() async {
    final permissions = <Permission>[
      if (Platform.isAndroid) ...[
        Permission.nearbyWifiDevices,
        Permission.locationWhenInUse,
      ],
    ];

    try {
      final statuses = await permissions.request();
      debugPrint('[PermissionService] Initial permission request results: $statuses');
      return statuses;
    } catch (e) {
      debugPrint('[PermissionService] Failed to request permissions: $e');
      return {};
    }
  }
}

