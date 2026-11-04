import 'package:equatable/equatable.dart';
import 'package:xpertbiz/features/task_module/task/data/model/task_list_model.dart';

abstract class TaskListState extends Equatable {
  const TaskListState();

  @override
  List<Object?> get props => [];
}

class TaskListInitial extends TaskListState {
  const TaskListInitial();
}

class TaskListLoading extends TaskListState {
  const TaskListLoading();
}

/// FILTER MODEL
class TaskFilter extends Equatable {
  final String search;
  final String status;
  final String priority;

  const TaskFilter({
    this.search = '',
    this.status = 'All',
    this.priority = 'All',
  });

  TaskFilter copyWith({
    String? search,
    String? status,
    String? priority,
  }) {
    return TaskFilter(
      search: search ?? this.search,
      status: status ?? this.status,
      priority: priority ?? this.priority,
    );
  }

  @override
  List<Object?> get props => [search, status, priority];
}

/// SUCCESS WITH PAGINATION
class TaskListSuccess extends TaskListState {
  final List<TaskList> tasks;
  final TaskFilter filter;
  final int page;
  final bool hasReachedMax;

  const TaskListSuccess({
    required this.tasks,
    required this.filter,
    required this.page,
    required this.hasReachedMax,
  });

  List<TaskList> get filteredTasks {
    final query = filter.search.trim().toLowerCase();
    return tasks.where((task) {
      final titleMatch = query.isEmpty ||
          task.subject.toLowerCase().contains(query) ||
          task.relatedToName.toLowerCase().contains(query) ||
          task.assignedEmployees.any((a) => a.name.toLowerCase().contains(query));
      final statusMatch =
          filter.status == 'All' || task.status == filter.status;
      final priorityMatch =
          filter.priority == 'All' ||
          task.priority.toLowerCase() == filter.priority.toLowerCase();
      return titleMatch && statusMatch && priorityMatch;
    }).toList();
  }

  int countForStatus(String status) {
    if (status == 'All') return tasks.length;
    return tasks.where((t) => t.status == status).length;
  }

  int countForPriority(String priority) {
    if (priority == 'All') return tasks.length;
    return tasks
        .where((t) => t.priority.toLowerCase() == priority.toLowerCase())
        .length;
  }

  TaskListSuccess copyWith({
    List<TaskList>? tasks,
    TaskFilter? filter,
    int? page,
    bool? hasReachedMax,
  }) {
    return TaskListSuccess(
      tasks: tasks ?? this.tasks,
      filter: filter ?? this.filter,
      page: page ?? this.page,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
    );
  }

  @override
  List<Object?> get props => [tasks, filter, page, hasReachedMax];
}

class TaskFailure extends TaskListState {
  final String message;
  const TaskFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class DeleteTaskState extends TaskListState {
  final String message;
  const DeleteTaskState(this.message);

  @override
  List<Object?> get props => [message];
}
