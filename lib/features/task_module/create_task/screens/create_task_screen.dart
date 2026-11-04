import 'package:dropdown_flutter/custom_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:xpertbiz/core/utils/validators.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/app_snackbar.dart';
import 'package:xpertbiz/core/widgtes/app_text_field.dart';
import 'package:xpertbiz/core/widgtes/attchment_widget.dart';
import 'package:xpertbiz/core/widgtes/custom_date_picker.dart';
import 'package:xpertbiz/core/widgtes/custom_dropdown.dart' show DropdownItem;
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_event.dart';
import 'package:xpertbiz/features/task_module/create_task/bloc/create_task_state.dart';
import 'package:xpertbiz/features/task_module/create_task/model/request_model.dart';
import '../bloc/create_task_bloc.dart';

class CreateTask extends StatefulWidget {
  const CreateTask({super.key});

  @override
  State<CreateTask> createState() => _CreateTaskState();
}

class _CreateTaskState extends State<CreateTask> {
  final subjectController = TextEditingController();
  final hourlyRateController = TextEditingController();
  final estimateHoursController = TextEditingController();
  final descriptionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    context.read<CreateTaskBloc>().add(LoadAssigneesEvent());
  }

  @override
  void dispose() {
    subjectController.dispose();
    hourlyRateController.dispose();
    estimateHoursController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  CustomDropdownDecoration _dropdownDecoration({bool hasError = false}) {
    return CustomDropdownDecoration(
      closedFillColor: Colors.white,
      closedBorder: Border.all(
        color: hasError ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1),
        width: 1.1,
      ),
      closedBorderRadius: BorderRadius.circular(10),
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 13,
        fontWeight: FontWeight.w400,
      ),
      headerStyle: const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      listItemStyle: const TextStyle(
        color: Color(0xFF1E293B),
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildFieldLabel(String label, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 6),
      child: RichText(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF334155),
            fontWeight: FontWeight.w600,
          ),
          children: isRequired
              ? [
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ]
              : [],
        ),
      ),
    );
  }

  void _onSubmit(CreateTaskState state) {
    if (!_formKey.currentState!.validate()) return;

    if (state.startDate == null) {
      AppSnackBar.show(
        context,
        message: 'Start date is required',
        type: SnackBarType.error,
      );
      return;
    }
    if (state.dueDate == null) {
      AppSnackBar.show(
        context,
        message: 'Due date is required',
        type: SnackBarType.error,
      );
      return;
    }

    final request = CreateTaskRequest(
      task: Task(
        subject: subjectController.text.trim(),
        startDate: formatDate(state.startDate),
        endDate: formatDate(state.dueDate),
        priority: state.priority,
        relatedTo: state.relatedTo,
        relatedToId: state.assignee,
        relatedToName: state.relatedToId ?? '',
        hourlyRate:
            double.tryParse(hourlyRateController.text.trim()) ?? 0,
        estimatedHours:
            double.tryParse(estimateHoursController.text.trim()) ?? 0,
        description: descriptionController.text.trim(),
        assignedEmployees: [
          Employee(
            employeeId: state.assignIdValue,
            name: state.assignNameValue,
          )
        ],
        followersEmployees: [
          Employee(
            employeeId: state.followerId,
            name: state.followerName,
          )
        ],
      ),
      taskAttachments: state.attachments
          .map(
            (file) => TaskAttachment(
              fileName: file.name,
              contentType:
                  file.extension ?? 'application/octet-stream',
              data: '',
            ),
          )
          .toList(),
    );

    context.read<CreateTaskBloc>().add(
          SubmitCreateTask(request: request),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CreateTaskBloc, CreateTaskState>(
      listener: (context, state) {
        if (state.taskCreated) {
          AppSnackBar.show(
            type: SnackBarType.success,
            context,
            message: 'Task created successfully',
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
      },
      child: BlocBuilder<CreateTaskBloc, CreateTaskState>(
        builder: (context, state) {
          return Scaffold(
            backgroundColor: const Color(0xFFF8FAFC),
            appBar: const CommonAppBar(title: 'Create Task'),
            bottomNavigationBar: _buildBottomActionBar(state),
            body: state.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF2563EB)),
                  )
                : _buildForm(context, state),
          );
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, CreateTaskState state) {
    final assigneeDropdownItems = [
      DropdownItem(id: '', name: 'Select Assignee'),
      ...state.assigneesList
          .where((e) => e.employeeId != state.followerId)
          .map(
            (e) => DropdownItem(
              id: e.employeeId,
              name: e.name,
            ),
          ),
    ];

    final followerDropdownItems = [
      DropdownItem(id: '', name: 'Select Follower'),
      ...state.assigneesList
          .where((e) => e.employeeId != state.assignIdValue)
          .map(
            (e) => DropdownItem(
              id: e.employeeId,
              name: e.name,
            ),
          ),
    ];

    final assigneeItems = [
      DropdownItem(id: '', name: 'None selected'),
      ...getAssigneeItems(state),
    ];

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                  validator: (vl) => Validators.required(vl, 'Subject'),
                  isRequired: true,
                ),
                const SizedBox(height: 16),
                _buildFieldLabel('Priority'),
                DropdownFlutter<String>(
                  key: ValueKey('priority_${state.priority}'),
                  initialItem: const ['Low', 'Medium', 'High', 'Urgent']
                          .contains(state.priority)
                      ? state.priority
                      : null,
                  decoration: _dropdownDecoration(),
                  hintText: 'Select Priority',
                  items: const [
                    'Low',
                    'Medium',
                    'High',
                    'Urgent',
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      context
                          .read<CreateTaskBloc>()
                          .add(PriorityChange(value));
                    }
                  },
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
                        onDateSelected: (date) {
                          context
                              .read<CreateTaskBloc>()
                              .add(TaskStartDateChanged(date));
                        },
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
                        onDateSelected: (date) {
                          context
                              .read<CreateTaskBloc>()
                              .add(TaskDueDateChanged(date));
                        },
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
                _buildFieldLabel('Related To'),
                DropdownFlutter<String>(
                  key: ValueKey('related_to_${state.relatedTo}'),
                  initialItem: const [
                    'Non selected',
                    'Lead',
                    'Customer',
                    'Proposal',
                    'Proforma',
                    'Invoice',
                  ].contains(state.relatedTo)
                      ? state.relatedTo
                      : 'Non selected',
                  decoration: _dropdownDecoration(),
                  hintText: 'Select Related To',
                  items: const [
                    'Non selected',
                    'Lead',
                    'Customer',
                    'Proposal',
                    'Proforma',
                    'Invoice',
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      context
                          .read<CreateTaskBloc>()
                          .add(RelatedChange(value));
                      context
                          .read<CreateTaskBloc>()
                          .add(FetchListEvent(value: value));
                    }
                  },
                ),
                if (state.relatedTo != 'Non selected') ...[
                  const SizedBox(height: 16),
                  _buildFieldLabel('Select ${state.relatedTo}'),
                  DropdownFlutter<DropdownItem>(
                    key: ValueKey(
                        'record_${state.assignee}_${assigneeItems.length}'),
                    initialItem: assigneeItems.firstWhere(
                      (item) => item.id == state.assignee,
                      orElse: () => assigneeItems.first,
                    ),
                    decoration: _dropdownDecoration(),
                    hintText: 'Select ${state.relatedTo}',
                    items: assigneeItems,
                    onChanged: (value) {
                      if (value != null) {
                        context
                            .read<CreateTaskBloc>()
                            .add(DependsLelatedtoEvent(value));
                      }
                    },
                  ),
                ],
                const SizedBox(height: 16),
                _buildFieldLabel('Assignee'),
                DropdownFlutter<DropdownItem>(
                  key: ValueKey(
                      'assignee_${state.assignIdValue}_${assigneeDropdownItems.length}'),
                  initialItem: state.assignIdValue.isEmpty
                      ? assigneeDropdownItems.first
                      : assigneeDropdownItems.firstWhere(
                          (item) => item.id == state.assignIdValue,
                          orElse: () => assigneeDropdownItems.first,
                        ),
                  decoration: _dropdownDecoration(),
                  hintText: 'Select Assignee',
                  items: assigneeDropdownItems,
                  onChanged: (value) {
                    if (value == null) return;
                    context.read<CreateTaskBloc>().add(
                          AssigneesDropDownEvent(
                            id: value.id,
                            name: value.name,
                          ),
                        );
                  },
                ),
                const SizedBox(height: 16),
                _buildFieldLabel('Follower'),
                DropdownFlutter<DropdownItem>(
                  key: ValueKey(
                      'follower_${state.followerId}_${followerDropdownItems.length}'),
                  initialItem: state.followerId.isEmpty
                      ? followerDropdownItems.first
                      : followerDropdownItems.firstWhere(
                          (item) => item.id == state.followerId,
                          orElse: () => followerDropdownItems.first,
                        ),
                  decoration: _dropdownDecoration(),
                  hintText: 'Select Follower',
                  items: followerDropdownItems,
                  onChanged: (value) {
                    if (value == null) return;
                    context.read<CreateTaskBloc>().add(
                          FollowerChange(
                            value.name,
                            value.id,
                          ),
                        );
                  },
                ),
              ],
            ),

            // Card 4: Description & Attachments
            _buildSectionCard(
              icon: Icons.description_rounded,
              title: 'Description & Attachments',
              subtitle: 'Comprehensive instructions and reference documents',
              children: [
                AppTextField(
                  hint: 'Add detailed task description...',
                  controller: descriptionController,
                  maxLines: 4,
                  labelText: 'Task Description',
                  showLabel: true,
                  isRequired: false,
                  minLength: 0,
                  maxLength: 500,
                ),
                const SizedBox(height: 16),
                AttachmentPicker(
                  maxFiles: 4,
                  maxFileSizeMB: 5,
                  allowedExtensions: const [
                    'pdf',
                    'doc',
                    'docx',
                    'txt',
                    'jpg',
                    'jpeg',
                    'png'
                  ],
                  onFilesChanged: (files) {
                    context
                        .read<CreateTaskBloc>()
                        .add(AttachmentsChanged(files));
                  },
                ),
              ],
            ),
          ],
        ),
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

  Widget _buildBottomActionBar(CreateTaskState state) {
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
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: state.isLoading ? null : () => _onSubmit(state),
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
                        'Create Task',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String formatDate(DateTime? date) {
  if (date == null) return '';
  return "${date.year.toString().padLeft(4, '0')}-"
      "${date.month.toString().padLeft(2, '0')}-"
      "${date.day.toString().padLeft(2, '0')}";
}

List<DropdownItem> getAssigneeItems(CreateTaskState state) {
  switch (state.relatedTo) {
    case 'Lead':
      return state.leadList
          .where((e) => e.clientName.trim().isNotEmpty)
          .map((e) => DropdownItem(id: e.leadId, name: e.clientName))
          .toList();

    case 'Customer':
      return state.customerList
          .where((e) => e.companyName.trim().isNotEmpty)
          .map((e) => DropdownItem(id: e.id, name: e.companyName))
          .toList();

    case 'Proforma':
      return state.proformList
          .where((e) => e.formatedProformaInvoiceNumber.trim().isNotEmpty)
          .map((e) => DropdownItem(
              id: e.proformaInvoiceId, name: e.formatedProformaInvoiceNumber))
          .toList();

    case 'Proposal':
      return state.proposalList
          .where((e) => e.formatedProposalNumber.trim().isNotEmpty)
          .map((e) =>
              DropdownItem(id: e.proposalId, name: e.formatedProposalNumber))
          .toList();

    case 'Invoice':
      return state.invoiceList
          .where((e) => e.formatedInvoiceNumber.trim().isNotEmpty)
          .map((e) =>
              DropdownItem(id: e.invoiceId, name: e.formatedInvoiceNumber))
          .toList();

    default:
      return [];
  }
}
