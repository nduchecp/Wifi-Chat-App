import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models.dart';
import '../data/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SharedPrefsSettingsRepository();
});

class SettingsNotifier extends StateNotifier<SettingsState> {
  final SettingsRepository _repo;

  SettingsNotifier(this._repo, [SettingsState? initialState])
      : super(initialState ?? const SettingsState()) {
    if (initialState == null) {
      load();
    }
  }

  Future<void> load() async {
    final settings = await _repo.loadSettings();
    state = settings;
  }

  Future<void> setDisplayName(String name) async {
    await _repo.saveDisplayName(name);
    state = state.copyWith(displayName: name);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _repo.saveThemeMode(mode);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setAutoSaveFiles(bool autoSave) async {
    await _repo.saveAutoSaveFiles(autoSave);
    state = state.copyWith(autoSaveFiles: autoSave);
  }

  Future<void> setSelectedRole(UserRole role) async {
    await _repo.saveSelectedRole(role);
    state = state.copyWith(selectedRole: role);
  }
}


final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final repo = ref.watch(settingsRepositoryProvider);
  return SettingsNotifier(repo);
});
