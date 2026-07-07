import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'recurrence.dart';
import 'subtask.dart';

enum Priority {
  low,
  medium,
  high,
  urgent;

  String get displayName {
    switch (this) {
      case Priority.low:
        return 'Low';
      case Priority.medium:
        return 'Medium';
      case Priority.high:
        return 'High';
      case Priority.urgent:
        return 'Urgent';
    }
  }

  Color get color {
    switch (this) {
      case Priority.low:
        return const Color(0xFF9E9E9E); // Low grey
      case Priority.medium:
        return const Color(0xFF2196F3); // Medium blue
      case Priority.high:
        return const Color(0xFFFF9800); // High amber
      case Priority.urgent:
        return const Color(0xFFF44336); // Urgent red
    }
  }
}

class Task {
  final String id;
  final String title;
  final String? description;
  final DateTime? dueDate;
  final Priority priority;
  final String? projectId; // If null or 'inbox', it's in the default Inbox
  final List<String> labelIds;
  final bool isCompleted;
  final DateTime createdAt;
  final Recurrence? recurrence;
  final List<Subtask> subtasks;
  final List<DateTime> reminders;

  const Task({
    required this.id,
    required this.title,
    this.description,
    this.dueDate,
    this.priority = Priority.medium,
    this.projectId,
    this.labelIds = const [],
    this.isCompleted = false,
    required this.createdAt,
    this.recurrence,
    this.subtasks = const [],
    this.reminders = const [],
  });

  /// Completion percentage of subtasks (from 0.0 to 1.0).
  /// Returns 0.0 if there are no subtasks.
  double get subtaskProgress {
    if (subtasks.isEmpty) return 0.0;
    final completedCount = subtasks.where((s) => s.isCompleted).length;
    return completedCount / subtasks.length;
  }

  bool get isOverdue {
    if (isCompleted || dueDate == null) return false;
    return dueDate!.isBefore(DateTime.now());
  }

  factory Task.fromMap(
    Map<String, dynamic> map, {
    List<Subtask> subtasks = const [],
    List<String> labelIds = const [],
    List<DateTime> reminders = const [],
  }) {
    final recurrenceStr = map['recurrence'] as String?;
    return Task(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      dueDate: map['due_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['due_date'] as int)
          : null,
      priority: Priority.values.firstWhere(
        (e) => e.name == map['priority'],
        orElse: () => Priority.medium,
      ),
      projectId: map['project_id'] as String?,
      labelIds: labelIds,
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      recurrence: recurrenceStr != null && recurrenceStr.isNotEmpty
          ? Recurrence.fromJson(recurrenceStr)
          : null,
      subtasks: subtasks,
      reminders: reminders,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'due_date': dueDate?.millisecondsSinceEpoch,
      'priority': priority.name,
      'project_id': projectId,
      'is_completed': isCompleted ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'recurrence': recurrence?.toJson(),
    };
  }

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    Priority? priority,
    String? projectId,
    List<String>? labelIds,
    bool? isCompleted,
    DateTime? createdAt,
    Recurrence? recurrence,
    List<Subtask>? subtasks,
    List<DateTime>? reminders,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      projectId: projectId ?? this.projectId,
      labelIds: labelIds ?? this.labelIds,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      recurrence: recurrence ?? this.recurrence,
      subtasks: subtasks ?? this.subtasks,
      reminders: reminders ?? this.reminders,
    );
  }
}
