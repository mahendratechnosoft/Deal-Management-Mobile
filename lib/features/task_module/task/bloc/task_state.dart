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

/// 🔍 Centralized Filter Model
class TaskFilter extends Equatable {
  final String search;
  final String status;
  final String priority;
  final String listType; // 'all', 'assigned', 'own', 'follower'
  final String? assignEmployeeId;
  final String? assignEmployeeName;
  final String? relatedTo; // 'None', 'Lead', 'Customer', 'Proposal', 'Proforma', 'Invoice', 'Project', 'Ticket'
  final String? relatedToId;
  final String? relatedToName;

  const TaskFilter({
    this.search = '',
    this.status = 'All',
    this.priority = 'All',
    this.listType = 'all',
    this.assignEmployeeId,
    this.assignEmployeeName,
    this.relatedTo,
    this.relatedToId,
    this.relatedToName,
  });

  int get activeFilterCount {
    int count = 0;
    if (status != 'All' && status.isNotEmpty) count++;
    if (priority != 'All' && priority.isNotEmpty) count++;
    if (listType.toLowerCase() != 'all' && listType.isNotEmpty) count++;
    if (assignEmployeeId != null && assignEmployeeId!.isNotEmpty) count++;
    if (relatedTo != null &&
        relatedTo!.isNotEmpty &&
        relatedTo != 'None' &&
        relatedTo != 'All') {
      count++;
    }
    if (relatedToId != null && relatedToId!.isNotEmpty) count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0;

  TaskFilter copyWith({
    String? search,
    String? status,
    String? priority,
    String? listType,
    String? assignEmployeeId,
    String? assignEmployeeName,
    String? relatedTo,
    String? relatedToId,
    String? relatedToName,
    bool clearAssignee = false,
    bool clearRelatedTo = false,
    bool clearRelatedRecord = false,
  }) {
    return TaskFilter(
      search: search ?? this.search,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      listType: listType ?? this.listType,
      assignEmployeeId:
          clearAssignee ? null : (assignEmployeeId ?? this.assignEmployeeId),
      assignEmployeeName:
          clearAssignee ? null : (assignEmployeeName ?? this.assignEmployeeName),
      relatedTo:
          clearRelatedTo ? null : (relatedTo ?? this.relatedTo),
      relatedToId: (clearRelatedTo || clearRelatedRecord)
          ? null
          : (relatedToId ?? this.relatedToId),
      relatedToName: (clearRelatedTo || clearRelatedRecord)
          ? null
          : (relatedToName ?? this.relatedToName),
    );
  }

  @override
  List<Object?> get props => [
        search,
        status,
        priority,
        listType,
        assignEmployeeId,
        assignEmployeeName,
        relatedTo,
        relatedToId,
        relatedToName,
      ];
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
          task.assignedEmployees
              .any((a) => a.name.toLowerCase().contains(query));

      final statusMatch = filter.status == 'All' ||
          task.status == filter.status ||
          task.status.toUpperCase() == filter.status.toUpperCase();

      final priorityMatch = filter.priority == 'All' ||
          task.priority.toLowerCase() == filter.priority.toLowerCase();

      final relatedToMatch = filter.relatedTo == null ||
          filter.relatedTo!.isEmpty ||
          filter.relatedTo == 'None' ||
          filter.relatedTo == 'All' ||
          (task.relatedTo != null &&
              task.relatedTo!.toLowerCase() ==
                  filter.relatedTo!.toLowerCase());

      final relatedToIdMatch = filter.relatedToId == null ||
          filter.relatedToId!.isEmpty ||
          task.relatedToId == filter.relatedToId;

      final assigneeMatch = filter.assignEmployeeId == null ||
          filter.assignEmployeeId!.isEmpty ||
          task.assignedEmployees.any((a) =>
              a.employeeId.toLowerCase() ==
              filter.assignEmployeeId!.toLowerCase());

      return titleMatch &&
          statusMatch &&
          priorityMatch &&
          relatedToMatch &&
          relatedToIdMatch &&
          assigneeMatch;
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
