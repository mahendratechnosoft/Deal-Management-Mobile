import 'dart:developer';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xpertbiz/core/network/api_error.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/task_module/task/bloc/task_event.dart';
import 'package:xpertbiz/features/task_module/task/bloc/task_state.dart';
import 'package:xpertbiz/features/task_module/task/data/repo/task_repo.dart';
import '../data/model/task_list_model.dart';

class TaskBloc extends Bloc<TaskEvent, TaskListState> {
  final TaskRepository repository;

  static const int pageSize = 10;

  TaskBloc(this.repository) : super(const TaskListInitial()) {
    on<FetchTasks>(_fetchTasks);
    on<UpdateSearch>(_updateSearch);
    on<UpdateStatus>(_updateStatus);
    on<UpdatePriority>(_updatePriority);
    on<ApplyTaskFilter>(_applyFilter);
    on<ResetTaskFilter>(_resetFilter);
    on<DeleteTaskEvent>(_taskRemove);

    /// initial load
    add(const FetchTasks());
  }

  /// Resolve assigned employee IDs according to web rules:
  /// 1. If 'own', no ID is passed.
  /// 2. If an employee is explicitly selected, pass that ID.
  /// 3. If 'assigned' and no employee selected, pass logged-in user's employeeId/userId.
  /// 4. Otherwise, empty list.
  List<String> _resolveAssignEmployeeIds(TaskFilter filter) {
    final listType = filter.listType.trim().toLowerCase();

    if (listType == 'own') {
      return [];
    }

    if (filter.assignEmployeeId != null &&
        filter.assignEmployeeId!.isNotEmpty) {
      return [filter.assignEmployeeId!];
    }

    if (listType == 'assigned') {
      final LoginResponse? user = AuthLocalStorage.getUser();
      final currentId =
          (user?.employeeId != null && user!.employeeId!.isNotEmpty)
              ? user.employeeId!
              : (user?.userId ?? '');
      if (currentId.isNotEmpty) {
        return [currentId];
      }
    }

    return [];
  }

  /// ==========================
  /// FETCH TASKS (pagination + refresh)
  /// ==========================
  Future<void> _fetchTasks(
    FetchTasks event,
    Emitter<TaskListState> emit,
  ) async {
    try {
      if (state is TaskListLoading) return;

      int page = 0;
      List<TaskList> tasks = [];
      TaskFilter filter = const TaskFilter();

      if (state is TaskListSuccess) {
        final s = state as TaskListSuccess;

        // Stop loading if reached max
        if (s.hasReachedMax && event.isLoadMore) return;

        page = event.isLoadMore ? s.page + 1 : 0;
        tasks = event.isLoadMore ? s.tasks : []; // reset on refresh
        filter = s.filter;
      }

      // Show loading only on refresh / initial load
      if (!event.isLoadMore) emit(const TaskListLoading());

      final effectiveAssigneeIds = _resolveAssignEmployeeIds(filter);

      final response = await repository.fetchTasks(
        page: page,
        size: pageSize,
        search: filter.search.isNotEmpty ? filter.search : null,
        status: (filter.status != 'All' && filter.status.isNotEmpty)
            ? filter.status
            : null,
        listType: (filter.listType.toLowerCase() != 'all' &&
                filter.listType.isNotEmpty)
            ? filter.listType.toUpperCase()
            : null,
        assignEmployeeIds: effectiveAssigneeIds,
        followerId: const [],
        relatedTo: (filter.relatedTo != null &&
                filter.relatedTo!.isNotEmpty &&
                filter.relatedTo != 'None' &&
                filter.relatedTo != 'All')
            ? filter.relatedTo!.toLowerCase()
            : null,
        relatedToId: (filter.relatedToId != null &&
                filter.relatedToId!.isNotEmpty)
            ? [filter.relatedToId!]
            : [],
        milestoneIds: const [],
      );

      final newTasks = response.taskList;

      emit(TaskListSuccess(
        tasks: [...tasks, ...newTasks],
        filter: filter,
        page: page,
        hasReachedMax: newTasks.length < pageSize,
      ));
    } on DioException catch (e) {
      log('TaskBloc fetch DioException: ${e.message}, response: ${e.response?.data}');
      emit(TaskFailure(ApiError.getMessage(e)));
    } catch (e, stackTrace) {
      log('TaskBloc fetch error: $e\n$stackTrace');
      emit(TaskFailure(ApiError.getMessage(e)));
    }
  }

