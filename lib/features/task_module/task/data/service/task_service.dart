import 'package:dio/dio.dart';
import 'package:xpertbiz/core/constants/api_constants.dart';

class TaskApiService {
  final Dio dio;

  TaskApiService(this.dio);

  Future<Response> getTasks({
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
  }) {
    return dio.put(
      '${ApiConstants.getTask}$page/$size',
      data: {
        'assignEmployeeIds': assignEmployeeIds ?? [],
        'followerId': followerId ?? [],
        'relatedToId': relatedToId ?? [],
        'relatedTo': (relatedTo != null &&
                relatedTo.isNotEmpty &&
                relatedTo != 'None' &&
                relatedTo != 'All')
            ? relatedTo.toLowerCase()
            : null,
        'milestoneIds': milestoneIds ?? [],
      },
      queryParameters: {
        if (status != null && status != 'All' && status.isNotEmpty)
          'status': status,
        if (listType != null &&
            listType.toLowerCase() != 'all' &&
            listType.isNotEmpty)
          'listType': listType.toUpperCase(),
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
  }

  Future<Response> deleteTask(String taskId) {
    return dio.delete(
      '${ApiConstants.deleteTask}$taskId',
      options: Options(
        responseType: ResponseType.plain,
      ),
    );
  }

  Future<Response> fetchEmployees() {
    return dio.get(ApiConstants.assignUrl);
  }

  Future<Response> fetchLeads() {
    return dio.get(ApiConstants.leadUrl);
  }

  Future<Response> fetchCustomers() {
    return dio.get(ApiConstants.customerUrl);
  }

  Future<Response> fetchProposals() {
    return dio.get(ApiConstants.proposalUrl);
  }

  Future<Response> fetchProformas() {
    return dio.get(ApiConstants.proformaUrl);
  }

  Future<Response> fetchInvoices() {
    return dio.get(ApiConstants.invoiceUrl);
  }

  Future<Response> fetchProjects() {
    return dio.get(ApiConstants.projectUrl);
  }

  Future<Response> fetchTickets() {
    return dio.get(ApiConstants.ticketUrl);
  }
}
