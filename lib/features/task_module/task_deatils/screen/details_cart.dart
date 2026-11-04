import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/core/widgtes/custom_dropdown.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_bloc.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_event.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_state.dart';
import 'package:xpertbiz/features/task_module/create_task/model/get_comment_model.dart';
import 'package:xpertbiz/features/task_module/create_task/model/time_detail_model.dart';
import 'package:xpertbiz/features/task_module/edit_task/model/get_task_model.dart';
import 'package:xpertbiz/features/task_module/task/task_ui_constants.dart';
import 'package:xpertbiz/features/task_module/task_deatils/bloc/bloc.dart';
import 'package:xpertbiz/features/task_module/task_deatils/bloc/event.dart';
import 'package:xpertbiz/features/task_module/task_deatils/bloc/model/doc_model.dart';
import 'package:xpertbiz/features/task_module/task_deatils/bloc/state.dart';
import 'package:xpertbiz/features/task_module/task_deatils/widget/start_time_widget.dart';
import 'package:xpertbiz/features/task_module/task_deatils/widget/statistics_widget.dart';
import 'package:xpertbiz/features/task_module/task_deatils/widget/task_info_widget.dart';
import 'helper_widget.dart';

/// 🔐 Check if current user is Task Owner or Assignee
bool canUserControlTimer({
  required Task task,
  required CreateTaskState state,
}) {
  if (state.getTaskModel?.canStartTimer == true) {
    return true;
  }

  final LoginResponse? user = AuthLocalStorage.getUser();
  if (user == null) return false;

  final role = user.role.toUpperCase();
  if (role == 'ADMIN' || role == 'SUPER_ADMIN') {
    return true;
  }

  final currentUserId = user.userId.trim().toLowerCase();
  final currentEmpId = (user.employeeId ?? '').trim().toLowerCase();
  final currentAdminId = (user.adminId ?? '').trim().toLowerCase();
  final currentName = (user.loginUserName ?? '').trim().toLowerCase();
  final currentEmail = user.loginEmail.trim().toLowerCase();

  // 1. Task Owner / Creator Check
  final taskAdminId = task.adminId.trim().toLowerCase();
  final taskEmpId = (task.employeeId ?? '').trim().toLowerCase();
  final taskCreatedBy = task.createdBy.trim().toLowerCase();

  final bool isOwner =
      (currentAdminId.isNotEmpty && taskAdminId == currentAdminId) ||
      (currentUserId.isNotEmpty && taskAdminId == currentUserId) ||
      (currentEmpId.isNotEmpty && taskEmpId == currentEmpId) ||
      (currentName.isNotEmpty && taskCreatedBy == currentName) ||
      (currentEmail.isNotEmpty && taskCreatedBy == currentEmail);

  if (isOwner) return true;

  // 2. Assignee Check (assignedEmployees list on task)
  final bool isAssignedInTask = task.assignedEmployees.any((emp) {
    final empId = emp.employeeId.trim().toLowerCase();
    final empName = emp.name.trim().toLowerCase();
    return (currentEmpId.isNotEmpty && empId == currentEmpId) ||
        (currentUserId.isNotEmpty && empId == currentUserId) ||
        (currentName.isNotEmpty && empName == currentName);
  });

  if (isAssignedInTask) return true;

  // 3. Assignee Check (selectedAssignees list in state)
  final bool isAssignedInState = state.selectedAssignees.any((item) {
    final itemId = item.id.trim().toLowerCase();
    final itemName = item.name.replaceAll(' ✓', '').trim().toLowerCase();
    return (currentEmpId.isNotEmpty && itemId == currentEmpId) ||
        (currentUserId.isNotEmpty && itemId == currentUserId) ||
        (currentName.isNotEmpty && itemName == currentName);
  });

  if (isAssignedInState) return true;

  return false;
}

