import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import '../../task_ui_constants.dart';

class TaskCard extends StatelessWidget {
  final String id;
  final String title;
  final String status;
  final String priority;
  final String startDate;
  final String endDate;
  final String assignee;
  final String? relatedTo;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  final bool? enable;
  final bool? canEdit;
  final EdgeInsetsGeometry? margin;

  const TaskCard({
    super.key,
    required this.title,
    required this.id,
    required this.status,
    required this.priority,
    required this.startDate,
    required this.endDate,
    required this.assignee,
    this.relatedTo,
    this.onEdit,
    this.enable,
    this.canEdit,
    this.onDelete,
    this.onTap,
    this.margin,
  });

  String _getInitials(String text) {
    if (text.trim().isEmpty) return '?';
    final parts = text.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final LoginResponse? user = AuthLocalStorage.getUser();
    final bool userCanDelete = enable ?? (user?.moduleAccess.taskDelete ?? false);
    final bool userCanEdit = canEdit ?? (user?.moduleAccess.taskEdit ?? true);

    final statusColor = getTaskStatusColor(status);
    final priorityColor = getTaskPriorityColor(priority);
    final bool overdue = isOverdue(endDate);
    final Color dueDateColor = overdue ? const Color(0xFFDC2626) : const Color(0xFF64748B);

    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 12),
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(isTablet ? 16 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Avatar + Title & Related To + Status Pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: statusColor.withValues(alpha: 0.12),
                      child: Text(
                        _getInitials(title),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.isEmpty ? 'Untitled Task' : title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.2,
                              height: 1.25,
                            ),
                          ),
                          if (relatedTo != null && relatedTo!.trim().isNotEmpty) ...[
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
                                    relatedTo!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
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
                    ),
                    const SizedBox(width: 8),
                    _StatusChip(status: status, color: statusColor),
                  ],
                ),

                const SizedBox(height: 12),

                // Info Badges Row
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    // Priority Badge
                    _PriorityBadge(priority: priority, color: priorityColor),

                    // Assignee Badge
                    if (assignee.isNotEmpty)
                      _InfoBadge(
                        icon: Icons.person_rounded,
                        text: assignee,
                      ),

                    // Dates Badges
                    if (startDate.isNotEmpty)
                      _InfoBadge(
                        icon: Icons.play_circle_outline_rounded,
                        text: startDate,
                      ),
                    if (endDate.isNotEmpty)
                      _InfoBadge(
                        icon: overdue
                            ? Icons.warning_amber_rounded
                            : Icons.event_available_rounded,
                        text: overdue ? '$endDate (Overdue)' : endDate,
                        textColor: dueDateColor,
                        iconColor: dueDateColor,
                        bgColor: overdue
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFF8FAFC),
                        borderColor: overdue
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFE2E8F0),
                      ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 8),

                // Bottom Row: Status indicator & Actions
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      getTaskStatusLabel(status),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                    const Spacer(),
                    if (userCanEdit && onEdit != null)
                      Material(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: onEdit,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 7, vertical: 6),
                            child: Icon(Icons.edit_outlined,
                                size: 14, color: Color(0xFF334155)),
                          ),
                        ),
                      ),
                    if (userCanDelete && onDelete != null) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: onDelete,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 7, vertical: 6),
                            child: Icon(Icons.delete_outline_rounded,
                                size: 14, color: Color(0xFFDC2626)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  final Color color;

  const _StatusChip({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            getTaskStatusLabel(status),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final String priority;
  final Color color;

  const _PriorityBadge({required this.priority, required this.color});

  @override
  Widget build(BuildContext context) {
    final label = priority.isEmpty ? 'Medium' : priority;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_rounded, size: 12, color: color),
          const SizedBox(width: 4),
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
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? textColor;
  final Color? iconColor;
  final Color? bgColor;
  final Color? borderColor;

  const _InfoBadge({
    required this.icon,
    required this.text,
    this.textColor,
    this.iconColor,
    this.bgColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor ?? const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: borderColor ?? const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor ?? const Color(0xFF64748B)),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: textColor ?? const Color(0xFF475569),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool isOverdue(String endDate) {
  if (endDate.trim().isEmpty) return false;
  try {
    final cleaned = endDate.trim();
    final formatter = DateFormat('dd MMM yyyy', 'en_US');
    final parsed = formatter.parseStrict(cleaned);
    final end = DateTime(parsed.year, parsed.month, parsed.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.isAfter(end);
  } catch (_) {
    return false;
  }
}
