import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/app_snackbar.dart';
import 'package:xpertbiz/core/widgtes/skeleton_widget.dart';
import 'package:xpertbiz/features/app_route_name.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/drawer/presentation/custom_drawer.dart';
import 'package:xpertbiz/features/task_module/task/bloc/task_bloc.dart';
import 'package:xpertbiz/features/task_module/task/bloc/task_event.dart';
import 'package:xpertbiz/features/task_module/task/bloc/task_state.dart';
import 'package:xpertbiz/features/task_module/task/widget/delete_dailog.dart';
import 'package:xpertbiz/features/task_module/task/widget/task_filter.dart';
import 'package:xpertbiz/features/task_module/task/widget/task_table/task_card.dart';

class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key});

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final ScrollController _scrollController = ScrollController();
  LoginResponse? user;
  bool canCreate = true;
  bool canDelete = false;
  bool canEdit = true;
  bool hasAccess = true;

  @override
  void initState() {
    super.initState();
    user = AuthLocalStorage.getUser();
    hasAccess = user?.moduleAccess.taskAccess ?? true;
    canCreate = user?.moduleAccess.taskCreate ?? true;
    canDelete = user?.moduleAccess.taskDelete ?? false;
    canEdit = user?.moduleAccess.taskEdit ?? true;

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        context.read<TaskBloc>().add(const FetchTasks(isLoadMore: true));
      }
    });

    if (hasAccess) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<TaskBloc>().add(const FetchTasks(isLoadMore: false));
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh(BuildContext context) async {
    context.read<TaskBloc>().add(const FetchTasks(isLoadMore: false));
  }

  @override
  Widget build(BuildContext context) {
    if (!hasAccess) {
      return Scaffold(
        drawer: const CustomDrawer(),
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: const CommonAppBar(title: 'Tasks'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_person_rounded,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Access Restricted',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You do not have permission to access the Task module.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return BlocListener<TaskBloc, TaskListState>(
      listener: (context, state) {
        if (state is DeleteTaskState) {
          AppSnackBar.show(
            context,
            message: state.message,
            type: SnackBarType.success,
          );
          context.read<TaskBloc>().add(const FetchTasks(isLoadMore: false));
        }
        if (state is TaskFailure) {
          AppSnackBar.show(
            context,
            message: state.message,
            type: SnackBarType.error,
          );
        }
      },
      child: Scaffold(
        drawer: const CustomDrawer(),
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: CommonAppBar(
          title: 'Tasks',
          actions: [
            if (canCreate)
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final result = await context.push(AppRouteName.createTask);
                    if (result == true && mounted) {
                      context
                          .read<TaskBloc>()
                          .add(const FetchTasks(isLoadMore: false));
                    }
                  },
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 17,
                    color: Color(0xFF2563EB),
                  ),
                  label: const Text(
                    'Task',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF2563EB),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            // 1. Header Filter Bar
            BlocBuilder<TaskBloc, TaskListState>(
              builder: (context, state) {
                if (state is TaskListSuccess) {
                  return TaskFilterBar(
                    filter: state.filter,
                    state: state,
                    onSearch: (v) =>
                        context.read<TaskBloc>().add(UpdateSearch(v)),
                    onStatus: (v) =>
                        context.read<TaskBloc>().add(UpdateStatus(v)),
                    onPriority: (v) =>
                        context.read<TaskBloc>().add(UpdatePriority(v)),
                  );
                }
                return const SizedBox.shrink();
              },
            ),

            // 2. Task List / Loading / Error
            Expanded(
              child: BlocBuilder<TaskBloc, TaskListState>(
                builder: (context, state) {
                  if (state is TaskListLoading) {
                    return SkeletonCard(
                      isLoading: true,
                      itemCount: 6,
                      borderRadius: 16,
                    );
                  }

                  if (state is TaskListSuccess) {
                    final filteredTasks = state.filteredTasks;
                    if (filteredTasks.isEmpty) {
                      return RefreshIndicator(
                        color: const Color(0xFF2563EB),
                        onRefresh: () => _onRefresh(context),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: MediaQuery.of(context).size.height * 0.6,
                            child: _buildEmptyState(context, state),
                          ),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      color: const Color(0xFF2563EB),
                      onRefresh: () => _onRefresh(context),
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                        itemCount: filteredTasks.length,
                        itemBuilder: (context, index) {
                          final task = filteredTasks[index];
                          final assigneeName = task.assignedEmployees.isNotEmpty
                              ? task.assignedEmployees.first.name
                              : 'Unassigned';

                          final relatedText = (task.relatedTo != null &&
                                  task.relatedTo!.trim().isNotEmpty &&
                                  task.relatedTo != 'Non selected')
                              ? '${task.relatedTo}${task.relatedToName.isNotEmpty ? ' · ${task.relatedToName}' : ''}'
                              : null;

                          return TaskCard(
                            id: task.taskId,
                            title: task.subject,
                            status: task.status,
                            priority: task.priority,
                            startDate: DateFormat('dd MMM yyyy')
                                .format(task.startDate),
                            endDate:
                                DateFormat('dd MMM yyyy').format(task.endDate),
                            assignee: assigneeName,
                            relatedTo: relatedText,
                            enable: canDelete,
                            canEdit: canEdit,
                            onTap: () async {
                              final res = await context.push(
                                AppRouteName.taskDetails,
                                extra: task.taskId,
                              );
                              if (res == true && mounted) {
                                context
                                    .read<TaskBloc>()
                                    .add(const FetchTasks(isLoadMore: false));
                              }
                            },
                            onEdit: canEdit
                                ? () async {
                                    final result = await context.push(
                                      AppRouteName.editTask,
                                      extra: task.taskId,
                                    );
                                    if (result == true && mounted) {
                                      context.read<TaskBloc>().add(
                                          const FetchTasks(isLoadMore: false));
                                    }
                                  }
                                : null,
                            onDelete: canDelete
                                ? () {
                                    showDeleteDialog(context, task.taskId);
                                  }
                                : null,
                          );
                        },
                      ),
                    );
                  }

                  if (state is TaskFailure) {
                    return _buildErrorState(context, state.message);
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, TaskListSuccess state) {
    final hasActiveFilter = state.filter.search.isNotEmpty ||
        state.filter.status != 'All' ||
        state.filter.priority != 'All';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFDBEAFE)),
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 44,
                color: Color(0xFF2563EB),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Tasks Found',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              state.filter.search.isNotEmpty
                  ? "No tasks matching '${state.filter.search}'"
                  : (state.filter.status != 'All'
                      ? "No tasks in '${state.filter.status}' status"
                      : "You don't have any tasks scheduled."),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
            ),
            if (hasActiveFilter) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () {
                  context.read<TaskBloc>().add(const UpdateSearch(''));
                  context.read<TaskBloc>().add(const UpdateStatus('All'));
                  context.read<TaskBloc>().add(const UpdatePriority('All'));
                },
                icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                label: const Text('Reset Filters'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded,
                size: 50, color: Colors.red.shade400),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () =>
                  context.read<TaskBloc>().add(const FetchTasks(isLoadMore: false)),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
