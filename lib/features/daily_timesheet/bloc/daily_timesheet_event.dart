import 'package:equatable/equatable.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';

abstract class DailyTimesheetEvent extends Equatable {
  const DailyTimesheetEvent();

  @override
  List<Object?> get props => [];
}

class LoadDailyTimesheetsEvent extends DailyTimesheetEvent {
  final DateTime? weekDate;
  final String? search;
  final String? employeeId;
  final bool clearEmployeeFilter;
  final bool isRefresh;

  const LoadDailyTimesheetsEvent({
    this.weekDate,
    this.search,
    this.employeeId,
    this.clearEmployeeFilter = false,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [
        weekDate,
        search,
        employeeId,
        clearEmployeeFilter,
        isRefresh,
      ];
}

class LoadDailyTimesheetEmployeesEvent extends DailyTimesheetEvent {
  const LoadDailyTimesheetEmployeesEvent();
}

class SaveDailyTimesheetEvent extends DailyTimesheetEvent {
  final String date; // YYYY-MM-DD
  final String htmlDescription;
  final List<String> existingAttachments;
  final List<LocalAttachmentFile> newFiles;
  final DailyTimesheetModel? editingEntry;

  const SaveDailyTimesheetEvent({
    required this.date,
    required this.htmlDescription,
    this.existingAttachments = const [],
    this.newFiles = const [],
    this.editingEntry,
  });

  @override
  List<Object?> get props => [
        date,
        htmlDescription,
        existingAttachments,
        newFiles,
        editingEntry,
      ];
}

class DeleteDailyTimesheetEvent extends DailyTimesheetEvent {
  final String dailyTimesheetId;

  const DeleteDailyTimesheetEvent(this.dailyTimesheetId);

  @override
  List<Object?> get props => [dailyTimesheetId];
}

class LocalAttachmentFile extends Equatable {
  final String path;
  final String name;
  final int? sizeBytes;

  const LocalAttachmentFile({
    required this.path,
    required this.name,
    this.sizeBytes,
  });

  @override
  List<Object?> get props => [path, name, sizeBytes];
}
