import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/task/domain/entities/task.dart';
import 'task_provider.dart';

class TaskFilterState {
  final String searchQuery;
  final String status; // 'all', 'active', 'completed', 'overdue'
  final Set<Priority> selectedPriorities;
  final String? selectedProjectId; // null means 'all projects', 'inbox' means Inbox
  final Set<String> selectedLabelIds;
  final String sortBy; // 'due_date', 'priority', 'created_at', 'title'
  final bool isGroupedByProject;

  const TaskFilterState({
    this.searchQuery = '',
    this.status = 'all',
    this.selectedPriorities = const {},
    this.selectedProjectId,
    this.selectedLabelIds = const {},
    this.sortBy = 'due_date',
    this.isGroupedByProject = false,
  });

  TaskFilterState copyWith({
    String? searchQuery,
    String? status,
    Set<Priority>? selectedPriorities,
    String? selectedProjectId,
    Set<String>? selectedLabelIds,
    String? sortBy,
    bool? isGroupedByProject,
    bool clearProject = false,
  }) {
    return TaskFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      status: status ?? this.status,
      selectedPriorities: selectedPriorities ?? this.selectedPriorities,
      selectedProjectId: clearProject ? null : (selectedProjectId ?? this.selectedProjectId),
      selectedLabelIds: selectedLabelIds ?? this.selectedLabelIds,
      sortBy: sortBy ?? this.sortBy,
      isGroupedByProject: isGroupedByProject ?? this.isGroupedByProject,
    );
  }
}

class FilterNotifier extends StateNotifier<TaskFilterState> {
  FilterNotifier() : super(const TaskFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setStatus(String status) {
    state = state.copyWith(status: status);
  }

  void togglePriority(Priority priority) {
    final updated = Set<Priority>.from(state.selectedPriorities);
    if (updated.contains(priority)) {
      updated.remove(priority);
    } else {
      updated.add(priority);
    }
    state = state.copyWith(selectedPriorities: updated);
  }

  void setProject(String? projectId) {
    if (projectId == null) {
      state = state.copyWith(clearProject: true);
    } else {
      state = state.copyWith(selectedProjectId: projectId);
    }
  }

  void toggleLabel(String labelId) {
    final updated = Set<String>.from(state.selectedLabelIds);
    if (updated.contains(labelId)) {
      updated.remove(labelId);
    } else {
      updated.add(labelId);
    }
    state = state.copyWith(selectedLabelIds: updated);
  }

  void clearLabels() {
    state = state.copyWith(selectedLabelIds: {});
  }

  void setSortBy(String sortBy) {
    state = state.copyWith(sortBy: sortBy);
  }

  void toggleGroupedByProject() {
    state = state.copyWith(isGroupedByProject: !state.isGroupedByProject);
  }

  void resetFilters() {
    state = const TaskFilterState();
  }
}

final filterProvider = StateNotifierProvider<FilterNotifier, TaskFilterState>((ref) {
  return FilterNotifier();
});

/// Computes the filtered and sorted task list reactively.
final filteredTasksProvider = Provider<List<Task>>((ref) {
  final tasksAsync = ref.watch(taskListProvider);
  final filter = ref.watch(filterProvider);

  return tasksAsync.maybeWhen(
    data: (tasks) {
      // 1. Filter by Search Query
      var result = tasks;
      if (filter.searchQuery.trim().isNotEmpty) {
        final query = filter.searchQuery.toLowerCase();
        result = result.where((task) {
          final titleMatch = task.title.toLowerCase().contains(query);
          final descMatch = task.description?.toLowerCase().contains(query) ?? false;
          return titleMatch || descMatch;
        }).toList();
      }

      // 2. Filter by Status
      switch (filter.status) {
        case 'active':
          result = result.where((task) => !task.isCompleted).toList();
          break;
        case 'completed':
          result = result.where((task) => task.isCompleted).toList();
          break;
        case 'overdue':
          result = result.where((task) => task.isOverdue).toList();
          break;
        case 'all':
        default:
          break;
      }

      // 3. Filter by Priorities
      if (filter.selectedPriorities.isNotEmpty) {
        result = result.where((task) => filter.selectedPriorities.contains(task.priority)).toList();
      }

      // 4. Filter by Project
      if (filter.selectedProjectId != null) {
        final targetProj = filter.selectedProjectId == 'inbox' ? null : filter.selectedProjectId;
        result = result.where((task) => task.projectId == targetProj).toList();
      }

      // 5. Filter by Labels
      if (filter.selectedLabelIds.isNotEmpty) {
        result = result.where((task) {
          return task.labelIds.any((labelId) => filter.selectedLabelIds.contains(labelId));
        }).toList();
      }

      // 6. Sort
      result = List<Task>.from(result);
      switch (filter.sortBy) {
        case 'priority':
          // Highest index (Urgent = 3, High = 2, Medium = 1, Low = 0) first.
          result.sort((a, b) => b.priority.index.compareTo(a.priority.index));
          break;
        case 'created_at':
          result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          break;
        case 'title':
          result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
          break;
        case 'due_date':
        default:
          result.sort((a, b) {
            if (a.dueDate == null && b.dueDate == null) return 0;
            if (a.dueDate == null) return 1; // Put nulls at the end
            if (b.dueDate == null) return -1;
            return a.dueDate!.compareTo(b.dueDate!);
          });
          break;
      }

      return result;
    },
    orElse: () => [],
  );
});
