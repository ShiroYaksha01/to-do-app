import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/providers/project_provider.dart';
import '../../../../shared/providers/task_provider.dart';
import '../../../task/presentation/widgets/task_card.dart';
import '../../domain/entities/project.dart';

class ProjectTasksScreen extends ConsumerWidget {
  final String projectId;

  const ProjectTasksScreen({
    super.key,
    required this.projectId,
  });

  void _showRenameProjectDialog(BuildContext context, WidgetRef ref, Project project) {
    final controller = TextEditingController(text: project.name);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Project'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Project Name',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a name';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final updated = project.copyWith(name: controller.text.trim());
                ref.read(projectListProvider.notifier).updateProject(updated);
                Navigator.of(context).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteProjectDialog(BuildContext context, WidgetRef ref, Project project) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Project'),
        content: const Text(
          'Are you sure you want to delete this project? All tasks inside will be moved to the Inbox.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(projectListProvider.notifier).deleteProject(project.id);
              Navigator.of(context).pop(); // Close dialog
              context.pop(); // Pop back to projects list
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final projectsAsync = ref.watch(projectListProvider);
    final tasksAsync = ref.watch(taskListProvider);

    return projectsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (projects) {
        // Find the current project
        final project = projects.firstWhere(
          (p) => p.id == projectId,
          orElse: () => Project(
            id: 'inbox',
            name: 'Inbox',
            iconCodePoint: Icons.inbox.codePoint,
            colorHex: '#3B63F7',
          ),
        );

        final isInbox = project.id == 'inbox';

        return Scaffold(
          appBar: AppBar(
            backgroundColor: project.color,
            foregroundColor: Colors.white,
            title: Row(
              children: [
                Icon(project.icon, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(project.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              if (!isInbox) ...[
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Rename Project',
                  onPressed: () => _showRenameProjectDialog(context, ref, project),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Delete Project',
                  onPressed: () => _showDeleteProjectDialog(context, ref, project),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
          body: tasksAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (tasks) {
              final projectTasks = tasks.where((t) {
                if (project.id == 'inbox') {
                  return t.projectId == null || t.projectId == 'inbox';
                }
                return t.projectId == project.id;
              }).toList();

              if (projectTasks.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        project.icon,
                        size: 64,
                        color: project.color.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No tasks in this project yet',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: projectTasks.length,
                itemBuilder: (context, index) {
                  return TaskCard(task: projectTasks[index]);
                },
              );
            },
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => context.push('/task-detail/new?projectId=${project.id}'),
            icon: const Icon(Icons.add),
            label: const Text('Add Task'),
            backgroundColor: project.color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        );
      },
    );
  }
}
