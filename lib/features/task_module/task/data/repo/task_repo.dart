import 'dart:convert';
import 'package:xpertbiz/core/widgtes/custom_dropdown.dart';
import 'package:xpertbiz/features/task_module/task/data/model/task_list_model.dart';
import '../service/task_service.dart';

class TaskRepository {
  final TaskApiService api;

  TaskRepository(this.api);

  Future<TaskListModel> fetchTasks({
    required int page,
    required int size,
    String? status,
    String? listType,
    String? search,
    List<String>? assignEmployeeIds,
    List<String>? followerId,
    List<String>? relatedToId,
    String? relatedTo,
    List<String>? milestoneIds,
  }) async {
    final response = await api.getTasks(
      page: page,
      size: size,
      status: status,
      listType: listType,
      search: search,
      assignEmployeeIds: assignEmployeeIds,
      followerId: followerId,
      relatedToId: relatedToId,
      relatedTo: relatedTo,
      milestoneIds: milestoneIds,
    );

    final dynamic rawData = response.data;
    final Map<String, dynamic> mapData = rawData is String
        ? jsonDecode(rawData)
        : (rawData is Map<String, dynamic> ? rawData : {});

    final Map<String, dynamic> targetData =
        (mapData.containsKey('data') && mapData['data'] is Map<String, dynamic>)
            ? mapData['data']
            : mapData;

    return TaskListModel.fromJson(targetData);
  }

  Future<dynamic> deleteTask(String taskId) async {
    final res = await api.deleteTask(taskId);
    return res;
  }

  Future<List<DropdownItem>> getEmployees() async {
    try {
      final response = await api.fetchEmployees();
      final List data = response.data is List ? response.data : [];
      return data.map((e) {
        final map = e as Map<String, dynamic>;
        final id = map['employeeId']?.toString() ?? map['id']?.toString() ?? '';
        final name = map['name']?.toString() ?? '';
        return DropdownItem(id: id, name: name);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<DropdownItem>> getRelatedRecords(String relatedTo) async {
    try {
      switch (relatedTo.trim()) {
        case 'Lead':
          final res = await api.fetchLeads();
          final List list = res.data is List ? res.data : [];
          return list.map((e) {
            final m = e as Map<String, dynamic>;
            final id = m['leadId']?.toString() ?? '';
            final client = m['clientName']?.toString() ?? '';
            final company = m['companyName']?.toString() ?? '';
            final name = client.isNotEmpty
                ? client
                : (company.isNotEmpty ? company : id);
            return DropdownItem(id: id, name: name);
          }).toList();

        case 'Customer':
          final res = await api.fetchCustomers();
          final List list = res.data is List ? res.data : [];
          return list.map((e) {
            final m = e as Map<String, dynamic>;
            final id = m['id']?.toString() ?? m['customerId']?.toString() ?? '';
            final name = m['companyName']?.toString() ??
                m['customerName']?.toString() ??
                id;
            return DropdownItem(id: id, name: name);
          }).toList();

        case 'Proposal':
          final res = await api.fetchProposals();
          final List list = res.data is List ? res.data : [];
          return list.map((e) {
            final m = e as Map<String, dynamic>;
            final id = m['proposalId']?.toString() ?? m['id']?.toString() ?? '';
            final num = m['proposalNumber']?.toString() ?? '';
            final subject = m['subject']?.toString() ?? '';
            final name = num.isNotEmpty
                ? (subject.isNotEmpty ? '$num - $subject' : num)
                : (subject.isNotEmpty ? subject : id);
            return DropdownItem(id: id, name: name);
          }).toList();

        case 'Proforma':
          final res = await api.fetchProformas();
          final List list = res.data is List ? res.data : [];
          return list.map((e) {
            final m = e as Map<String, dynamic>;
            final id = m['proformaId']?.toString() ?? m['id']?.toString() ?? '';
            final name = m['proformaNumber']?.toString() ?? id;
            return DropdownItem(id: id, name: name);
          }).toList();

        case 'Invoice':
          final res = await api.fetchInvoices();
          final List list = res.data is List ? res.data : [];
          return list.map((e) {
            final m = e as Map<String, dynamic>;
            final id = m['invoiceId']?.toString() ?? m['id']?.toString() ?? '';
            final name = m['invoiceNumber']?.toString() ?? id;
            return DropdownItem(id: id, name: name);
          }).toList();

        case 'Project':
          final res = await api.fetchProjects();
          final List list = res.data is List ? res.data : [];
          return list.map((e) {
            final m = e as Map<String, dynamic>;
            final id = m['projectId']?.toString() ?? '';
            final name = m['title']?.toString() ?? id;
            return DropdownItem(id: id, name: name);
          }).toList();

        case 'Ticket':
          final res = await api.fetchTickets();
          final List list = res.data is List ? res.data : [];
          return list.map((e) {
            final m = e as Map<String, dynamic>;
            final id = m['ticketId']?.toString() ?? '';
            final name = m['ticketNumber']?.toString() ?? id;
            return DropdownItem(id: id, name: name);
          }).toList();

        default:
          return [];
      }
    } catch (_) {
      return [];
    }
  }
}
