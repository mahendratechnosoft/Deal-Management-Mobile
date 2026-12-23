import 'dart:developer';
import 'package:xpertbiz/core/network/api_error.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';
import 'package:xpertbiz/features/daily_timesheet/data/services/daily_timesheet_api_service.dart';
import 'package:xpertbiz/features/timesheet/data/model/employee_item_model.dart';

class DailyTimesheetRepository {
  final DailyTimesheetApiService apiService;

  DailyTimesheetRepository(this.apiService);

  Future<List<DailyTimesheetModel>> getAllDailyTimesheets({
    required String startDate,
    required String endDate,
    String search = '',
    List<String> employeeIds = const [],
  }) async {
    try {
      final response = await apiService.getAllDailyTimesheets(
        startDate: startDate,
        endDate: endDate,
        search: search,
        employeeIds: employeeIds,
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> items = const [];

        if (data is Map<String, dynamic> && data['content'] is List) {
          items = data['content'] as List<dynamic>;
        } else if (data is List) {
          items = data;
        } else if (data is String && data.trim().isEmpty) {
          return [];
        }

        return items
            .whereType<Map<String, dynamic>>()
            .map(DailyTimesheetModel.fromJson)
            .toList();
      }
      throw Exception(
          'Failed to load daily timesheets (${response.statusCode})');
    } catch (e) {
      log('❌ [DailyTimesheetRepo.getAll] Error: $e');
      throw Exception(ApiError.getMessage(e));
    }
  }

  Future<DailyTimesheetModel> getDailyTimesheetById(String id) async {
    try {
      final response = await apiService.getDailyTimesheetById(id);
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return DailyTimesheetModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Failed to load timesheet details');
    } catch (e) {
      log('❌ [DailyTimesheetRepo.getById] Error: $e');
      throw Exception(ApiError.getMessage(e));
    }
  }

  Future<DailyTimesheetModel> createDailyTimesheet({
    required String date,
    required String description,
    List<String> attachments = const [],
  }) async {
    try {
      final response = await apiService.createDailyTimesheet(
        date: date,
        description: description,
        attachments: attachments,
      );
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return DailyTimesheetModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Failed to create timesheet (${response.statusCode})');
    } catch (e) {
      log('❌ [DailyTimesheetRepo.create] Error: $e');
      throw Exception(ApiError.getMessage(e));
    }
  }

  Future<DailyTimesheetModel> updateDailyTimesheet(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await apiService.updateDailyTimesheet(payload);
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return DailyTimesheetModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Failed to update timesheet (${response.statusCode})');
    } catch (e) {
      log('❌ [DailyTimesheetRepo.update] Error: $e');
      throw Exception(ApiError.getMessage(e));
    }
  }

  Future<void> deleteDailyTimesheet(String id) async {
    try {
      final response = await apiService.deleteDailyTimesheet(id);
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to delete timesheet (${response.statusCode})');
      }
    } catch (e) {
      log('❌ [DailyTimesheetRepo.delete] Error: $e');
      throw Exception(ApiError.getMessage(e));
    }
  }

  Future<List<EmployeeItemModel>> getEmployees() async {
    try {
      final response = await apiService.getEmployeeNameAndId(excludeMe: false);
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .whereType<Map<String, dynamic>>()
            .map(EmployeeItemModel.fromJson)
            .toList();
      }
      return [];
    } catch (e) {
      log('❌ [DailyTimesheetRepo.getEmployees] Error: $e');
      return [];
    }
  }

  Future<String> uploadAttachment(String filePath, String fileName) async {
    try {
      return await apiService.uploadMediaFile(filePath, fileName);
    } catch (e) {
      log('❌ [DailyTimesheetRepo.uploadAttachment] Error: $e');
      throw Exception('Could not upload "$fileName": ${ApiError.getMessage(e)}');
    }
  }
}
