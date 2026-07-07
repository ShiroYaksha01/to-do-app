import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

class SettingsNotifier extends StateNotifier<AppSettings> {
  final SettingsService _service = SettingsService.instance;
  final NotificationService _notificationService = NotificationService.instance;

  SettingsNotifier() : super(const AppSettings()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _service.loadSettings();
    state = settings;
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _service.saveSettings(state);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingCompleted: true);
    await _service.saveSettings(state);
  }

  Future<void> updateDefaultSortBy(String sortBy) async {
    state = state.copyWith(defaultSortBy: sortBy);
    await _service.saveSettings(state);
  }

  Future<void> toggleShowCompletedTasks(bool show) async {
    state = state.copyWith(showCompletedTasks: show);
    await _service.saveSettings(state);
  }

  Future<void> toggleDailySummary(bool enabled, int pendingTasksCount) async {
    state = state.copyWith(dailySummaryEnabled: enabled);
    await _service.saveSettings(state);

    if (enabled) {
      await _notificationService.scheduleDailySummary(
        hour: state.dailySummaryTime.hour,
        minute: state.dailySummaryTime.minute,
        pendingTasksCount: pendingTasksCount,
      );
    } else {
      await _notificationService.cancelDailySummary();
    }
  }

  Future<void> updateDailySummaryTime(TimeOfDay time, int pendingTasksCount) async {
    state = state.copyWith(dailySummaryTime: time);
    await _service.saveSettings(state);

    if (state.dailySummaryEnabled) {
      await _notificationService.scheduleDailySummary(
        hour: time.hour,
        minute: time.minute,
        pendingTasksCount: pendingTasksCount,
      );
    }
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier();
});
