import 'package:equatable/equatable.dart';
import 'task_state.dart';

abstract class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => [];
}

/// FETCH TASKS (pagination)
class FetchTasks extends TaskEvent {
  final bool isLoadMore;

  const FetchTasks({this.isLoadMore = false});

  @override
  List<Object?> get props => [isLoadMore];
}

/// SEARCH
class UpdateSearch extends TaskEvent {
  final String value;
  const UpdateSearch(this.value);

  @override
  List<Object?> get props => [value];
}

/// STATUS
class UpdateStatus extends TaskEvent {
  final String value;
  const UpdateStatus(this.value);

  @override
  List<Object?> get props => [value];
}

/// PRIORITY
class UpdatePriority extends TaskEvent {
  final String value;
  const UpdatePriority(this.value);

  @override
  List<Object?> get props => [value];
}

/// APPLY FILTER (from Bottom Sheet)
class ApplyTaskFilter extends TaskEvent {
  final TaskFilter filter;
  const ApplyTaskFilter(this.filter);

  @override
  List<Object?> get props => [filter];
}

/// RESET FILTER
class ResetTaskFilter extends TaskEvent {
  const ResetTaskFilter();
}

/// DELETE TASK
class DeleteTaskEvent extends TaskEvent {
  final String taskId;
  const DeleteTaskEvent({required this.taskId});

  @override
  List<Object?> get props => [taskId];
}
