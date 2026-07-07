import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/providers/label_provider.dart';
import '../../../../shared/providers/task_provider.dart';
import '../../../task/presentation/widgets/task_card.dart';
import '../../domain/entities/label.dart';

class LabelDetailScreen extends ConsumerWidget {
  final String labelId;

  const LabelDetailScreen({
    super.key,
    required this.labelId,
  });

  void _showRenameLabelDialog(BuildContext context, WidgetRef ref, Label label) {
    final controller = TextEditingController(text: label.name);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Label'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Label Name',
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
                final updated = label.copyWith(name: controller.text.trim());
                ref.read(labelListProvider.notifier).updateLabel(updated);
                Navigator.of(context).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteLabelDialog(BuildContext context, WidgetRef ref, Label label) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Label'),
        content: const Text(
          'Are you sure you want to delete this label? Tasks associated with this label will lose this association, but won\'t be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(labelListProvider.notifier).deleteLabel(label.id);
              Navigator.of(context).pop(); // Close dialog
              context.pop(); // Pop back to previous screen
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
    final labelsAsync = ref.watch(labelListProvider);
    final tasksAsync = ref.watch(taskListProvider);

    return labelsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (labels) {
        // Find the current label
        final label = labels.firstWhere(
          (l) => l.id == labelId,
          orElse: () => Label(
            id: labelId,
            name: 'Label',
            colorHex: '#9E9E9E',
          ),
        );

        return Scaffold(
          appBar: AppBar(
            backgroundColor: label.color,
            foregroundColor: Colors.white,
            title: Row(
              children: [
                const Icon(Icons.label, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(label.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Rename Label',
                onPressed: () => _showRenameLabelDialog(context, ref, label),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                tooltip: 'Delete Label',
                onPressed: () => _showDeleteLabelDialog(context, ref, label),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: tasksAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (tasks) {
              final labelTasks = tasks.where((t) => t.labelIds.contains(label.id)).toList();

              if (labelTasks.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.label_outline,
                        size: 64,
                        color: label.color.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No tasks with this label yet',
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
                itemCount: labelTasks.length,
                itemBuilder: (context, index) {
                  return TaskCard(task: labelTasks[index]);
                },
              );
            },
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => context.push('/task-detail/new?labelId=${label.id}'),
            icon: const Icon(Icons.add),
            label: const Text('Add Task'),
            backgroundColor: label.color,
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
