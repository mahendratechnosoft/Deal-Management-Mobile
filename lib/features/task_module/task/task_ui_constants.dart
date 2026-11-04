import 'package:flutter/material.dart';

Color getTaskStatusColor(String status) {
  final s = status.trim().toUpperCase();
  if (s == 'IN_PROGRESS' || s == 'IN PROGRESS') return const Color(0xFF2563EB); // Vibrant Blue
  if (s == 'COMPLETE' || s == 'COMPLETED') return const Color(0xFF16A34A); // Emerald Green
  if (s == 'TESTING') return const Color(0xFFD97706); // Amber
  if (s == 'AWAITING_FEEDBACK' || s == 'FEEDBACK' || s == 'AWAITING FEEDBACK') {
    return const Color(0xFF7C3AED); // Violet
  }
  if (s == 'NOT_STARTED' || s == 'NOT STARTED') return const Color(0xFF64748B); // Slate
  return const Color(0xFF64748B);
}

String getTaskStatusLabel(String status) {
  final s = status.trim().toUpperCase();
  if (s == 'IN_PROGRESS' || s == 'IN PROGRESS') return 'In Progress';
  if (s == 'COMPLETE' || s == 'COMPLETED') return 'Completed';
  if (s == 'TESTING') return 'Testing';
  if (s == 'AWAITING_FEEDBACK' || s == 'FEEDBACK' || s == 'AWAITING FEEDBACK') {
    return 'Feedback';
  }
  if (s == 'NOT_STARTED' || s == 'NOT STARTED') return 'Not Started';
  return status.replaceAll('_', ' ');
}

Color getTaskPriorityColor(String priority) {
  final p = priority.trim().toLowerCase();
  if (p == 'urgent') return const Color(0xFFB91C1C); // Deep Red
  if (p == 'high') return const Color(0xFFDC2626); // Red
  if (p == 'medium') return const Color(0xFFD97706); // Amber
  if (p == 'low') return const Color(0xFF0284C7); // Sky Blue
  return const Color(0xFF64748B); // Slate
}

const List<Map<String, String>> taskStatusFilterOptions = [
  {'label': 'All Tasks', 'value': 'All'},
  {'label': 'Not Started', 'value': 'NOT_STARTED'},
  {'label': 'In Progress', 'value': 'IN_PROGRESS'},
  {'label': 'Testing', 'value': 'TESTING'},
  {'label': 'Feedback', 'value': 'AWAITING_FEEDBACK'},
  {'label': 'Completed', 'value': 'COMPLETE'},
];

const List<String> taskPriorityFilterOptions = [
  'All',
  'Urgent',
  'High',
  'Medium',
  'Low',
];
