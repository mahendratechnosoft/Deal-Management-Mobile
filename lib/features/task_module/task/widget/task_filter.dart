import 'package:flutter/material.dart';
import 'package:xpertbiz/features/task_module/task/bloc/task_state.dart';
import 'package:xpertbiz/features/task_module/task/data/repo/task_repo.dart';
import '../task_ui_constants.dart';
import 'task_filter_sheet.dart';

class TaskFilterBar extends StatefulWidget {
  final TaskFilter filter;
  final TaskListSuccess state;
  final TaskRepository repository;
  final ValueChanged<String> onSearch;
  final ValueChanged<TaskFilter> onApplyFilter;
  final VoidCallback onResetFilter;

  const TaskFilterBar({
    super.key,
    required this.filter,
    required this.state,
    required this.repository,
    required this.onSearch,
    required this.onApplyFilter,
    required this.onResetFilter,
  });

  @override
  State<TaskFilterBar> createState() => _TaskFilterBarState();
}

class _TaskFilterBarState extends State<TaskFilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.filter.search);
  }

  @override
  void didUpdateWidget(covariant TaskFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter.search != oldWidget.filter.search &&
        widget.filter.search != _searchController.text) {
      _searchController.text = widget.filter.search;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    widget.onSearch('');
  }

  void _openFilterSheet() {
    showTaskFilterBottomSheet(
      context: context,
      currentFilter: widget.filter,
      repository: widget.repository,
      onApply: widget.onApplyFilter,
      onReset: widget.onResetFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasActive = widget.filter.hasActiveFilters;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔍 Search Bar + Filter Button Row
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    controller: _searchController,
                    onChanged: widget.onSearch,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search tasks by title, assignee...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: Color(0xFF64748B),
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: _clearSearch,
                            )
                          : null,
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // 🎛️ Filter Button
              InkWell(
                onTap: _openFilterSheet,
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: hasActive
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: hasActive
                          ? const Color(0xFF2563EB)
                          : const Color(0xFFE2E8F0),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 19,
                        color: hasActive
                            ? Colors.white
                            : const Color(0xFF475569),
                      ),
                      if (hasActive) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${widget.filter.activeFilterCount}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),

          // 🏷️ Active Filter Chips Row (appears only when filters are active)
          if (hasActive) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // 1. List Type Chip
                  if (widget.filter.listType.toLowerCase() != 'all' &&
                      widget.filter.listType.isNotEmpty)
                    _buildActiveChip(
                      label: 'Type: ${widget.filter.listType.toUpperCase()}',
                      onRemove: () {
                        widget.onApplyFilter(
                          widget.filter.copyWith(listType: 'all'),
                        );
                      },
                    ),

                  // 2. Status Chip
                  if (widget.filter.status != 'All' &&
                      widget.filter.status.isNotEmpty)
                    _buildActiveChip(
                      label:
                          'Status: ${getTaskStatusLabel(widget.filter.status)}',
                      color: getTaskStatusColor(widget.filter.status),
                      onRemove: () {
                        widget.onApplyFilter(
                          widget.filter.copyWith(status: 'All'),
                        );
                      },
                    ),

                  // 3. Priority Chip
                  if (widget.filter.priority != 'All' &&
                      widget.filter.priority.isNotEmpty)
                    _buildActiveChip(
                      label: 'Priority: ${widget.filter.priority}',
                      color: getTaskPriorityColor(widget.filter.priority),
                      onRemove: () {
                        widget.onApplyFilter(
                          widget.filter.copyWith(priority: 'All'),
                        );
                      },
                    ),

                  // 4. Assignee Chip
                  if (widget.filter.assignEmployeeId != null &&
                      widget.filter.assignEmployeeId!.isNotEmpty)
                    _buildActiveChip(
                      label:
                          'Assignee: ${widget.filter.assignEmployeeName ?? 'Selected'}',
                      onRemove: () {
                        widget.onApplyFilter(
                          widget.filter.copyWith(clearAssignee: true),
                        );
                      },
                    ),

                  // 5. Related To Chip
                  if (widget.filter.relatedTo != null &&
                      widget.filter.relatedTo!.isNotEmpty &&
                      widget.filter.relatedTo != 'None' &&
                      widget.filter.relatedTo != 'All')
                    _buildActiveChip(
                      label: widget.filter.relatedToName != null &&
                              widget.filter.relatedToName!.isNotEmpty
                          ? '${widget.filter.relatedTo}: ${widget.filter.relatedToName}'
                          : 'Related: ${widget.filter.relatedTo}',
                      onRemove: () {
                        widget.onApplyFilter(
                          widget.filter.copyWith(clearRelatedTo: true),
                        );
                      },
                    ),

                  // 6. Clear All
                  TextButton(
                    onPressed: widget.onResetFilter,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Clear all',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveChip({
    required String label,
    required VoidCallback onRemove,
    Color? color,
  }) {
    final chipColor = color ?? const Color(0xFF2563EB);

    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: chipColor.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: chipColor,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            child: Icon(
              Icons.close_rounded,
              size: 13,
              color: chipColor,
            ),
          ),
        ],
      ),
    );
  }
}