  /// ==========================
  /// UPDATE SEARCH (reset page)
  /// ==========================
  void _updateSearch(UpdateSearch event, Emitter<TaskListState> emit) async {
    if (state is TaskListSuccess) {
      final s = state as TaskListSuccess;
      final newFilter = s.filter.copyWith(search: event.value);

      try {
        final effectiveAssigneeIds = _resolveAssignEmployeeIds(newFilter);

        final response = await repository.fetchTasks(
          page: 0,
          size: pageSize,
          search: event.value.isNotEmpty ? event.value : null,
          status: (newFilter.status != 'All' && newFilter.status.isNotEmpty)
              ? newFilter.status
              : null,
          listType: (newFilter.listType.toLowerCase() != 'all' &&
                  newFilter.listType.isNotEmpty)
              ? newFilter.listType.toUpperCase()
              : null,
          assignEmployeeIds: effectiveAssigneeIds,
          followerId: const [],
          relatedTo: (newFilter.relatedTo != null &&
                  newFilter.relatedTo!.isNotEmpty &&
                  newFilter.relatedTo != 'None' &&
                  newFilter.relatedTo != 'All')
              ? newFilter.relatedTo!.toLowerCase()
              : null,
          relatedToId: (newFilter.relatedToId != null &&
                  newFilter.relatedToId!.isNotEmpty)
              ? [newFilter.relatedToId!]
              : [],
          milestoneIds: const [],
        );

        emit(TaskListSuccess(
          tasks: response.taskList,
          filter: newFilter,
          page: 0,
          hasReachedMax: response.taskList.length < pageSize,
        ));
      } catch (e) {
        emit(TaskFailure(ApiError.getMessage(e)));
      }
    }
  }

  /// ==========================
  /// UPDATE STATUS FILTER (reset page)
  /// ==========================
  void _updateStatus(UpdateStatus event, Emitter<TaskListState> emit) async {
    if (state is TaskListSuccess) {
      final s = state as TaskListSuccess;
      final newFilter = s.filter.copyWith(status: event.value);

      emit(const TaskListLoading());

      try {
        final effectiveAssigneeIds = _resolveAssignEmployeeIds(newFilter);

        final response = await repository.fetchTasks(
          page: 0,
          size: pageSize,
          search: newFilter.search.isNotEmpty ? newFilter.search : null,
          status: (newFilter.status != 'All' && newFilter.status.isNotEmpty)
              ? newFilter.status
              : null,
          listType: (newFilter.listType.toLowerCase() != 'all' &&
                  newFilter.listType.isNotEmpty)
              ? newFilter.listType.toUpperCase()
              : null,
          assignEmployeeIds: effectiveAssigneeIds,
          followerId: const [],
          relatedTo: (newFilter.relatedTo != null &&
                  newFilter.relatedTo!.isNotEmpty &&
                  newFilter.relatedTo != 'None' &&
                  newFilter.relatedTo != 'All')
              ? newFilter.relatedTo!.toLowerCase()
              : null,
          relatedToId: (newFilter.relatedToId != null &&
                  newFilter.relatedToId!.isNotEmpty)
              ? [newFilter.relatedToId!]
              : [],
          milestoneIds: const [],
        );

        emit(TaskListSuccess(
          tasks: response.taskList,
          filter: newFilter,
          page: 0,
          hasReachedMax: response.taskList.length < pageSize,
        ));
      } catch (e) {
        emit(TaskFailure(ApiError.getMessage(e)));
      }
    }
  }

