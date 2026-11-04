import 'package:flutter/material.dart';
import 'package:xpertbiz/core/widgtes/custom_dropdown.dart';
import '../../create_task/model/assign_model.dart';

String statusLable(String? apiStatus) {
  if (apiStatus == null) return 'Not started';
  return taskStatusMap[apiStatus] ?? 'Not started';
}

Widget infoRow({required String title, required String value}) {
  return Row(
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF64748B),
        ),
      ),
      const Spacer(),
      Text(
        value,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
      ),
    ],
  );
}

String formater(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;

  return '${h.toString().padLeft(2, '0')}:'
      '${m.toString().padLeft(2, '0')}:'
      '${s.toString().padLeft(2, '0')}';
}

Widget assigneeRow({
  required DropdownItem item,
  required VoidCallback onRemove,
}) {
  final initials = _getInitials(item.name);

  return Container(
    margin: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
    padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
    decoration: BoxDecoration(
      color: const Color(0xFFEFF6FF),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFBFDBFE)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: const Color(0xFF2563EB),
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          item.name.replaceAll(' ✓', ''),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(width: 4),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onRemove,
          child: const Padding(
            padding: EdgeInsets.all(2),
            child: Icon(
              Icons.close_rounded,
              size: 14,
              color: Color(0xFF64748B),
            ),
          ),
        ),
      ],
    ),
  );
}

String _getInitials(String name) {
  final cleaned = name.replaceAll(' ✓', '').trim();
  if (cleaned.isEmpty) return '?';
  final parts = cleaned.split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

const Map<String, String> taskStatusMap = {
  'NOT_STARTED': 'Not started',
  'IN_PROGRESS': 'In progress',
  'TESTING': 'Testing',
  'AWAITING_FEEDBACK': 'Awaiting Feedback',
  'COMPLETE': 'Complete',
};

List<DropdownItem> buildAssigneeDropdownItems({
  required List<AssignModel> allItems,
  required List<DropdownItem> selectedAssignees,
  required List<DropdownItem> selectedFollowers,
}) {
  return allItems
      .where(
    (a) => !selectedFollowers.any((f) => f.id == a.employeeId),
  )
      .map((a) {
    final isSelected = selectedAssignees.any((s) => s.id == a.employeeId);

    return DropdownItem(
      id: a.employeeId,
      name: isSelected ? '${a.name} ✓' : a.name,
      displayName: isSelected ? '${a.name} ✓' : a.name,
      isSelected: isSelected,
    );
  }).toList();
}

List<DropdownItem> buildFollowerDropdownItems({
  required List<AssignModel> allItems,
  required List<DropdownItem> selectedFollowers,
  required List<DropdownItem> selectedAssignees,
}) {
  return allItems
      .where(
    (a) => !selectedAssignees.any((s) => s.id == a.employeeId),
  )
      .map((a) {
    final isSelected = selectedFollowers.any((s) => s.id == a.employeeId);

    return DropdownItem(
      id: a.employeeId,
      name: isSelected ? '${a.name} ✓' : a.name,
      displayName: isSelected ? '${a.name} ✓' : a.name,
      isSelected: isSelected,
    );
  }).toList();
}
