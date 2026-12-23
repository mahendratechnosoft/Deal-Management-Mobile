import 'dart:developer';
import 'package:dio/dio.dart';
import 'package:xpertbiz/core/constants/api_constants.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';

class DailyTimesheetApiService {
  final Dio dio;

  DailyTimesheetApiService(this.dio);

  /// PUT /{{role}}/getAllDailyTimesheets
  Future<Response> getAllDailyTimesheets({
    required String startDate,
    required String endDate,
    String search = '',
    List<String> employeeIds = const [],
  }) async {
    final payload = <String, dynamic>{
      'search': search.trim(),
      'employeeIds': employeeIds,
      'startDate': startDate,
      'endDate': endDate,
    };
    log('📤 [DailyTimesheetApi] PUT ${ApiConstants.getAllDailyTimesheetsUrl} payload: $payload');
    return dio.put(
      ApiConstants.getAllDailyTimesheetsUrl,
      data: payload,
    );
  }

  /// GET /{{role}}/getDailyTimesheetById/{id}
  Future<Response> getDailyTimesheetById(String dailyTimesheetId) async {
    final url = '${ApiConstants.getDailyTimesheetByIdUrl}/$dailyTimesheetId';
    log('📤 [DailyTimesheetApi] GET $url');
    return dio.get(url);
  }

  /// POST /{{role}}/createDailyTimesheet
  Future<Response> createDailyTimesheet({
    required String date,
    required String description,
    List<String> attachments = const [],
  }) async {
    final payload = <String, dynamic>{
      'date': date,
      'description': description,
      'attachments': attachments,
    };
    log('📤 [DailyTimesheetApi] POST ${ApiConstants.createDailyTimesheetUrl} payload: $payload');
    return dio.post(
      ApiConstants.createDailyTimesheetUrl,
      data: payload,
    );
  }

  /// PUT /{{role}}/updateDailyTimesheet
  Future<Response> updateDailyTimesheet(Map<String, dynamic> payload) async {
    log('📤 [DailyTimesheetApi] PUT ${ApiConstants.updateDailyTimesheetUrl} payload: $payload');
    return dio.put(
      ApiConstants.updateDailyTimesheetUrl,
      data: payload,
    );
  }

  /// DELETE /{{role}}/deleteDailyTimesheet/{id}
  Future<Response> deleteDailyTimesheet(String dailyTimesheetId) async {
    final url = '${ApiConstants.deleteDailyTimesheetUrl}/$dailyTimesheetId';
    log('📤 [DailyTimesheetApi] DELETE $url');
    return dio.delete(
      url,
      options: Options(
        responseType: ResponseType.plain,
        headers: {
          'Accept': '*/*',
        },
      ),
    );
  }

  /// GET /{{role}}/getEmployeeNameAndId?excludeMe=false
  Future<Response> getEmployeeNameAndId({bool excludeMe = false}) async {
    log('📤 [DailyTimesheetApi] GET ${ApiConstants.assignUrl}?excludeMe=$excludeMe');
    return dio.get(
      ApiConstants.assignUrl,
      queryParameters: {'excludeMe': excludeMe},
    );
  }

  /// Uploads an attachment via POST media/{category}/upload and returns the full URL.
  Future<String> uploadMediaFile(
    String filePath,
    String fileName,
  ) async {
    final isImage = DailyTimesheetModel.isImageUrl(fileName);
    final category = isImage ? 'image' : 'document';
    final url = '${ApiConstants.baseUrl}media/$category/upload';

    log('📤 [DailyTimesheetApi.uploadMediaFile] POST $url (file: $fileName)');

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });

    final response = await dio.post(url, data: formData);
    log('📥 [DailyTimesheetApi.uploadMediaFile] Status ${response.statusCode}: ${response.data}');

    if (response.statusCode == 200 && response.data != null) {
      String? rawUrl;
      if (response.data is Map) {
        final data = response.data as Map;
        rawUrl = data['previewUrl']?.toString() ??
            data['url']?.toString() ??
            data['data']?['previewUrl']?.toString() ??
            data['data']?['url']?.toString() ??
            data['fileName']?.toString() ??
            data['data']?['fileName']?.toString();
      } else if (response.data is String) {
        rawUrl = response.data.toString();
      }

      if (rawUrl != null && rawUrl.trim().isNotEmpty) {
        return DailyTimesheetModel.formatAttachmentUrl(rawUrl);
      }
    }

    throw Exception('Failed to upload "$fileName"');
  }
}