  /// ==========================
  /// UPDATE PRIORITY FILTER (reset page)
  /// ==========================
  void _updatePriority(
      UpdatePriority event, Emitter<TaskListState> emit) async {
    if (state is TaskListSuccess) {
      final s = state as TaskListSuccess;
      final newFilter = s.filter.copyWith(priority: event.value);

      emit(const TaskListLoading());

      try {
        final effectiveAssigneeIds = _resolveAssignEmployeeIds(newFilter);

        final response = await repository.fetchTasks(
          page: 0,
          size: pageSize,
          search: newFilter.search.isNotEmpty ? newFilter.search : null,
          status: (newFilter.status != 'All' && newFilter.status.isNotEmpty)
              ? newFilter.status
              : null,
          listType: (newFilter.listType.toLowerCase() != 'all' &&
                  newFilter.listType.isNotEmpty)
              ? newFilter.listType.toUpperCase()
              : null,
          assignEmployeeIds: effectiveAssigneeIds,
          followerId: const [],
          relatedTo: (newFilter.relatedTo != null &&
                  newFilter.relatedTo!.isNotEmpty &&
                  newFilter.relatedTo != 'None' &&
                  newFilter.relatedTo != 'All')
              ? newFilter.relatedTo!.toLowerCase()
              : null,
          relatedToId: (newFilter.relatedToId != null &&
                  newFilter.relatedToId!.isNotEmpty)
              ? [newFilter.relatedToId!]
              : [],
          milestoneIds: const [],
        );

        emit(TaskListSuccess(
          tasks: response.taskList,
          filter: newFilter,
          page: 0,
          hasReachedMax: response.taskList.length < pageSize,
        ));
      } catch (e) {
        emit(TaskFailure(ApiError.getMessage(e)));
      }
    }
  }

  /// ==========================
  /// APPLY FILTER (from Sheet)
  /// ==========================
  Future<void> _applyFilter(
    ApplyTaskFilter event,
    Emitter<TaskListState> emit,
  ) async {
    emit(const TaskListLoading());
    try {
      final filter = event.filter;
      final effectiveAssigneeIds = _resolveAssignEmployeeIds(filter);

      final response = await repository.fetchTasks(
        page: 0,
        size: pageSize,
        search: filter.search.isNotEmpty ? filter.search : null,
        status: (filter.status != 'All' && filter.status.isNotEmpty)
            ? filter.status
            : null,
        listType: (filter.listType.toLowerCase() != 'all' &&
                filter.listType.isNotEmpty)
            ? filter.listType.toUpperCase()
            : null,
        assignEmployeeIds: effectiveAssigneeIds,
        followerId: const [],
        relatedTo: (filter.relatedTo != null &&
                filter.relatedTo!.isNotEmpty &&
                filter.relatedTo != 'None' &&
                filter.relatedTo != 'All')
            ? filter.relatedTo!.toLowerCase()
            : null,
        relatedToId: (filter.relatedToId != null &&
                filter.relatedToId!.isNotEmpty)
            ? [filter.relatedToId!]
            : [],
        milestoneIds: const [],
      );

      emit(TaskListSuccess(
        tasks: response.taskList,
        filter: filter,
        page: 0,
        hasReachedMax: response.taskList.length < pageSize,
      ));
    } on DioException catch (e) {
      emit(TaskFailure(ApiError.getMessage(e)));
    } catch (e) {
      emit(TaskFailure(ApiError.getMessage(e)));
    }
  }

  /// ==========================
  /// RESET FILTER
  /// ==========================
  Future<void> _resetFilter(
    ResetTaskFilter event,
    Emitter<TaskListState> emit,
  ) async {
    emit(const TaskListLoading());
    try {
      const filter = TaskFilter();
      final response = await repository.fetchTasks(
        page: 0,
        size: pageSize,
        assignEmployeeIds: const [],
        followerId: const [],
        relatedToId: const [],
        milestoneIds: const [],
      );
      emit(TaskListSuccess(
        tasks: response.taskList,
        filter: filter,
        page: 0,
        hasReachedMax: response.taskList.length < pageSize,
      ));
    } catch (e) {
      emit(TaskFailure(ApiError.getMessage(e)));
    }
  }

  Future<void> _taskRemove(
    DeleteTaskEvent event,
    Emitter<TaskListState> emit,
  ) async {
    try {
      await repository.deleteTask(event.taskId);
      emit(const DeleteTaskState('Task deleted successfully'));
    } on DioException catch (dioError) {
      emit(TaskFailure(ApiError.getMessage(dioError)));
    } catch (_) {
      emit(const TaskFailure('Something went wrong'));
    }
  }
}
