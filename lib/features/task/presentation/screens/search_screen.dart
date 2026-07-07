import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/filter_provider.dart';
import '../../../../shared/providers/label_provider.dart';
import '../../../../shared/providers/project_provider.dart';
import '../../domain/entities/task.dart';
import '../widgets/task_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _recentQueries = ['Design system', 'Review PR', 'Buy groceries'];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref.read(filterProvider.notifier).setSearchQuery(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _addRecentQuery(String query) {
    if (query.trim().isEmpty) return;
    setState(() {
      _recentQueries.remove(query); // Remove duplicate
      _recentQueries.insert(0, query);
      if (_recentQueries.length > 5) {
        _recentQueries.removeLast();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = ref.watch(filterProvider);
    final filteredTasks = ref.watch(filteredTasksProvider);
    final projectsAsync = ref.watch(projectListProvider);
    final labelsAsync = ref.watch(labelListProvider);

    return Column(
      children: [
        // 1. Search Bar
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchController,
            onSubmitted: (value) => _addRecentQuery(value),
            decoration: InputDecoration(
              hintText: 'Search title or description...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        ref.read(filterProvider.notifier).setSearchQuery('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: theme.colorScheme.surfaceVariant.withOpacity(0.4),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        // 2. Recent Queries
        if (_searchController.text.isEmpty && _recentQueries.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Recent Searches',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: _recentQueries.length,
              itemBuilder: (context, index) {
                final query = _recentQueries[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ActionChip(
                    label: Text(query),
                    backgroundColor: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onPressed: () {
                      _searchController.text = query;
                      _addRecentQuery(query);
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 3. Filter Options (Horizontal scroll of chips)
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            children: [
              // Clear Filter Action
              if (filter.selectedPriorities.isNotEmpty ||
                  filter.selectedProjectId != null ||
                  filter.selectedLabelIds.isNotEmpty ||
                  filter.status != 'all')
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: InputChip(
                    label: const Text('Clear All'),
                    avatar: const Icon(Icons.clear_all, size: 16),
                    onPressed: () {
                      ref.read(filterProvider.notifier).resetFilters();
                      _searchController.clear();
                    },
                  ),
                ),

              // Status Filters (Active, Completed, Overdue)
              _buildFilterSectionTitle('Status:'),
              _buildChoiceChip('All', filter.status == 'all', () {
                ref.read(filterProvider.notifier).setStatus('all');
              }),
              _buildChoiceChip('Active', filter.status == 'active', () {
                ref.read(filterProvider.notifier).setStatus('active');
              }),
              _buildChoiceChip('Completed', filter.status == 'completed', () {
                ref.read(filterProvider.notifier).setStatus('completed');
              }),
              _buildChoiceChip('Overdue', filter.status == 'overdue', () {
                ref.read(filterProvider.notifier).setStatus('overdue');
              }),

              // Priority Filters
              _buildFilterSectionTitle('Priority:'),
              ...Priority.values.map((p) {
                final isSelected = filter.selectedPriorities.contains(p);
                return _buildFilterChip(
                  p.displayName,
                  isSelected,
                  p.color,
                  () => ref.read(filterProvider.notifier).togglePriority(p),
                );
              }),

              // Project Filters
              _buildFilterSectionTitle('Project:'),
              projectsAsync.maybeWhen(
                data: (projects) => Row(
                  children: projects.map((proj) {
                    final isSelected = filter.selectedProjectId == proj.id;
                    return _buildChoiceChip(proj.name, isSelected, () {
                      ref.read(filterProvider.notifier).setProject(isSelected ? null : proj.id);
                    });
                  }).toList(),
                ),
                orElse: () => const SizedBox(),
              ),

              // Label Filters
              _buildFilterSectionTitle('Label:'),
              labelsAsync.maybeWhen(
                data: (labels) => Row(
                  children: labels.map((lbl) {
                    final isSelected = filter.selectedLabelIds.contains(lbl.id);
                    return _buildFilterChip(
                      lbl.name,
                      isSelected,
                      lbl.color,
                      () => ref.read(filterProvider.notifier).toggleLabel(lbl.id),
                    );
                  }).toList(),
                ),
                orElse: () => const SizedBox(),
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // 4. Live Search Result List
        Expanded(
          child: filteredTasks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 64,
                        color: theme.colorScheme.onSurface.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No matching tasks found',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filteredTasks.length,
                  itemBuilder: (context, index) {
                    final task = filteredTasks[index];
                    return TaskCard(task: task);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      child: Center(
        child: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildChoiceChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        checkmarkColor: color,
        selectedColor: color.withOpacity(0.12),
        onSelected: (_) => onTap(),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        side: BorderSide(
          color: selected ? color : Colors.transparent,
          width: 1,
        ),
      ),
    );
  }
}
