import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/settings_provider.dart';
import '../../../../shared/providers/task_provider.dart';
import '../../../../shared/services/backup_service.dart';
import '../../../../shared/services/settings_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _selectTime(BuildContext context, WidgetRef ref, AppSettings settings, int pendingCount) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: settings.dailySummaryTime,
    );
    if (picked != null && picked != settings.dailySummaryTime) {
      ref.read(settingsProvider.notifier).updateDailySummaryTime(picked, pendingCount);
    }
  }

  void _showImportDialog(BuildContext context, WidgetRef ref) {
    final textController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Backup'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Paste the JSON content of your backup file below to restore your projects, labels, and tasks.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: textController,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: '{"version": 1, ...}',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.all(10),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please paste the backup JSON';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final success = await BackupService.instance.importBackup(textController.text.trim());
                if (success) {
                  // Reload tasks and projects
                  ref.read(taskListProvider.notifier).loadTasks();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Backup restored successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid backup JSON format.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                Navigator.of(context).pop();
              }
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final tasksAsync = ref.watch(taskListProvider);
    
    // Count active tasks for the daily summary payload
    final pendingCount = tasksAsync.maybeWhen(
      data: (tasks) => tasks.where((t) => !t.isCompleted).length,
      orElse: () => 0,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Section 1: Appearance
          _buildSectionHeader(theme, 'Appearance'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.palette),
                    title: const Text('Theme Mode'),
                    subtitle: Text(settings.themeMode.name.toUpperCase()),
                    trailing: DropdownButton<ThemeMode>(
                      value: settings.themeMode,
                      underline: const SizedBox(),
                      onChanged: (ThemeMode? value) {
                        if (value != null) {
                          ref.read(settingsProvider.notifier).updateThemeMode(value);
                        }
                      },
                      items: ThemeMode.values.map((mode) {
                        return DropdownMenuItem<ThemeMode>(
                          value: mode,
                          child: Text(mode.name.toUpperCase()),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Section 2: Task Behavior
          _buildSectionHeader(theme, 'Task Behavior'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.sort),
                    title: const Text('Default Sort Column'),
                    subtitle: Text(settings.defaultSortBy.replaceAll('_', ' ').toUpperCase()),
                    trailing: DropdownButton<String>(
                      value: settings.defaultSortBy,
                      underline: const SizedBox(),
                      onChanged: (String? value) {
                        if (value != null) {
                          ref.read(settingsProvider.notifier).updateDefaultSortBy(value);
                        }
                      },
                      items: const [
                        DropdownMenuItem(value: 'due_date', child: Text('DUE DATE')),
                        DropdownMenuItem(value: 'priority', child: Text('PRIORITY')),
                        DropdownMenuItem(value: 'created_at', child: Text('CREATION DATE')),
                        DropdownMenuItem(value: 'title', child: Text('TITLE')),
                      ],
                    ),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  SwitchListTile(
                    secondary: const Icon(Icons.checklist),
                    title: const Text('Show Completed Tasks'),
                    subtitle: const Text('Keep completed items in the list view'),
                    value: settings.showCompletedTasks,
                    onChanged: (val) {
                      ref.read(settingsProvider.notifier).toggleShowCompletedTasks(val);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Section 3: Daily Summary Notification
          _buildSectionHeader(theme, 'Reminders & Notifications'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Daily Summary'),
                    subtitle: const Text('Receive a daily overview of active tasks'),
                    value: settings.dailySummaryEnabled,
                    onChanged: (val) {
                      ref.read(settingsProvider.notifier).toggleDailySummary(val, pendingCount);
                    },
                  ),
                  if (settings.dailySummaryEnabled) ...[
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.alarm),
                      title: const Text('Daily Summary Time'),
                      subtitle: Text(settings.dailySummaryTime.format(context)),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_calendar),
                        onPressed: () => _selectTime(context, ref, settings, pendingCount),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Section 4: Data Portability
          _buildSectionHeader(theme, 'Data Portability'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.share),
                    title: const Text('Export Backup'),
                    subtitle: const Text('Export tasks and categories as a JSON file'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await BackupService.instance.exportBackup();
                    },
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: const Text('Restore Backup'),
                    subtitle: const Text('Restore database from pasted JSON text'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showImportDialog(context, ref),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Footer version info
          Center(
            child: Text(
              'MaxVP ToDo • Version 1.0.0\nOffline-first • Secure & Private',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
