// To parse this JSON data, do
//
//     final checkInModel = checkInModelFromJson(jsonString);

import 'dart:convert';

CheckInModel checkInModelFromJson(String str) => CheckInModel.fromJson(json.decode(str));

String checkInModelToJson(CheckInModel data) => json.encode(data.toJson());

class CheckInModel {
    String attendanceId;
    String adminId;
    String employeeId;
    int timeStamp;
    bool status;

    CheckInModel({
        required this.attendanceId,
        required this.adminId,
        required this.employeeId,
        required this.timeStamp,
        required this.status,
    });

    factory CheckInModel.fromJson(Map<String, dynamic> json) => CheckInModel(
        attendanceId: json["attendanceId"]?.toString() ?? '',
        adminId: json["adminId"]?.toString() ?? '',
        employeeId: json["employeeId"]?.toString() ?? '',
        timeStamp: _parseTimeStamp(json["timeStamp"]),
        status: json["status"] == true,
    );

    static int _parseTimeStamp(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    Map<String, dynamic> toJson() => {
        "attendanceId": attendanceId,
        "adminId": adminId,
        "employeeId": employeeId,
        "timeStamp": timeStamp,
        "status": status,
    };
}
