import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/skeleton_widget.dart';
import 'package:xpertbiz/features/app_route_name.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_bloc.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_event.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_state.dart';
import 'package:xpertbiz/features/task_module/task_deatils/bloc/bloc.dart';
import 'package:xpertbiz/features/task_module/task_deatils/bloc/event.dart';
import 'details_cart.dart';

class TaskDetails extends StatefulWidget {
  const TaskDetails({super.key});

  @override
  State<TaskDetails> createState() => _TaskDetailsState();
}

class _TaskDetailsState extends State<TaskDetails> {
  String selectedTab = 'Overview';
  late String _taskId;

  static const List<Map<String, dynamic>> _tabItems = [
    {'title': 'Overview', 'icon': Icons.dashboard_outlined},
    {'title': 'Time Tracking', 'icon': Icons.timer_outlined},
    {'title': 'Comments', 'icon': Icons.chat_bubble_outline_rounded},
    {'title': 'Attachments', 'icon': Icons.attach_file_rounded},
    {'title': 'Statistics', 'icon': Icons.bar_chart_rounded},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final extra = GoRouterState.of(context).extra;
      _taskId = extra is String ? extra : '';
      if (_taskId.isNotEmpty) {
        _refreshTaskData();
      }
    });
  }

  void _refreshTaskData() {
    context.read<CreateTaskBloc>().add(GetTaskEvent(taskId: _taskId));
    context.read<CreateTaskBloc>().add(LoadAssigneesEvent());
    context.read<CreateTaskBloc>().add(TimerStatusEvent(taskId: _taskId));
    context.read<CreateTaskBloc>().add(TimerDetailsEvent(taskId: _taskId));
    context.read<CreateTaskBloc>().add(LoadCommentsEvent(taskId: _taskId));
    context.read<CommentBloc>().add(LoadTaskAttachmentsEvent(_taskId));
  }

  @override
  Widget build(BuildContext context) {
    final LoginResponse? user = AuthLocalStorage.getUser();
    final bool canEdit = user?.moduleAccess.taskEdit ?? true;

    return BlocBuilder<CreateTaskBloc, CreateTaskState>(
      builder: (context, state) {
        final task = state.getTaskModel?.task;
        final title = task != null && task.subject.isNotEmpty
            ? task.subject
            : 'Task Details';

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: CommonAppBar(
            title: title,
            actions: [
              if (canEdit && state.canEdit && task != null)
                IconButton(
                  tooltip: 'Edit Task',
                  icon: const Icon(Icons.edit_outlined, color: Colors.white),
                  onPressed: () async {
                    final result = await context.push(
                      AppRouteName.editTask,
                      extra: task.taskId,
                    );
                    if (result == true && context.mounted) {
                      _refreshTaskData();
                    }
                  },
                ),
            ],
          ),
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, CreateTaskState state) {
    if (state.isLoading || state.getTaskModel == null) {
      return SkeletonCard(
        isLoading: true,
        itemCount: 6,
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      );
    }

    final task = state.getTaskModel!.task;

    return Column(
      children: [
        // 1. Top Profile Summary Banner
        buildTaskProfileHeader(context, state, task.taskId),

        // 2. Horizontal Segmented Pill Tab Bar
        _buildSegmentedTabBar(context),

        const SizedBox(height: 10),

        // 3. Active Tab View
        Expanded(
          child: _buildSelectedView(context, state, task.taskId),
        ),
      ],
    );
  }

  /// 🔘 Horizontal Segmented Pill Tab Bar
  Widget _buildSegmentedTabBar(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: _tabItems.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final tab = _tabItems[index];
          final String title = tab['title'];
          final IconData icon = tab['icon'];
          final bool isSelected = selectedTab == title;

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() => selectedTab = title);
              },
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF2563EB) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 📑 Switch between Selected Tab Content
  Widget _buildSelectedView(
    BuildContext context,
    CreateTaskState state,
    String taskId,
  ) {
    switch (selectedTab) {
      case 'Overview':
        return buildOverviewTab(context, state, taskId);
      case 'Time Tracking':
        return buildTimeLogsTab(context, state, taskId);
      case 'Comments':
        return buildCommentsTab(context, state, taskId);
      case 'Attachments':
        return buildAttachmentsTab(context, taskId);
      case 'Statistics':
        return buildStatisticsTab(context, state);
      default:
        return buildOverviewTab(context, state, taskId);
    }
  }
}
