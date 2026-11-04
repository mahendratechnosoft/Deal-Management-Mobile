import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:xpertbiz/core/utils/validators.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/app_drop_down.dart';
import 'package:xpertbiz/core/widgtes/app_snackbar.dart';
import 'package:xpertbiz/core/widgtes/app_text_field.dart';
import 'package:xpertbiz/core/widgtes/custom_date_picker.dart';
import 'package:xpertbiz/core/widgtes/custom_dropdown.dart';
import 'package:xpertbiz/core/widgtes/skeleton_widget.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_bloc.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_event.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_state.dart';
import 'package:xpertbiz/features/task_module/create_task/model/request_task_update_model.dart';
import 'package:xpertbiz/features/task_module/task_deatils/screen/helper_widget.dart';
import 'task_edit_helper.dart';

class EditTask extends StatefulWidget {
  const EditTask({super.key});

  @override
  State<EditTask> createState() => _EditTaskState();
}

class _EditTaskState extends State<EditTask> {
  bool isEdit = true;
  late String currentUserRole;
  final formKey = GlobalKey<FormState>();

  final subjectController = TextEditingController();
  final hourlyRateController = TextEditingController();
  final estimateHoursController = TextEditingController();
  final descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = AuthLocalStorage.getUser();
    currentUserRole = user?.role ?? '';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final taskId = GoRouterState.of(context).extra as String;
      context.read<CreateTaskBloc>().add(GetTaskEvent(taskId: taskId));
    });
  }

  @override
  void dispose() {
    subjectController.dispose();
    hourlyRateController.dispose();
    estimateHoursController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void _onUpdate(BuildContext context, CreateTaskState state) {
    if (!formKey.currentState!.validate()) return;

    final task = state.getTaskModel!.task;
    final user = AuthLocalStorage.getUser();
    final time = DateTime.now();

    final payload = TaskUpdateRequest(
      taskId: task.taskId,
      adminId: task.adminId,
      subject: subjectController.text.trim(),
      startDate: formatDate(state.startDate),
      endDate: formatDate(state.dueDate),
      priority: state.priority,
      relatedTo: state.relatedTo,
      relatedToId: task.relatedToId,
      relatedToName: task.relatedToName,
      hourlyRate: double.tryParse(hourlyRateController.text) ?? 0,
      estimatedHours: double.tryParse(estimateHoursController.text) ?? 0,
      description: descriptionController.text.trim(),
      status: state.status,
      assignedEmployees: [
        Employee(
          employeeId: state.assignIdValue,
          name: state.assignNameValue,
        ),
      ],
      followersEmployees: state.followerId.isEmpty
          ? []
          : [
              Employee(
                employeeId: state.followerId,
                name: state.followerName,
              ),
            ],
      createdAt: time,
      createdBy: user!.loginUserName ?? 'NA',
      employeeId: user.employeeId ?? 'NA',
    );

    context.read<CreateTaskBloc>().add(
          UpdateTaskEvent(request: payload),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const CommonAppBar(title: 'Edit Task'),
      bottomNavigationBar: BlocBuilder<CreateTaskBloc, CreateTaskState>(
        builder: (context, state) {
          if (state.isLoading || state.getTaskModel == null) {
            return const SizedBox.shrink();
          }
          return _buildBottomActionBar(context, state);
        },
      ),
      body: BlocListener<CreateTaskBloc, CreateTaskState>(
        listener: (context, state) {
          if (state.taskUpdated) {
            AppSnackBar.show(
              type: SnackBarType.success,
              context,
              message: 'Task updated successfully',
            );
            GoRouter.of(context).pop(true);
          }

          if (state.errorMessage != null) {
            AppSnackBar.show(
              type: SnackBarType.error,
              context,
              message: state.errorMessage!,
            );
          }

          if (state.getTaskModel != null) {
            final task = state.getTaskModel!.task;
            subjectController.text = task.subject;
            hourlyRateController.text = task.hourlyRate.toString();
            estimateHoursController.text = task.estimatedHours.toString();
            descriptionController.text = task.description;
            isEdit = state.getTaskModel!.canEdit;
          }
        },
        child: BlocBuilder<CreateTaskBloc, CreateTaskState>(
          builder: (context, state) {
            if (state.isLoading || state.getTaskModel == null) {
              return SkeletonCard(
                isLoading: true,
                itemCount: 6,
                borderRadius: 16,
                padding: const EdgeInsets.all(16),
              );
            }

            return _buildForm(context, state);
          },
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, CreateTaskState state) {
    final task = state.getTaskModel!.task;
    final allEmployees = state.assigneesList;

    final relatedItems = [
      DropdownItem(id: 'Select', name: task.relatedToName),
      ...getAssigneeItems(state),
    ];

    final assigneList = buildEmployeeDropdown(
      allEmployees: allEmployees,
      excludeEmployeeId: state.followerId,
      placeholder: task.assignedEmployees.isNotEmpty
          ? task.assignedEmployees.first.name
          : 'Select Assignee',
    );

    final followerList = buildEmployeeDropdown(
      allEmployees: allEmployees,
      excludeEmployeeId: state.assignIdValue,
      placeholder: task.followersEmployees.isNotEmpty
          ? task.followersEmployees.first.name
          : 'Select Follower',
    );

    return Form(
      key: formKey,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Read-Only Warning Banner if restricted
            if (!isEdit) _buildReadOnlyBanner(),

            // Card 1: Task Information
            _buildSectionCard(
              icon: Icons.task_alt_rounded,
              title: 'Task Details',
              subtitle: 'Subject, status and priority level',
              children: [
                AppTextField(
                  hint: 'Enter task subject',
                  controller: subjectController,
                  showLabel: true,
                  labelText: 'Subject',
                  validator: (v) => Validators.required(v, 'Subject'),
                  isRequired: true,
                  enabled: isEdit,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: CommonDropdown<String>(
                        height: 52,
                        hintText: 'Status',
                        value: statusLable(task.status),
                        items: taskStatusMap.values.toList(),
                        enabled: isEdit,
                        showLabel: true,
                        labelText: 'Status',
                        onChanged: (value) {
                          if (value == null) return;
                          final apiValue = taskStatusMap.entries
                              .firstWhere((e) => e.value == value)
                              .key;
                          context
                              .read<CreateTaskBloc>()
                              .add(StatusEvent(apiValue));
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomDropdown<String>(
                        showLabel: true,
                        labelText: 'Priority',
                        items: const [
                          'Non selected',
                          'Low',
                          'Medium',
                          'High',
                          'Urgent',
                        ],
                        value: state.priority,
                        onChanged: isEdit
                            ? (value) {
                                if (value != null) {
                                  context
                                      .read<CreateTaskBloc>()
                                      .add(PriorityChange(value));
                                }
                              }
                            : null,
                        itemLabel: (item) => item,
                        enabled: isEdit,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Card 2: Schedule & Budget
            _buildSectionCard(
              icon: Icons.calendar_month_rounded,
              title: 'Schedule & Budget',
              subtitle: 'Timeline dates and estimated effort',
              children: [
                Row(
                  children: [
                    Expanded(
                      child: CustomDatePicker(
                        hintText: 'Start Date',
                        showLabel: true,
                        labelText: 'Start Date',
                        isRequired: true,
                        selectedDate: state.startDate,
                        errorText: 'Date is required',
                        onDateSelected: isEdit
                            ? (date) {
                                context
                                    .read<CreateTaskBloc>()
                                    .add(TaskStartDateChanged(date));
                              }
                            : null,
                        enabled: isEdit,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomDatePicker(
                        hintText: 'Due Date',
                        showLabel: true,
                        labelText: 'Due Date',
                        isRequired: true,
                        selectedDate: state.dueDate,
                        errorText: 'Date is required',
                        onDateSelected: isEdit
                            ? (date) {
                                context
                                    .read<CreateTaskBloc>()
                                    .add(TaskDueDateChanged(date));
                              }
                            : null,
                        enabled: isEdit,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        hint: '0.00',
                        controller: hourlyRateController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        labelText: 'Hourly Rate (\$)',
                        showLabel: true,
                        enabled: isEdit,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        hint: '0',
                        controller: estimateHoursController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        labelText: 'Estimate Hours',
                        showLabel: true,
                        enabled: isEdit,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Card 3: Association & Team
            _buildSectionCard(
              icon: Icons.group_work_rounded,
              title: 'Association & Team',
              subtitle: 'Related record and responsible team members',
              children: [
                CustomDropdown<String>(
                  showLabel: true,
                  labelText: 'Related To',
                  items: const [
                    'Non selected',
                    'Lead',
                    'Customer',
                    'Proposal',
                    'Proforma',
                    'Invoice',
                  ],
                  value: state.relatedTo,
                  onChanged: isEdit
                      ? (value) {
                          if (value != null) {
                            context
                                .read<CreateTaskBloc>()
                                .add(RelatedChange(value));
                            context
                                .read<CreateTaskBloc>()
                                .add(FetchListEvent(value: value));
                          }
                        }
                      : null,
                  itemLabel: (item) => item,
                ),
                if (state.relatedTo != 'Non selected') ...[
                  const SizedBox(height: 16),
                  CustomDropdown<DropdownItem>(
                    showLabel: true,
                    labelText: 'Select ${state.relatedTo}',
                    items: relatedItems,
                    value: relatedItems.firstWhere(
                      (item) => item.id == state.assignee,
                      orElse: () => relatedItems.first,
                    ),
                    onChanged: isEdit
                        ? (value) {
                            if (value != null) {
                              context
                                  .read<CreateTaskBloc>()
                                  .add(DependsLelatedtoEvent(value));
                            }
                          }
                        : null,
                    itemLabel: (item) => item.name,
                    enabled: isEdit,
                  ),
                ],
                const SizedBox(height: 16),
                CustomDropdown<DropdownItem>(
                  showLabel: true,
                  labelText: 'Assignee',
                  items: assigneList,
                  value: state.assignIdValue.isEmpty
                      ? assigneList.first
                      : assigneList.firstWhere(
                          (e) => e.id == state.assignIdValue,
                          orElse: () => assigneList.first,
                        ),
                  onChanged: isEdit
                      ? (value) {
                          if (value == null) return;
                          context.read<CreateTaskBloc>().add(
                                AssigneesDropDownEvent(
                                  id: value.id,
                                  name: value.name,
                                ),
                              );
                        }
                      : null,
                  itemLabel: (item) => item.name,
                  enabled: isEdit,
                ),
                const SizedBox(height: 16),
                CustomDropdown<DropdownItem>(
                  showLabel: true,
                  labelText: 'Follower',
                  items: followerList,
                  value: state.followerId.isEmpty
                      ? followerList.first
                      : followerList.firstWhere(
                          (e) => e.id == state.followerId,
                          orElse: () => followerList.first,
                        ),
                  onChanged: isEdit
                      ? (value) {
                          if (value == null) return;
                          context.read<CreateTaskBloc>().add(
                                FollowerChange(value.name, value.id),
                              );
                        }
                      : null,
                  itemLabel: (item) => item.name,
                  enabled: isEdit,
                ),
              ],
            ),

            // Card 4: Description
            _buildSectionCard(
              icon: Icons.description_rounded,
              title: 'Description',
              subtitle: 'Comprehensive instructions and scope',
              children: [
                AppTextField(
                  hint: 'Add detailed task description...',
                  controller: descriptionController,
                  maxLines: 4,
                  labelText: 'Task Description',
                  showLabel: true,
                  enabled: isEdit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadOnlyBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, size: 20, color: Color(0xFFD97706)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'You have read-only access. Form fields are disabled.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: const Color(0xFF2563EB)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context, CreateTaskState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF64748B),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            if (isEdit) ...[
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: state.isLoading ? null : () => _onUpdate(context, state),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: state.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Update Task',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