/// 🌟 Top Profile Banner Card (matches AllLeadDetailsScreen)
Widget buildTaskProfileHeader(
  BuildContext context,
  CreateTaskState state,
  String taskId,
) {
  final task = state.getTaskModel!.task;
  final statusColor = getTaskStatusColor(task.status);
  final priorityColor = getTaskPriorityColor(task.priority);

  String getInitials(String str) {
    if (str.trim().isEmpty) return '?';
    final parts = str.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  return Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: statusColor.withValues(alpha: 0.12),
              child: Text(
                getInitials(task.subject),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.subject.isEmpty ? 'Untitled Task' : task.subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                      height: 1.25,
                    ),
                  ),
                  if (task.relatedTo.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.business_center_rounded,
                          size: 13,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${task.relatedTo}${task.relatedToName.isNotEmpty ? ' · ${task.relatedToName}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        const SizedBox(height: 10),
        Row(
          children: [
            // Interactive Status Pill
            InkWell(
              onTap: () => showStatusChangerBottomSheet(
                context,
                taskId,
                task.status,
              ),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.3),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      getTaskStatusLabel(task.status),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: statusColor,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Priority Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
              decoration: BoxDecoration(
                color: priorityColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: priorityColor.withValues(alpha: 0.25),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.flag_rounded, size: 12, color: priorityColor),
                  const SizedBox(width: 4),
                  Text(
                    task.priority.isEmpty ? 'Medium' : task.priority,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: priorityColor,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Timer Active Indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: state.isTimerRunning
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: state.isTimerRunning
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF94A3B8),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    state.isTimerRunning ? 'Timer Active' : 'Idle',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: state.isTimerRunning
                          ? const Color(0xFF15803D)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// 📋 Bottom Sheet for Quick Status Changing
void showStatusChangerBottomSheet(
  BuildContext context,
  String taskId,
  String currentStatus,
) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Change Task Status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              ...taskStatusMap.entries.map((entry) {
                final apiValue = entry.key;
                final label = entry.value;
                final isSelected = currentStatus == apiValue;
                final color = getTaskStatusColor(apiValue);

                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    context
                        .read<CreateTaskBloc>()
                        .add(UpdatedStatusEvent(taskId, apiValue));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 13),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFEFF6FF)
                          : Colors.transparent,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? const Color(0xFF1D4ED8)
                                  : const Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF2563EB),
                            size: 18,
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}

/// 📱 Overview Tab
Widget buildOverviewTab(
  BuildContext context,
  CreateTaskState state,
  String taskId,
) {
  final task = state.getTaskModel!.task;

  final assigneeItems = buildAssigneeDropdownItems(
    allItems: state.assigneesList,
    selectedAssignees: state.selectedAssignees,
    selectedFollowers: state.selectedFollower,
  );

  final followerItems = buildFollowerDropdownItems(
    allItems: state.assigneesList,
    selectedFollowers: state.selectedFollower,
    selectedAssignees: state.selectedAssignees,
  );

  return ListView(
    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
    children: [
      // 1. Live Timer Card
      _buildTimerCard(context, state, task),

      const SizedBox(height: 16),

      // 2. Task Information Card
      TaskInformationCard(task: task),

      const SizedBox(height: 16),

      // 3. Assignees Section
      _buildAssigneeSection(context, state, task, assigneeItems),

      const SizedBox(height: 16),

      // 4. Followers Section
      _buildFollowerSection(context, state, task, followerItems),
    ],
  );
}

Widget _buildTimerCard(
  BuildContext context,
  CreateTaskState state,
  dynamic task,
) {
  final isRunning = state.isTimerRunning;
  final Task taskObject =
      task is Task ? task : state.getTaskModel!.task;
  final bool canControlTimer = canUserControlTimer(
    task: taskObject,
    state: state,
  );

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: isRunning ? const Color(0xFF86EFAC) : const Color(0xFFE2E8F0),
        width: 1.1,
      ),
      boxShadow: [
        BoxShadow(
          color: isRunning
              ? const Color(0xFF22C55E).withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.02),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isRunning
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.timer_rounded,
                size: 18,
                color: isRunning
                    ? const Color(0xFF16A34A)
                    : const Color(0xFF2563EB),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Time Tracking',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isRunning
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: isRunning
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF94A3B8),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isRunning ? 'Session Active' : 'Session Inactive',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isRunning
                          ? const Color(0xFF15803D)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Elapsed Time',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 2),
                Text(
                  formater(state.elapsedSeconds),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    fontFeatures: [FontFeature.tabularFigures()],
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: !canControlTimer
                  ? null
                  : () {
                      if (state.isTimerRunning) {
                        showStopTimerDialog(
                          context: context,
                          elapsedSeconds: state.elapsedSeconds,
                          onSubmit: (note) {
                            context
                                .read<CreateTaskBloc>()
                                .add(StopTaskTimerEvent(taskObject.taskId, note));
                          },
                        );
                      } else {
                        showStartSuccessDialog(
                          context: context,
                          onConfirm: () {
                            context
                                .read<CreateTaskBloc>()
                                .add(StartTaskTimerEvent(taskObject.taskId));
                          },
                        );
                      }
                    },
              icon: Icon(
                !canControlTimer
                    ? Icons.lock_outline_rounded
                    : (isRunning
                        ? Icons.stop_rounded
                        : Icons.play_arrow_rounded),
                size: 18,
              ),
              label: Text(isRunning ? 'Stop Timer' : 'Start Timer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isRunning
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFF1F5F9),
                disabledForegroundColor: const Color(0xFF94A3B8),
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: !canControlTimer
                      ? const BorderSide(color: Color(0xFFE2E8F0))
                      : BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        if (!canControlTimer) ...[
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: Color(0xFF94A3B8),
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Timer can only be started by the task owner or an assigned member.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

Widget _buildAssigneeSection(
  BuildContext context,
  CreateTaskState state,
  dynamic task,
  List<DropdownItem> items,
) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TaskActionCard(
        name: '1',
        title: 'Assignees',
        label: 'Add Assignee',
        emptyText: 'No assignee selected',
        items: items,
        selectedId: state.selectedAssignees.isNotEmpty
            ? state.selectedAssignees.first.id
            : '',
        edit: state.canEdit,
        onChanged: (item) {
          if (state.selectedAssignees.any((e) => e.id == item.id)) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${item.name} already added')),
            );
            return;
          }

          context.read<CreateTaskBloc>().add(AddAssigneeLocal(item));
          context.read<CreateTaskBloc>().add(
                AddAssigneeEvent(
                  taskId: task.taskId,
                  employeeIds: [item.id],
                ),
              );
        },
      ),
      if (state.selectedAssignees.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          children: state.selectedAssignees.map((item) {
            return assigneeRow(
              item: item,
              onRemove: () {
                context
                    .read<CreateTaskBloc>()
                    .add(RemoveAssigneeLocal(item.id));
              },
            );
          }).toList(),
        ),
      ],
    ],
  );
}

