import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class AppSettings {
  final ThemeMode themeMode;
  final bool dailySummaryEnabled;
  final TimeOfDay dailySummaryTime;
  final String defaultSortBy; // 'due_date', 'priority', 'creation_date', 'title'
  final bool showCompletedTasks;
  final bool onboardingCompleted;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.dailySummaryEnabled = false,
    this.dailySummaryTime = const TimeOfDay(hour: 8, minute: 0),
    this.defaultSortBy = 'due_date',
    this.showCompletedTasks = true,
    this.onboardingCompleted = false,
  });

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == map['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      dailySummaryEnabled: map['dailySummaryEnabled'] as bool? ?? false,
      dailySummaryTime: TimeOfDay(
        hour: map['dailySummaryHour'] as int? ?? 8,
        minute: map['dailySummaryMinute'] as int? ?? 0,
      ),
      defaultSortBy: map['defaultSortBy'] as String? ?? 'due_date',
      showCompletedTasks: map['showCompletedTasks'] as bool? ?? true,
      onboardingCompleted: map['onboardingCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'themeMode': themeMode.name,
      'dailySummaryEnabled': dailySummaryEnabled,
      'dailySummaryHour': dailySummaryTime.hour,
      'dailySummaryMinute': dailySummaryTime.minute,
      'defaultSortBy': defaultSortBy,
      'showCompletedTasks': showCompletedTasks,
      'onboardingCompleted': onboardingCompleted,
    };
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? dailySummaryEnabled,
    TimeOfDay? dailySummaryTime,
    String? defaultSortBy,
    bool? showCompletedTasks,
    bool? onboardingCompleted,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      dailySummaryEnabled: dailySummaryEnabled ?? this.dailySummaryEnabled,
      dailySummaryTime: dailySummaryTime ?? this.dailySummaryTime,
      defaultSortBy: defaultSortBy ?? this.defaultSortBy,
      showCompletedTasks: showCompletedTasks ?? this.showCompletedTasks,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

class SettingsService {
  static final SettingsService instance = SettingsService._internal();
  SettingsService._internal();

  Future<File> get _settingsFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/settings.json');
  }

  Future<AppSettings> loadSettings() async {
    try {
      final file = await _settingsFile;
      if (await file.exists()) {
        final content = await file.readAsString();
        final map = json.decode(content) as Map<String, dynamic>;
        return AppSettings.fromMap(map);
      }
    } catch (e) {
      // Fallback to default settings on error
    }
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) async {
    try {
      final file = await _settingsFile;
      await file.writeAsString(json.encode(settings.toMap()));
    } catch (e) {
      // Ignore write errors
    }
  }
}
