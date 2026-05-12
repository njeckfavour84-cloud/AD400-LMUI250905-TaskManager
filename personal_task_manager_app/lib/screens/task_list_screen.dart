// lib/screens/task_list_screen.dart

import 'package:flutter/material.dart';
import '../models/task.dart';
import '../widgets/task_card.dart';
import '../screens/add_task_screen.dart';
import '../screens/task_detail_screen.dart';
import '../theme.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  // Sample seed tasks so the list isn't empty on first launch
  final List<Task> _tasks = [
    Task(
      id: '1',
      title: 'Submit Mobile Dev Assignment',
      description:
      'Build and submit the Flutter task manager app covering all sections.',
      category: 'School',
      priority: 'High',
      dueDate: DateTime.now().add(const Duration(days: 2)),
      isCompleted: false,
    ),
    Task(
      id: '2',
      title: 'Attend Morning Jog',
      description: 'Run 5km around the campus track before 7am.',
      category: 'Health',
      priority: 'Medium',
      dueDate: DateTime.now().add(const Duration(days: 1)),
      isCompleted: true,
    ),
    Task(
      id: '3',
      title: 'Review Data Structures Notes',
      description: 'Go through lecture notes on graphs and dynamic programming.',
      category: 'School',
      priority: 'Medium',
      dueDate: DateTime.now().subtract(const Duration(days: 1)),
      isCompleted: false,
    ),
  ];

  String _filterCategory = 'All';

  List<String> get _filterOptions {
    final cats = _tasks.map((t) => t.category).toSet().toList();
    return ['All', ...cats];
  }

  List<Task> get _filteredTasks {
    if (_filterCategory == 'All') return _tasks;
    return _tasks
        .where((t) => t.category == _filterCategory)
        .toList();
  }

  // Stats
  int get _completedCount =>
      _tasks.where((t) => t.isCompleted).length;

  Future<void> _navigateToAddTask() async {
    final newTask = await Navigator.push<Task>(
      context,
      MaterialPageRoute(builder: (_) => const AddTaskScreen()),
    );
    if (newTask != null) {
      setState(() => _tasks.add(newTask));
    }
  }

  Future<void> _navigateToDetail(int index) async {
    final task = _filteredTasks[index];
    final updated = await Navigator.push<Task>(
      context,
      MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task)),
    );
    if (updated != null) {
      setState(() {
        final realIndex = _tasks.indexWhere((t) => t.id == updated.id);
        if (realIndex != -1) _tasks[realIndex] = updated;
      });
    }
  }

  void _toggleComplete(String taskId) {
    setState(() {
      final index = _tasks.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        _tasks[index].isCompleted = !_tasks[index].isCompleted;
      }
    });
  }

  void _deleteTask(String taskId) {
    final task = _tasks.firstWhere((t) => t.id == taskId);
    setState(() => _tasks.removeWhere((t) => t.id == taskId));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${task.title}" deleted'),
        backgroundColor: AppTheme.textPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: AppTheme.accent,
          onPressed: () => setState(() => _tasks.add(task)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredTasks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          // Stats chip
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$_completedCount/${_tasks.length} done',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar
          if (_tasks.isNotEmpty)
            _ProgressBar(
              completed: _completedCount,
              total: _tasks.length,
            ),

          // Category filter chips
          if (_tasks.isNotEmpty)
            _CategoryFilter(
              options: _filterOptions,
              selected: _filterCategory,
              onSelected: (cat) =>
                  setState(() => _filterCategory = cat),
            ),

          // Task list or empty state
          Expanded(
            child: filtered.isEmpty
                ? _EmptyState(hasAnyTasks: _tasks.isNotEmpty)
                : ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 80),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final task = filtered[index];
                return Dismissible(
                  key: Key(task.id),
                  direction: DismissDirection.endToStart,
                  background: _DismissBackground(),
                  confirmDismiss: (_) async {
                    return await _confirmDelete(context, task.title);
                  },
                  onDismissed: (_) => _deleteTask(task.id),
                  child: TaskCard(
                    task: task,
                    onTap: () => _navigateToDetail(index),
                    onToggleComplete: (_) =>
                        _toggleComplete(task.id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddTask,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Task',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(
      BuildContext context, String title) async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Task'),
        content: Text('Are you sure you want to delete "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
        false;
  }
}

/// Linear progress bar showing completion ratio
class _ProgressBar extends StatelessWidget {
  final int completed;
  final int total;

  const _ProgressBar({required this.completed, required this.total});

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : completed / total;
    return Container(
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ratio == 1.0
                ? '🎉 All tasks complete!'
                : '$completed of $total tasks completed',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: Colors.white30,
              valueColor: const AlwaysStoppedAnimation(AppTheme.accent),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrollable filter chips for categories
class _CategoryFilter extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const _CategoryFilter({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      color: Colors.white,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: options.length,
        itemBuilder: (ctx, i) {
          final cat = options[i];
          final isSelected = cat == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (_) => onSelected(cat),
              selectedColor: AppTheme.primary,
              checkmarkColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              backgroundColor: Colors.grey.shade100,
              side: BorderSide(
                color: isSelected
                    ? AppTheme.primary
                    : Colors.grey.shade300,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Red swipe-to-delete background
class _DismissBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.error,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delete_rounded, color: Colors.white, size: 26),
          SizedBox(height: 4),
          Text(
            'Delete',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the task list is empty
class _EmptyState extends StatelessWidget {
  final bool hasAnyTasks;

  const _EmptyState({required this.hasAnyTasks});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.task_alt_rounded,
                size: 48,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              hasAnyTasks
                  ? 'No tasks in this category'
                  : 'No tasks yet!',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              hasAnyTasks
                  ? 'Try selecting a different category filter above.'
                  : 'Tap the "Add Task" button below to\ncreate your first task.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}