Widget _buildFollowerSection(
  BuildContext context,
  CreateTaskState state,
  dynamic task,
  List<DropdownItem> items,
) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TaskActionCard(
        edit: state.canEdit,
        name: '2',
        title: 'Followers',
        label: 'Add Follower',
        emptyText: 'No follower selected',
        items: items,
        selectedId: state.selectedFollower.isNotEmpty
            ? state.selectedFollower.first.id
            : '',
        onChanged: (item) {
          if (state.selectedFollower.any((e) => e.id == item.id)) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${item.name} already added as follower'),
              ),
            );
            return;
          }

          context.read<CreateTaskBloc>().add(AddFollowerLocal(item));
          context.read<CreateTaskBloc>().add(
                AddFollowerEvent(
                  taskId: task.taskId,
                  employeeIds: [item.id],
                ),
              );
        },
      ),
      if (state.selectedFollower.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          children: state.selectedFollower.map((item) {
            return assigneeRow(
              item: item,
              onRemove: () {
                context
                    .read<CreateTaskBloc>()
                    .add(RemoveFollowerLocal(item.id));
              },
            );
          }).toList(),
        ),
      ],
    ],
  );
}

/// ⏱️ Time Logs Tab
Widget buildTimeLogsTab(
  BuildContext context,
  CreateTaskState state,
  String taskId,
) {
  final logs = state.timeDetailsModel;
  final totalMinutes = logs.fold<int>(0, (sum, e) => sum + e.durationInMinutes);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  final formattedTotal = '${hours}h ${minutes}m';

  return RefreshIndicator(
    color: const Color(0xFF2563EB),
    onRefresh: () async {
      context.read<CreateTaskBloc>().add(TimerDetailsEvent(taskId: taskId));
    },
    child: ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
      children: [
        // Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.timer_rounded,
                  color: Color(0xFF2563EB),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Time Logged',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedTotal,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${logs.length} Sessions',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (logs.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(
                    Icons.history_toggle_off_rounded,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No Time Logs Yet',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Start tracking time on this task to view sessions here.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...logs.map((log) => _buildTimeLogItem(log)),
      ],
    ),
  );
}

Widget _buildTimeLogItem(TimeDetailsModel item) {
  final duration = _formatLogDuration(item.durationInMinutes);

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFFEFF6FF),
          child: Text(
            item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2563EB),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item.name.isEmpty ? 'Team Member' : item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Text(
                      duration,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
              if (item.endNote.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.endNote,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded,
                      size: 12, color: Color(0xFF94A3B8)),
                  const SizedBox(width: 4),
                  Text(
                    '${_formatDateTime(item.startTime)} · ${item.endTime != null ? _formatDateTime(item.endTime!) : 'In Progress'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

String _formatLogDuration(int minutes) {
  if (minutes <= 0) return '0 min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '$h hr';
  return '$h hr $m min';
}

String _formatDateTime(DateTime dt) {
  return DateFormat('dd MMM, hh:mm a').format(dt);
}

/// 💬 Comments Tab
Widget buildCommentsTab(
  BuildContext context,
  CreateTaskState state,
  String taskId,
) {
  return _TaskCommentsView(taskId: taskId, state: state);
}

class _TaskCommentsView extends StatefulWidget {
  final String taskId;
  final CreateTaskState state;

  const _TaskCommentsView({required this.taskId, required this.state});

  @override
  State<_TaskCommentsView> createState() => _TaskCommentsViewState();
}

class _TaskCommentsViewState extends State<_TaskCommentsView> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    context.read<CreateTaskBloc>().add(
          AddCommentEvent(
            taskId: widget.taskId,
            content: text,
            attachments: const [],
          ),
        );
    _commentController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final comments = widget.state.comments;

    return Column(
      children: [
        // Comments List
        Expanded(
          child: widget.state.isLoadingComments
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF2563EB)),
                )
              : comments.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No Comments Yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Start the discussion by posting the first comment below.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        return _buildCommentBubble(comment);
                      },
                    ),
        ),

        // Bottom Comment Input Box
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
            border: const Border(
              top: BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitComment(),
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Write a comment...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF94A3B8),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: widget.state.isAddingComment ? null : _submitComment,
                  icon: widget.state.isAddingComment
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCommentBubble(TaskComment comment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  comment.commentedBy.isNotEmpty
                      ? comment.commentedBy[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  comment.commentedBy.isEmpty
                      ? 'Team Member'
                      : comment.commentedBy,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              Text(
                _formatDateTime(comment.commentedAt),
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment.content.replaceAll(RegExp(r'<[^>]*>'), '').trim(),
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF334155),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// 📎 Attachments Tab
Widget buildAttachmentsTab(BuildContext context, String taskId) {
  return BlocBuilder<CommentBloc, CommentState>(
    builder: (context, commentState) {
      final attachments = commentState.serverAttachments;

      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          // Upload Actions Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Upload Attachment',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildUploadButton(
                      context: context,
                      icon: Icons.image_rounded,
                      label: 'Gallery',
                      color: const Color(0xFF2563EB),
                      onTap: () => context.read<CommentBloc>().add(
                            PickAttachmentEvent(
                              AttachmentPickerType.gallery,
                              taskId,
                            ),
                          ),
                    ),
                    const SizedBox(width: 10),
                    _buildUploadButton(
                      context: context,
                      icon: Icons.camera_alt_rounded,
                      label: 'Camera',
                      color: const Color(0xFF16A34A),
                      onTap: () => context.read<CommentBloc>().add(
                            PickAttachmentEvent(
                              AttachmentPickerType.camera,
                              taskId,
                            ),
                          ),
                    ),
                    const SizedBox(width: 10),
                    _buildUploadButton(
                      context: context,
                      icon: Icons.picture_as_pdf_rounded,
                      label: 'PDF',
                      color: const Color(0xFFD97706),
                      onTap: () => context.read<CommentBloc>().add(
                            PickAttachmentEvent(
                              AttachmentPickerType.pdf,
                              taskId,
                            ),
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (commentState.loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: Color(0xFF2563EB)),
              ),
            )
          else if (attachments.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(
                      Icons.attachment_rounded,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No Attachments Found',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Upload photos or documents to attach them to this task.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            )
          else
            ...attachments.map((file) => _buildAttachmentCard(context, file)),
        ],
      );
    },
  );
}

Widget _buildUploadButton({
  required BuildContext context,
  required IconData icon,
  required String label,
  required Color color,
  required VoidCallback onTap,
}) {
  return Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildAttachmentCard(BuildContext context, dynamic file) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.insert_drive_file_rounded,
            color: Color(0xFF2563EB),
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                file.fileName ?? 'Attachment',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                file.fileType ?? 'File',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// 📊 Statistics Tab
Widget buildStatisticsTab(BuildContext context, CreateTaskState state) {
  return const SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(14, 4, 14, 24),
    child: WeeklyTimeCRMView(),
  );
}
