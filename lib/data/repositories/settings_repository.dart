import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

class SettingsState {
  final String displayName;
  final ThemeMode themeMode;
  final bool autoSaveFiles;
  final UserRole selectedRole;

  const SettingsState({
    this.displayName = '',
    this.themeMode = ThemeMode.system,
    this.autoSaveFiles = true,
    this.selectedRole = UserRole.copier,
  });

  SettingsState copyWith({
    String? displayName,
    ThemeMode? themeMode,
    bool? autoSaveFiles,
    UserRole? selectedRole,
  }) {
    return SettingsState(
      displayName: displayName ?? this.displayName,
      themeMode: themeMode ?? this.themeMode,
      autoSaveFiles: autoSaveFiles ?? this.autoSaveFiles,
      selectedRole: selectedRole ?? this.selectedRole,
    );
  }
}

abstract class SettingsRepository {
  Future<SettingsState> loadSettings();
  Future<void> saveDisplayName(String name);
  Future<void> saveThemeMode(ThemeMode mode);
  Future<void> saveAutoSaveFiles(bool autoSave);
  Future<void> saveSelectedRole(UserRole role);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  static const String _keyDisplayName = 'user_display_name';
  static const String _keyThemeMode = 'app_theme_mode';
  static const String _keyAutoSaveFiles = 'auto_save_files';
  static const String _keySelectedRole = 'selected_user_role';

  final SharedPreferences? _prefs;

  SharedPrefsSettingsRepository([this._prefs]);

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  @override
  Future<SettingsState> loadSettings() async {
    try {
      final prefs = await _getPrefs();
      final displayName = prefs.getString(_keyDisplayName) ?? '';
      final themeStr = prefs.getString(_keyThemeMode);
      final autoSave = prefs.getBool(_keyAutoSaveFiles) ?? true;
      final roleStr = prefs.getString(_keySelectedRole);

      ThemeMode themeMode = ThemeMode.system;
      if (themeStr == 'light') themeMode = ThemeMode.light;
      if (themeStr == 'dark') themeMode = ThemeMode.dark;

      UserRole role = UserRole.copier;
      if (roleStr == 'paster') {
        role = UserRole.paster;
      }

      return SettingsState(
        displayName: displayName,
        themeMode: themeMode,
        autoSaveFiles: autoSave,
        selectedRole: role,
      );
    } catch (_) {
      return const SettingsState();
    }
  }

  @override
  Future<void> saveDisplayName(String name) async {
    final prefs = await _getPrefs();
    await prefs.setString(_keyDisplayName, name);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _getPrefs();
    await prefs.setString(_keyThemeMode, mode.name);
  }

  @override
  Future<void> saveAutoSaveFiles(bool autoSave) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyAutoSaveFiles, autoSave);
  }

  @override
  Future<void> saveSelectedRole(UserRole role) async {
    final prefs = await _getPrefs();
    await prefs.setString(_keySelectedRole, role.name);
  }
}

class InMemorySettingsRepository implements SettingsRepository {
  SettingsState _state = const SettingsState();

  @override
  Future<SettingsState> loadSettings() async {
    return _state;
  }

  @override
  Future<void> saveDisplayName(String name) async {
    _state = _state.copyWith(displayName: name);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _state = _state.copyWith(themeMode: mode);
  }

  @override
  Future<void> saveAutoSaveFiles(bool autoSave) async {
    _state = _state.copyWith(autoSaveFiles: autoSave);
  }

  @override
  Future<void> saveSelectedRole(UserRole role) async {
    _state = _state.copyWith(selectedRole: role);
  }
}

