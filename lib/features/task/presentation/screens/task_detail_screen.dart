import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../../shared/providers/label_provider.dart';
import '../../../../shared/providers/project_provider.dart';
import '../../../../shared/providers/task_provider.dart';
import '../../domain/entities/recurrence.dart';
import '../../domain/entities/subtask.dart';
import '../../domain/entities/task.dart';
import '../../../label/domain/entities/label.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  final String taskId;
  final String? initialProjectId;
  final String? initialLabelId;

  const TaskDetailScreen({
    super.key,
    required this.taskId,
    this.initialProjectId,
    this.initialLabelId,
  });

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid();

  // Form Fields
  late String _title = '';
  late String _description = '';
  DateTime? _dueDate;
  Priority _priority = Priority.medium;
  String? _projectId;
  List<String> _labelIds = [];
  List<Subtask> _subtasks = [];
  List<DateTime> _reminders = [];
  
  // Recurrence state
  bool _isRecurring = false;
  RecurrenceFrequency _recurrenceFrequency = RecurrenceFrequency.daily;
  int _recurrenceInterval = 1;

  // Controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _newSubtaskController = TextEditingController();

  bool _isInitialized = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _newSubtaskController.dispose();
    super.dispose();
  }

  void _initializeData(Task? task) {
    if (_isInitialized) return;
    _isInitialized = true;

    if (task != null) {
      // Editing Mode
      _title = task.title;
      _description = task.description ?? '';
      _dueDate = task.dueDate;
      _priority = task.priority;
      _projectId = task.projectId ?? 'inbox';
      _labelIds = List<String>.from(task.labelIds);
      _subtasks = List<Subtask>.from(task.subtasks);
      _reminders = List<DateTime>.from(task.reminders);

      if (task.recurrence != null) {
        _isRecurring = true;
        _recurrenceFrequency = task.recurrence!.frequency;
        _recurrenceInterval = task.recurrence!.interval;
      }
    } else {
      // Creation Mode
      _projectId = widget.initialProjectId ?? 'inbox';
      if (widget.initialLabelId != null) {
        _labelIds = [widget.initialLabelId!];
      }
    }

    _titleController.text = _title;
    _descController.text = _description;
  }

  // Pick Date & Time
  Future<void> _pickDueDateTime() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );

    if (pickedDate == null) return;

    if (!mounted) return;
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate ?? DateTime.now()),
    );

    setState(() {
      if (pickedTime != null) {
        _dueDate = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
      } else {
        _dueDate = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
        );
      }
    });
  }

  // Add Reminder
  Future<void> _addReminder() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate == null) return;

    if (!mounted) return;
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );

    if (pickedTime == null) return;

    final reminder = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (reminder.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot schedule a reminder in the past.')),
      );
      return;
    }

    setState(() {
      _reminders.add(reminder);
      _reminders.sort();
    });
  }

  // Add subtask
  void _addSubtask() {
    final title = _newSubtaskController.text.trim();
    if (title.isEmpty) return;

    setState(() {
      _subtasks.add(
        Subtask(
          id: _uuid.v4(),
          title: title,
          isCompleted: false,
        ),
      );
      _newSubtaskController.clear();
    });
  }

  // Manage custom label picker and creator dialog
  void _showLabelSelector(BuildContext context) {
    final labelsAsync = ref.read(labelListProvider);
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return labelsAsync.maybeWhen(
              data: (labels) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                    top: 20,
                    left: 20,
                    right: 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Assign Labels',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('New Label'),
                            onPressed: () => _showCreateLabelDialog(context, setSheetState),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      labels.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 20.0),
                                child: Text('No labels created yet.'),
                              ),
                            )
                          : Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: labels.map((lbl) {
                                final isSelected = _labelIds.contains(lbl.id);
                                return FilterChip(
                                  label: Text(lbl.name),
                                  selected: isSelected,
                                  selectedColor: lbl.color.withOpacity(0.12),
                                  checkmarkColor: lbl.color,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  side: BorderSide(
                                    color: isSelected ? lbl.color : theme.colorScheme.outline.withOpacity(0.3),
                                  ),
                                  onSelected: (selected) {
                                    setState(() {
                                      if (selected) {
                                        _labelIds.add(lbl.id);
                                      } else {
                                        _labelIds.remove(lbl.id);
                                      }
                                    });
                                    setSheetState(() {});
                                  },
                                );
                              }).toList(),
                            ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                );
              },
              orElse: () => const Center(child: CircularProgressIndicator()),
            );
          },
        );
      },
    );
  }

  void _showCreateLabelDialog(BuildContext context, StateSetter setSheetState) {
    String labelName = '';
    String labelColor = '#4CAF50';
    final formKey = GlobalKey<FormState>();
    final List<String> presetColors = [
      '#F44336', '#E91E63', '#9C27B0', '#2196F3',
      '#00BCD4', '#4CAF50', '#FF9800', '#9E9E9E'
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Label'),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Label Name'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter label name' : null,
                  onChanged: (val) => labelName = val,
                ),
                const SizedBox(height: 16),
                const Text('Choose Label Color', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: presetColors.map((colorHex) {
                    final color = Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
                    final isSelected = labelColor == colorHex;
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() => labelColor = colorHex);
                      },
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected ? Border.all(color: Colors.black, width: 2) : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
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
                final newLabel = Label(
                  id: _uuid.v4(),
                  name: labelName.trim(),
                  colorHex: labelColor,
                );
                ref.read(labelListProvider.notifier).addLabel(newLabel);
                setState(() {
                  _labelIds.add(newLabel.id);
                });
                setSheetState(() {});
                Navigator.of(context).pop();
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final description = _descController.text.trim();
    
    final recurrence = _isRecurring
        ? Recurrence(frequency: _recurrenceFrequency, interval: _recurrenceInterval)
        : null;

    final isNew = widget.taskId == 'new';

    final task = Task(
      id: isNew ? _uuid.v4() : widget.taskId,
      title: title,
      description: description,
      dueDate: _dueDate,
      priority: _priority,
      projectId: _projectId == 'inbox' ? null : _projectId,
      labelIds: _labelIds,
      subtasks: _subtasks,
      reminders: _reminders,
      isCompleted: isNew ? false : (ref.read(taskListProvider).value?.firstWhere((t) => t.id == widget.taskId).isCompleted ?? false),
      createdAt: isNew ? DateTime.now() : (ref.read(taskListProvider).value?.firstWhere((t) => t.id == widget.taskId).createdAt ?? DateTime.now()),
      recurrence: recurrence,
    );

    if (isNew) {
      await ref.read(taskListProvider.notifier).addTask(task);
    } else {
      await ref.read(taskListProvider.notifier).updateTask(task);
    }

    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectsAsync = ref.watch(projectListProvider);
    final labelsAsync = ref.watch(labelListProvider);

    // If editing, find original task
    Task? originalTask;
    if (widget.taskId != 'new') {
      final tasks = ref.read(taskListProvider).value ?? [];
      originalTask = tasks.firstWhere((t) => t.id == widget.taskId, orElse: () => null as dynamic);
    }

    _initializeData(originalTask);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.taskId == 'new' ? 'Create Task' : 'Edit Task', style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Save task',
            onPressed: _saveTask,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // 1. Task Title & Description Input
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'Enter task title...',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              validator: (value) => value == null || value.trim().isEmpty ? 'Title is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Add description or notes here...',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
            ),
            const SizedBox(height: 20),

            // 2. Project Selector
            projectsAsync.maybeWhen(
              data: (projects) => DropdownButtonFormField<String>(
                value: _projectId,
                decoration: const InputDecoration(
                  labelText: 'Project',
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                ),
                items: projects.map((p) {
                  return DropdownMenuItem<String>(
                    value: p.id,
                    child: Row(
                      children: [
                        Icon(p.icon, color: p.color, size: 18),
                        const SizedBox(width: 8),
                        Text(p.name),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _projectId = val),
              ),
              orElse: () => const SizedBox(),
            ),
            const SizedBox(height: 20),

            // 3. Priority Selector
            const Text('Priority Level', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: Priority.values.map((p) {
                final isSelected = _priority == p;
                return ChoiceChip(
                  label: Text(p.displayName),
                  selected: isSelected,
                  selectedColor: p.color.withOpacity(0.12),
                  labelStyle: TextStyle(
                    color: isSelected ? p.color : theme.colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  side: BorderSide(
                    color: isSelected ? p.color : theme.colorScheme.outline.withOpacity(0.3),
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _priority = p);
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // 4. Due Date & Time Picker
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
              ),
              leading: const Icon(Icons.calendar_today),
              title: const Text('Due Date & Time'),
              subtitle: Text(
                _dueDate == null
                    ? 'No due date set'
                    : DateFormat('EEEE, MMM d, yyyy • h:mm a').format(_dueDate!),
              ),
              trailing: _dueDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _dueDate = null),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: _pickDueDateTime,
            ),
            const SizedBox(height: 20),

            // 5. Labels multi-selector
            labelsAsync.maybeWhen(
              data: (labels) {
                final assignedLabels = labels.where((lbl) => _labelIds.contains(lbl.id)).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Labels / Tags', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...assignedLabels.map((lbl) => Chip(
                              label: Text(lbl.name),
                              backgroundColor: lbl.color.withOpacity(0.1),
                              side: BorderSide(color: lbl.color, width: 0.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            )),
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: const Text('Add Labels'),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          onPressed: () => _showLabelSelector(context),
                        ),
                      ],
                    ),
                  ],
                );
              },
              orElse: () => const SizedBox(),
            ),
            const SizedBox(height: 20),

            // 6. Recurrence options
            SwitchListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
              ),
              secondary: const Icon(Icons.replay),
              title: const Text('Recurring Task'),
              subtitle: const Text('Repeat this task automatically'),
              value: _isRecurring,
              onChanged: (val) => setState(() => _isRecurring = val),
            ),
            if (_isRecurring) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<RecurrenceFrequency>(
                      value: _recurrenceFrequency,
                      decoration: const InputDecoration(labelText: 'Repeat Interval'),
                      items: RecurrenceFrequency.values.map((f) {
                        return DropdownMenuItem(value: f, child: Text(f.name.toUpperCase()));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _recurrenceFrequency = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      initialValue: _recurrenceInterval.toString(),
                      decoration: const InputDecoration(labelText: 'Every (Interval)'),
                      keyboardType: TextInputType.number,
                      onChanged: (val) {
                        final parsed = int.tryParse(val) ?? 1;
                        setState(() => _recurrenceInterval = parsed);
                      },
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),

            // 7. Reminders List
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Reminders (Push Notifications)', style: TextStyle(fontWeight: FontWeight.bold)),
                        TextButton.icon(
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add'),
                          onPressed: _addReminder,
                        ),
                      ],
                    ),
                    if (_reminders.isEmpty)
                      const Text('No reminders set.', style: TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _reminders.length,
                        itemBuilder: (context, index) {
                          final rem = _reminders[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.alarm, size: 20),
                            title: Text(DateFormat('EEEE, MMM d, yyyy • h:mm a').format(rem)),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, size: 18),
                              onPressed: () => setState(() => _reminders.removeAt(index)),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 8. Subtasks Section (Draggable checklist)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Subtasks Checklist', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newSubtaskController,
                            decoration: const InputDecoration(
                              hintText: 'Add subtask item...',
                              border: UnderlineInputBorder(),
                            ),
                            onSubmitted: (_) => _addSubtask(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _addSubtask,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_subtasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.0),
                        child: Text('No subtasks yet.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                      )
                    else
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _subtasks.length,
                        onReorder: (oldIdx, newIdx) {
                          setState(() {
                            if (newIdx > oldIdx) newIdx -= 1;
                            final item = _subtasks.removeAt(oldIdx);
                            _subtasks.insert(newIdx, item);
                          });
                        },
                        itemBuilder: (context, index) {
                          final item = _subtasks[index];
                          return ListTile(
                            key: ValueKey(item.id),
                            contentPadding: EdgeInsets.zero,
                            leading: Checkbox(
                              value: item.isCompleted,
                              onChanged: (val) {
                                setState(() {
                                  _subtasks[index] = item.copyWith(isCompleted: val ?? false);
                                });
                              },
                            ),
                            title: Text(
                              item.title,
                              style: TextStyle(
                                decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                                color: item.isCompleted ? Colors.grey : null,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.delete, size: 18),
                                  onPressed: () => setState(() => _subtasks.removeAt(index)),
                                ),
                                const Icon(Icons.drag_handle, color: Colors.grey),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}
