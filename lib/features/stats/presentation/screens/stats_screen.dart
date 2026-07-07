import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../project/domain/entities/project.dart';
import '../../../label/domain/entities/label.dart';
import '../../../../shared/providers/label_provider.dart';
import '../../../../shared/providers/project_provider.dart';
import '../../../../shared/providers/stats_provider.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final stats = ref.watch(statsProvider);
    final projectsAsync = ref.watch(projectListProvider);
    final labelsAsync = ref.watch(labelListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics & Insights', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // 1. Streak Card
          _buildStreakCard(theme, stats.currentStreak),
          const SizedBox(height: 16),

          // 2. Summary Metrics (7 & 30 days)
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  theme: theme,
                  title: 'Last 7 Days',
                  created: stats.createdLast7Days,
                  completed: stats.completedLast7Days,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricTile(
                  theme: theme,
                  title: 'Last 30 Days',
                  created: stats.createdLast30Days,
                  completed: stats.completedLast30Days,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Weekly Completion Rate Chart (Bar Chart)
          _buildWeeklyChartCard(theme, stats.weeklyCompletionData),
          const SizedBox(height: 16),

          // 4. Project Distribution
          _buildProjectDistributionCard(theme, stats.tasksPerProject, projectsAsync),
          const SizedBox(height: 16),

          // 5. Label Distribution
          _buildLabelDistributionCard(theme, stats.tasksPerLabel, labelsAsync),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStreakCard(ThemeData theme, int streak) {
    return Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer.withOpacity(0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_fire_department,
                color: Colors.orange,
                size: 36,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active Streak',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Complete at least one task daily to grow your streak!',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$streak ${streak == 1 ? 'day' : 'days'}',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required ThemeData theme,
    required String title,
    required int created,
    required int completed,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Created', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Text(
                      '$created',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Completed', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Text(
                      '$completed',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF4CAF50),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChartCard(ThemeData theme, List<DayCompletionData> data) {
    if (data.isEmpty) return const SizedBox();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly Completion Rate',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Tasks created vs tasks completed over the last 7 days',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: data.map((d) => d.createdCount > d.completedCount ? d.createdCount : d.completedCount).reduce((a, b) => a > b ? a : b).toDouble() + 1.0,
                  barTouchData: BarTouchData(enabled: true),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final idx = value.toInt();
                          if (idx >= 0 && idx < data.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6.0),
                              child: Text(
                                DateFormat('E').format(data[idx].date),
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(data.length, (index) {
                    final d = data[index];
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: d.createdCount.toDouble(),
                          color: theme.colorScheme.primary,
                          width: 8,
                        ),
                        BarChartRodData(
                          toY: d.completedCount.toDouble(),
                          color: const Color(0xFF4CAF50),
                          width: 8,
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem(theme.colorScheme.primary, 'Created'),
                const SizedBox(width: 24),
                _buildLegendItem(const Color(0xFF4CAF50), 'Completed'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildProjectDistributionCard(
    ThemeData theme,
    Map<String, int> tasksPerProject,
    AsyncValue<List<Project>> projectsAsync,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tasks by Project',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            projectsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Text('Error: $err'),
              data: (projects) {
                final int totalTasks = tasksPerProject.values.fold(0, (a, b) => a + b);

                if (totalTasks == 0) {
                  return const Text('No project data available.');
                }

                return Column(
                  children: projects.map((proj) {
                    final count = tasksPerProject[proj.id] ?? 0;
                    final ratio = totalTasks > 0 ? count / totalTasks : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(proj.icon, color: proj.color, size: 16),
                                  const SizedBox(width: 8),
                                  Text(proj.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              Text('$count task${count == 1 ? '' : 's'} (${(ratio * 100).toInt()}%)'),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              backgroundColor: theme.colorScheme.outline.withOpacity(0.1),
                              valueColor: AlwaysStoppedAnimation<Color>(proj.color),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabelDistributionCard(
    ThemeData theme,
    Map<String, int> tasksPerLabel,
    AsyncValue<List<Label>> labelsAsync,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Most Used Labels',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            labelsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Text('Error: $err'),
              data: (labels) {
                final int totalLabelTags = tasksPerLabel.values.fold(0, (a, b) => a + b);

                if (totalLabelTags == 0) {
                  return const Text('No label data available.');
                }

                // Filter labels that actually have counts
                final labelsWithCounts = labels.where((l) => tasksPerLabel.containsKey(l.id)).toList();
                labelsWithCounts.sort((a, b) => (tasksPerLabel[b.id] ?? 0).compareTo(tasksPerLabel[a.id] ?? 0));

                return Column(
                  children: labelsWithCounts.map((lbl) {
                    final count = tasksPerLabel[lbl.id] ?? 0;
                    final ratio = totalLabelTags > 0 ? count / totalLabelTags : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.label_important, color: lbl.color, size: 16),
                                  const SizedBox(width: 8),
                                  Text(lbl.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              Text('$count time${count == 1 ? '' : 's'} (${(ratio * 100).toInt()}%)'),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              backgroundColor: theme.colorScheme.outline.withOpacity(0.1),
                              valueColor: AlwaysStoppedAnimation<Color>(lbl.color),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
