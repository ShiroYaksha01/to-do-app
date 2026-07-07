import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../shared/providers/project_provider.dart';
import '../../../../shared/providers/task_provider.dart';
import '../../domain/entities/project.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  final _uuid = const Uuid();

  // Selected preset colors
  final List<String> _colors = [
    '#3B63F7', // Blue
    '#FF9800', // Amber
    '#4CAF50', // Green
    '#F44336', // Red
    '#9C27B0', // Purple
    '#E91E63', // Pink
    '#00BCD4', // Cyan
    '#9E9E9E', // Grey
  ];

  // Selected preset icons
  final List<IconData> _icons = [
    Icons.folder,
    Icons.work,
    Icons.home,
    Icons.shopping_cart,
    Icons.book,
    Icons.fitness_center,
    Icons.code,
    Icons.school,
    Icons.flight,
    Icons.movie,
  ];

  void _showCreateProjectSheet(BuildContext context) {
    String name = '';
    String selectedColor = _colors.first;
    IconData selectedIcon = _icons.first;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Create Project',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Project Name',
                          hintText: 'Enter project name...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a name';
                          }
                          return null;
                        },
                        onChanged: (val) => name = val,
                      ),
                      const SizedBox(height: 16),

                      // Icon Picker
                      Text(
                        'Select Icon',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 50,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _icons.length,
                          itemBuilder: (context, idx) {
                            final icon = _icons[idx];
                            final isSel = selectedIcon == icon;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: ChoiceChip(
                                label: Icon(
                                  icon,
                                  color: isSel
                                      ? Colors.white
                                      : theme.colorScheme.onSurface,
                                  size: 20,
                                ),
                                selected: isSel,
                                selectedColor: theme.colorScheme.primary,
                                onSelected: (_) {
                                  setModalState(() {
                                    selectedIcon = icon;
                                  });
                                },
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Color Picker
                      Text(
                        'Select Color',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 50,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _colors.length,
                          itemBuilder: (context, idx) {
                            final colorHex = _colors[idx];
                            final color = Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
                            final isSel = selectedColor == colorHex;
                            return Padding(
                              padding: const EdgeInsets.only(right: 12.0),
                              child: GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    selectedColor = colorHex;
                                  });
                                },
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: isSel
                                        ? Border.all(
                                            color: theme.colorScheme.onSurface,
                                            width: 3,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Actions
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                final proj = Project(
                                  id: _uuid.v4(),
                                  name: name.trim(),
                                  iconCodePoint: selectedIcon.codePoint,
                                  colorHex: selectedColor,
                                );
                                ref.read(projectListProvider.notifier).addProject(proj);
                                Navigator.of(context).pop();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Create'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectsAsync = ref.watch(projectListProvider);
    final tasksAsync = ref.watch(taskListProvider);

    return Scaffold(
      body: projectsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (projects) {
          return tasksAsync.maybeWhen(
            data: (tasks) {
              return GridView.builder(
                padding: const EdgeInsets.all(16.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                ),
                itemCount: projects.length + 1, // +1 for "Add Project" card
                itemBuilder: (context, index) {
                  if (index == projects.length) {
                    return _buildAddProjectCard(context, theme);
                  }

                  final proj = projects[index];
                  // Calculate active task count
                  final activeTasksCount = tasks.where((t) {
                    final isMatched = proj.id == 'inbox'
                        ? (t.projectId == null || t.projectId == 'inbox')
                        : t.projectId == proj.id;
                    return isMatched && !t.isCompleted;
                  }).length;

                  return _buildProjectCard(context, theme, proj, activeTasksCount);
                },
              );
            },
            orElse: () => const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }

  Widget _buildProjectCard(
      BuildContext context, ThemeData theme, Project proj, int activeTasksCount) {
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      elevation: 0,
      color: proj.color.withOpacity(isDark ? 0.12 : 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: proj.color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => context.push('/project-tasks/${proj.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: proj.color.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      proj.icon,
                      color: proj.color,
                      size: 20,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: proj.color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$activeTasksCount active',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    proj.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddProjectCard(BuildContext context, ThemeData theme) {
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceVariant.withOpacity(0.2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => _showCreateProjectSheet(context),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_circle_outline,
              color: theme.colorScheme.primary,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              'Add Project',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
