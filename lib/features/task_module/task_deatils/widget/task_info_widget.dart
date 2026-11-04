import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/core/widgtes/custom_dropdown.dart';
import '../../edit_task/model/get_task_model.dart';

/// ---------------- MODERN TASK INFO CARD ----------------

class TaskInformationCard extends StatelessWidget {
  final Task task;
  const TaskInformationCard({super.key, required this.task});

  String _formatDateString(DateTime? date) {
    if (date == null) return 'Not set';
    return DateFormat('dd MMM yyyy').format(date);
  }

  bool _isDueDateOverdue(DateTime? due) {
    if (due == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(due.year, due.month, due.day);
    return today.isAfter(target);
  }

  @override
  Widget build(BuildContext context) {
    final bool overdue = _isDueDateOverdue(task.endDate);

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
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
                  child: const Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Task Information',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Timeline, budget and assignment details',
                        style: TextStyle(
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

          // Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dates Row
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.play_circle_outline_rounded,
                        label: 'Start Date',
                        value: _formatDateString(task.startDate),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoTile(
                        icon: overdue
                            ? Icons.warning_amber_rounded
                            : Icons.event_available_rounded,
                        label: 'Due Date',
                        value: _formatDateString(task.endDate),
                        valueColor: overdue
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF0F172A),
                        isOverdue: overdue,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Rates Row
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.attach_money_rounded,
                        label: 'Hourly Rate',
                        value: '\$${task.hourlyRate.toStringAsFixed(2)}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.timelapse_rounded,
                        label: 'Estimated Hours',
                        value: '${task.estimatedHours} hrs',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Related To & Created By
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.link_rounded,
                        label: 'Related To',
                        value: task.relatedTo.isNotEmpty
                            ? '${task.relatedTo} · ${task.relatedToName}'
                            : 'None',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.person_outline_rounded,
                        label: 'Created By',
                        value: task.createdBy.isNotEmpty
                            ? task.createdBy
                            : 'Admin',
                      ),
                    ),
                  ],
                ),

                if (task.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      task.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final bool isOverdue;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.isOverdue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isOverdue ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isOverdue ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 13,
                color: isOverdue ? const Color(0xFFDC2626) : const Color(0xFF64748B),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: isOverdue
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

/// ---------------- MODERN ACTION CARD ----------------

class TaskActionCard extends StatelessWidget {
  final String title;
  final String emptyText;
  final String name;
  final String label;
  final List<DropdownItem> items;
  final String selectedId;
  final bool edit;
  final Function(DropdownItem) onChanged;

  const TaskActionCard({
    super.key,
    required this.title,
    required this.edit,
    required this.name,
    required this.emptyText,
    required this.label,
    required this.items,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    DropdownItem? currentValue;
    if (selectedId.isNotEmpty) {
      try {
        currentValue = items.firstWhere((e) => e.id == selectedId);
      } catch (_) {
        currentValue = null;
      }
    }

    final isAssignee = name == '1';

    return Container(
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
                    color: isAssignee
                        ? const Color(0xFFEFF6FF)
                        : const Color(0xFFF5F3FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isAssignee
                        ? Icons.group_rounded
                        : Icons.visibility_rounded,
                    size: 20,
                    color: isAssignee
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF7C3AED),
                  ),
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
                        isAssignee
                            ? 'Assign team members responsible for this task'
                            : 'Followers stay updated on task activity',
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
            child: CustomDropdown<DropdownItem>(
              showLabel: true,
              labelText: label,
              enabled: edit,
              items: items,
              value: currentValue,
              onChanged: (value) {
                if (value != null && value.id.isNotEmpty) {
                  onChanged(value);
                }
              },
              itemLabel: (item) => item.name,
            ),
          ),
        ],
      ),
    );
  }
}
