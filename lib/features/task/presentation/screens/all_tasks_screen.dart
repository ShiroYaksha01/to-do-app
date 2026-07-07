import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/filter_provider.dart';
import '../../../../shared/providers/project_provider.dart';
import '../../domain/entities/task.dart';
import '../widgets/task_card.dart';

class AllTasksScreen extends ConsumerWidget {
  const AllTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filter = ref.watch(filterProvider);
    final filteredTasks = ref.watch(filteredTasksProvider);
    final projectsAsync = ref.watch(projectListProvider);

    return Column(
      children: [
        // 1. Filter and Sort Header Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Group by Project Toggle
              IconButton.filledTonal(
                icon: Icon(
                  filter.isGroupedByProject ? Icons.grid_view : Icons.view_headline,
                  size: 20,
                ),
                tooltip: filter.isGroupedByProject ? 'View Flat List' : 'Group by Project',
                isSelected: filter.isGroupedByProject,
                onPressed: () {
                  ref.read(filterProvider.notifier).toggleGroupedByProject();
                },
              ),

              // Status Quick Filter Chips
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Row(
                    children: [
                      _buildStatusChip(ref, 'All', 'all', filter.status == 'all'),
                      _buildStatusChip(ref, 'Active', 'active', filter.status == 'active'),
                      _buildStatusChip(ref, 'Done', 'completed', filter.status == 'completed'),
                      _buildStatusChip(ref, 'Overdue', 'overdue', filter.status == 'overdue'),
                    ],
                  ),
                ),
              ),

              // Sort Menu Dropdown
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                tooltip: 'Sort tasks',
                onSelected: (value) {
                  ref.read(filterProvider.notifier).setSortBy(value);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'due_date',
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16),
                        SizedBox(width: 8),
                        Text('Sort by Due Date'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'priority',
                    child: Row(
                      children: [
                        Icon(Icons.flag_outlined, size: 16),
                        SizedBox(width: 8),
                        Text('Sort by Priority'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'created_at',
                    child: Row(
                      children: [
                        Icon(Icons.date_range, size: 16),
                        SizedBox(width: 8),
                        Text('Sort by Creation'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'title',
                    child: Row(
                      children: [
                        Icon(Icons.title, size: 16),
                        SizedBox(width: 8),
                        Text('Sort by Name'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // 2. Task List Body
        Expanded(
          child: filteredTasks.isEmpty
              ? _buildEmptyState(theme, filter.status)
              : filter.isGroupedByProject
                  ? projectsAsync.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, stack) => Center(child: Text('Error: $err')),
                      data: (projects) {
                        // Group tasks by project
                        final Map<String, List<Task>> grouped = {};
                        for (final task in filteredTasks) {
                          final pId = task.projectId ?? 'inbox';
                          grouped.putIfAbsent(pId, () => []).add(task);
                        }

                        // Order groups by project presence
                        final List<Widget> listItems = [];
                        for (final proj in projects) {
                          final projTasks = grouped[proj.id];
                          if (projTasks == null || projTasks.isEmpty) continue;

                          listItems.add(
                            _buildProjectHeader(theme, proj.name, proj.color, proj.icon),
                          );
                          listItems.addAll(
                            projTasks.map((task) => TaskCard(task: task)),
                          );
                        }

                        // Add a group for remaining uncategorized tasks in case 'inbox' wasn't matched
                        final remainingInbox = grouped['inbox'];
                        if (remainingInbox != null &&
                            remainingInbox.isNotEmpty &&
                            !projects.any((p) => p.id == 'inbox')) {
                          listItems.add(
                            _buildProjectHeader(theme, 'Inbox', theme.colorScheme.primary, Icons.inbox),
                          );
                          listItems.addAll(
                            remainingInbox.map((task) => TaskCard(task: task)),
                          );
                        }

                        return ListView(
                          padding: const EdgeInsets.only(bottom: 80), // padding for FAB
                          children: listItems,
                        );
                      },
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: filteredTasks.length,
                      itemBuilder: (context, index) {
                        return TaskCard(task: filteredTasks[index]);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(WidgetRef ref, String label, String statusKey, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        onSelected: (selected) {
          if (selected) {
            ref.read(filterProvider.notifier).setStatus(statusKey);
          }
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }

  Widget _buildProjectHeader(ThemeData theme, String name, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, top: 20.0, bottom: 8.0, right: 16.0),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            name,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Divider(
              color: color.withOpacity(0.3),
              thickness: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, String status) {
    String message = 'No tasks found';
    IconData icon = Icons.task_outlined;
    Color color = theme.colorScheme.primary;

    switch (status) {
      case 'active':
        message = 'No active tasks. Good job!';
        icon = Icons.done_all;
        color = const Color(0xFF4CAF50);
        break;
      case 'completed':
        message = 'No completed tasks yet.';
        icon = Icons.check_circle_outline;
        break;
      case 'overdue':
        message = 'Great! No overdue tasks.';
        icon = Icons.verified_user_outlined;
        color = const Color(0xFF4CAF50);
        break;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 72,
            color: color.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
}
