import 'package:flutter/material.dart';
import 'package:mini_taskhub/models/task_model.dart';
import 'package:mini_taskhub/services/supabase_service.dart';

class TaskProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService.instance;

  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  bool _isNewestFirst = true;

  String get searchQuery => _searchQuery;
  bool get isNewestFirst => _isNewestFirst;

  List<Task> get tasks => _tasks;

  List<Task> get completedTasks {
    final list = _tasks
        .where(
          (t) =>
              t.isCompleted &&
              t.title.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
    if (_isNewestFirst) {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else {
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    return list;
  }

  List<Task> get pendingTasks {
    final list = _tasks
        .where(
          (t) =>
              !t.isCompleted &&
              t.title.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
    if (_isNewestFirst) {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else {
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    return list;
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggleSortOrder() {
    _isNewestFirst = !_isNewestFirst;
    notifyListeners();
  }

  Future<void> fetchTasks() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _tasks = await _service.fetchTasks();
    } catch (e) {
      _error = 'Failed to load tasks';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addTask({
    required String title,
    String? description,
    DateTime? dueDate,
    String? timeOfDay,
    List<String> memberIds = const [],
    List<String> workTitles = const [],
  }) async {
    _error = null;
    try {
      final task = await _service.createTask(
        title: title,
        description: description,
        dueDate: dueDate,
        timeOfDay: timeOfDay,
        memberIds: memberIds,
        workTitles: workTitles,
      );
      _tasks.insert(0, task);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error creating task: $e');
      _error = 'Failed to create task: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTask(
    Task task, {
    required String title,
    String? description,
    DateTime? dueDate,
    String? timeOfDay,
  }) async {
    _error = null;
    try {
      final updated = task.copyWith(
        title: title,
        description: description,
        dueDate: dueDate,
        timeOfDay: timeOfDay,
      );
      await _service.updateTask(updated);
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = 'Failed to update task';
      notifyListeners();
      return false;
    }
  }

  /// Instantly swap out a cached task with a fully updated one.
  void updateTaskLocally(Task updatedTask) {
    final index = _tasks.indexWhere((t) => t.id == updatedTask.id);
    if (index != -1) {
      _tasks[index] = updatedTask;
      notifyListeners();
    }
  }

  Future<bool> deleteTask(String taskId) async {
    _error = null;
    try {
      await _service.deleteTask(taskId);
      _tasks.removeWhere((t) => t.id == taskId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete task';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleTask(Task task) async {
    _error = null;
    try {
      final updated = await _service.toggleTaskStatus(task);
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = 'Failed to update task';
      notifyListeners();
      return false;
    }
  }

  /// Get tasks for a specific date
  List<Task> tasksForDate(DateTime date) {
    return _tasks.where((t) {
      if (t.dueDate == null) return false;
      return t.dueDate!.year == date.year &&
          t.dueDate!.month == date.month &&
          t.dueDate!.day == date.day;
    }).toList();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
