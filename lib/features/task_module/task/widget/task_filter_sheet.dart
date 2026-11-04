import 'package:dropdown_flutter/custom_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:xpertbiz/core/widgtes/custom_dropdown.dart' show DropdownItem;
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/task_module/task/bloc/task_state.dart';
import 'package:xpertbiz/features/task_module/task/data/repo/task_repo.dart';

void showTaskFilterBottomSheet({
  required BuildContext context,
  required TaskFilter currentFilter,
  required TaskRepository repository,
  required ValueChanged<TaskFilter> onApply,
  required VoidCallback onReset,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => TaskFilterSheet(
      initialFilter: currentFilter,
      repository: repository,
      onApply: onApply,
      onReset: onReset,
    ),
  );
}

class TaskFilterSheet extends StatefulWidget {
  final TaskFilter initialFilter;
  final TaskRepository repository;
  final ValueChanged<TaskFilter> onApply;
  final VoidCallback onReset;

  const TaskFilterSheet({
    super.key,
    required this.initialFilter,
    required this.repository,
    required this.onApply,
    required this.onReset,
  });

  @override
  State<TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<TaskFilterSheet> {
  late String _selectedListType;
  late String _selectedStatus;
  late String _selectedPriority;
  String? _selectedAssigneeId;
  String? _selectedAssigneeName;
  String? _selectedRelatedTo;
  String? _selectedRelatedToId;
  String? _selectedRelatedToName;

  List<DropdownItem> _employees = [];
  bool _isLoadingEmployees = true;

  List<DropdownItem> _relatedRecords = [];
  bool _isLoadingRelatedRecords = false;

  static const List<DropdownItem> _listTypeDropdownItems = [
    DropdownItem(id: 'all', name: 'All'),
    DropdownItem(id: 'assigned', name: 'Assigned'),
    DropdownItem(id: 'own', name: 'Own'),
    DropdownItem(id: 'follower', name: 'Follower'),
  ];

  static const List<DropdownItem> _statusDropdownItems = [
    DropdownItem(id: 'All', name: 'All'),
    DropdownItem(id: 'NOT_STARTED', name: 'Not Started'),
    DropdownItem(id: 'IN_PROGRESS', name: 'In Progress'),
    DropdownItem(id: 'TESTING', name: 'Testing'),
    DropdownItem(id: 'AWAITING_FEEDBACK', name: 'Feedback'),
    DropdownItem(id: 'COMPLETE', name: 'Completed'),
  ];

  static const List<DropdownItem> _priorityDropdownItems = [
    DropdownItem(id: 'All', name: 'All'),
    DropdownItem(id: 'Low', name: 'Low'),
    DropdownItem(id: 'Medium', name: 'Medium'),
    DropdownItem(id: 'High', name: 'High'),
    DropdownItem(id: 'Urgent', name: 'Urgent'),
  ];

  static const List<String> _relatedToOptions = [
    'None',
    'Lead',
    'Customer',
    'Proposal',
    'Proforma',
    'Invoice',
    'Project',
    'Ticket',
  ];

  CustomDropdownDecoration _dropdownDecoration() {
    return CustomDropdownDecoration(
      closedFillColor: Colors.white,
      closedBorder: Border.all(
        color: const Color(0xFFCBD5E1),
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

  Widget _buildDropdownLoading() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Center(
        child: SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF2563EB),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _selectedListType = widget.initialFilter.listType.toLowerCase();
    _selectedStatus = widget.initialFilter.status;
    _selectedPriority = widget.initialFilter.priority;
    _selectedAssigneeId = widget.initialFilter.assignEmployeeId;
    _selectedAssigneeName = widget.initialFilter.assignEmployeeName;
    _selectedRelatedTo = widget.initialFilter.relatedTo ?? 'None';
    _selectedRelatedToId = widget.initialFilter.relatedToId;
    _selectedRelatedToName = widget.initialFilter.relatedToName;

    _loadEmployees();
    if (_selectedRelatedTo != null &&
        _selectedRelatedTo != 'None' &&
        _selectedRelatedTo != 'All') {
      _loadRelatedRecords(_selectedRelatedTo!);
    }
  }

  Future<void> _loadEmployees() async {
    final employees = await widget.repository.getEmployees();
    if (mounted) {
      setState(() {
        _employees = employees;
        _isLoadingEmployees = false;
      });
    }
  }

  Future<void> _loadRelatedRecords(String relatedTo) async {
    setState(() => _isLoadingRelatedRecords = true);
    final records = await widget.repository.getRelatedRecords(relatedTo);
    if (mounted) {
      setState(() {
        _relatedRecords = records;
        _isLoadingRelatedRecords = false;
      });
    }
  }

  void _onRelatedToChanged(String newRelatedTo) {
    if (_selectedRelatedTo == newRelatedTo) return;
    setState(() {
      _selectedRelatedTo = newRelatedTo;
      _selectedRelatedToId = null;
      _selectedRelatedToName = null;
      _relatedRecords = [];
    });

    if (newRelatedTo != 'None') {
      _loadRelatedRecords(newRelatedTo);
    }
  }

  void _resetAll() {
    setState(() {
      _selectedListType = 'all';
      _selectedStatus = 'All';
      _selectedPriority = 'All';
      _selectedAssigneeId = null;
      _selectedAssigneeName = null;
      _selectedRelatedTo = 'None';
      _selectedRelatedToId = null;
      _selectedRelatedToName = null;
      _relatedRecords = [];
    });
  }

  void _apply() {
    String? effectiveAssigneeId = _selectedAssigneeId;
    String? effectiveAssigneeName = _selectedAssigneeName;

    if (_selectedListType == 'own') {
      effectiveAssigneeId = null;
      effectiveAssigneeName = null;
    } else if (_selectedListType == 'assigned' &&
        (effectiveAssigneeId == null || effectiveAssigneeId.isEmpty)) {
      final LoginResponse? user = AuthLocalStorage.getUser();
      final currentId =
          (user?.employeeId != null && user!.employeeId!.isNotEmpty)
              ? user.employeeId!
              : (user?.userId ?? '');
      if (currentId.isNotEmpty) {
        effectiveAssigneeId = currentId;
        effectiveAssigneeName = user?.loginUserName ?? 'Me';
      }
    }

    final newFilter = widget.initialFilter.copyWith(
      listType: _selectedListType,
      status: _selectedStatus,
      priority: _selectedPriority,
      assignEmployeeId: effectiveAssigneeId,
      assignEmployeeName: effectiveAssigneeName,
      clearAssignee:
          effectiveAssigneeId == null || effectiveAssigneeId.isEmpty,
      relatedTo: (_selectedRelatedTo == null || _selectedRelatedTo == 'None')
          ? null
          : _selectedRelatedTo,
      clearRelatedTo:
          _selectedRelatedTo == null || _selectedRelatedTo == 'None',
      relatedToId: _selectedRelatedToId,
      relatedToName: _selectedRelatedToName,
      clearRelatedRecord:
          _selectedRelatedToId == null || _selectedRelatedToId!.isEmpty,
    );

    widget.onApply(newFilter);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final assigneeOptions = [
      const DropdownItem(id: '', name: 'Select Employee'),
      ..._employees,
    ];

    final recordOptions = [
      DropdownItem(
        id: '',
        name: 'Select ${_selectedRelatedTo ?? ''} Record',
      ),
      ..._relatedRecords,
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header ─────────────────────────────────
          _buildHeader(),

          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // ── Scrollable Dropdowns Body ──────────────
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. List Type Dropdown
                  _buildFieldLabel('List Type'),
                  DropdownFlutter<DropdownItem>(
                    key: ValueKey('filter_list_type_$_selectedListType'),
                    initialItem: _listTypeDropdownItems.firstWhere(
                      (item) => item.id == _selectedListType,
                      orElse: () => _listTypeDropdownItems.first,
                    ),
                    decoration: _dropdownDecoration(),
                    hintText: 'Select List Type',
                    items: _listTypeDropdownItems,
                    onChanged: (item) {
                      if (item != null) {
                        setState(() => _selectedListType = item.id);
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  // 2. Status Dropdown
                  _buildFieldLabel('Status'),
                  DropdownFlutter<DropdownItem>(
                    key: ValueKey('filter_status_$_selectedStatus'),
                    initialItem: _statusDropdownItems.firstWhere(
                      (item) => item.id == _selectedStatus,
                      orElse: () => _statusDropdownItems.first,
                    ),
                    decoration: _dropdownDecoration(),
                    hintText: 'Select Status',
                    items: _statusDropdownItems,
                    onChanged: (item) {
                      if (item != null) {
                        setState(() => _selectedStatus = item.id);
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  // 3. Priority Dropdown
                  _buildFieldLabel('Priority'),
                  DropdownFlutter<DropdownItem>(
                    key: ValueKey('filter_priority_$_selectedPriority'),
                    initialItem: _priorityDropdownItems.firstWhere(
                      (item) =>
                          item.id.toLowerCase() ==
                          _selectedPriority.toLowerCase(),
                      orElse: () => _priorityDropdownItems.first,
                    ),
                    decoration: _dropdownDecoration(),
                    hintText: 'Select Priority',
                    items: _priorityDropdownItems,
                    onChanged: (item) {
                      if (item != null) {
                        setState(() => _selectedPriority = item.id);
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  // 4. Assigned To Dropdown (Default: 'Select Employee')
                  _buildFieldLabel('Assigned To'),
                  _isLoadingEmployees
                      ? _buildDropdownLoading()
                      : DropdownFlutter<DropdownItem>(
                          key: ValueKey(
                              'filter_assignee_${_selectedAssigneeId}_${assigneeOptions.length}'),
                          initialItem: assigneeOptions.firstWhere(
                            (item) =>
                                item.id == (_selectedAssigneeId ?? ''),
                            orElse: () => assigneeOptions.first,
                          ),
                          decoration: _dropdownDecoration(),
                          hintText: 'Select Employee',
                          items: assigneeOptions,
                          onChanged: (item) {
                            if (item != null) {
                              setState(() {
                                _selectedAssigneeId =
                                    item.id.isNotEmpty ? item.id : null;
                                _selectedAssigneeName =
                                    item.id.isNotEmpty ? item.name : null;
                              });
                            }
                          },
                        ),

                  const SizedBox(height: 16),

                  // 5. Related To Dropdown
                  _buildFieldLabel('Related To'),
                  DropdownFlutter<String>(
                    key: ValueKey('filter_related_to_$_selectedRelatedTo'),
                    initialItem: _selectedRelatedTo ?? 'None',
                    decoration: _dropdownDecoration(),
                    hintText: 'Select Related To',
                    items: _relatedToOptions,
                    onChanged: (val) {
                      if (val != null) {
                        _onRelatedToChanged(val);
                      }
                    },
                  ),

                  // 6. Related Record Dropdown (Dynamic when Related To != 'None')
                  if (_selectedRelatedTo != null &&
                      _selectedRelatedTo != 'None') ...[
                    const SizedBox(height: 16),
                    _buildFieldLabel(
                        'Select ${_selectedRelatedTo!} Record'),
                    _isLoadingRelatedRecords
                        ? _buildDropdownLoading()
                        : DropdownFlutter<DropdownItem>(
                            key: ValueKey(
                                'filter_record_${_selectedRelatedToId}_${recordOptions.length}'),
                            initialItem: recordOptions.firstWhere(
                              (item) =>
                                  item.id ==
                                  (_selectedRelatedToId ?? ''),
                              orElse: () => recordOptions.first,
                            ),
                            decoration: _dropdownDecoration(),
                            hintText:
                                'Select ${_selectedRelatedTo!} Record',
                            items: recordOptions,
                            onChanged: (item) {
                              if (item != null) {
                                setState(() {
                                  _selectedRelatedToId = item.id.isNotEmpty
                                      ? item.id
                                      : null;
                                  _selectedRelatedToName =
                                      item.id.isNotEmpty ? item.name : null;
                                });
                              }
                            },
                          ),
                  ],

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // ── Sticky Bottom Action Bar ────────────────
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Filter Tasks',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _resetAll,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Reset',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: Color(0xFF64748B),
                ),
                onPressed: () => Navigator.of(context).pop(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: OutlinedButton(
              onPressed: _resetAll,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Reset All',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF475569),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _apply,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Apply Filters',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
