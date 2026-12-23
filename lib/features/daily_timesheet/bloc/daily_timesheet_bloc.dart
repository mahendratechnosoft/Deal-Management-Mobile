import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_event.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_state.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';
import 'package:xpertbiz/features/daily_timesheet/data/repositories/daily_timesheet_repository.dart';
import 'package:xpertbiz/features/timesheet/data/model/employee_item_model.dart';

class DailyTimesheetBloc
    extends Bloc<DailyTimesheetEvent, DailyTimesheetState> {
  final DailyTimesheetRepository repository;
  final DateFormat _apiDateFmt = DateFormat('yyyy-MM-dd');

  DateTime _weekStart = startOfWeek(DateTime.now());
  String _search = '';
  String? _selectedEmployeeId;
  List<EmployeeItemModel> _employees = const [];
  bool _employeesLoading = false;

  DailyTimesheetBloc(this.repository) : super(const DailyTimesheetInitial()) {
    on<LoadDailyTimesheetsEvent>(_onLoadTimesheets);
    on<LoadDailyTimesheetEmployeesEvent>(_onLoadEmployees);
    on<SaveDailyTimesheetEvent>(_onSaveTimesheet);
    on<DeleteDailyTimesheetEvent>(_onDeleteTimesheet);
  }

  /// Returns Sunday (00:00) of the week containing [date],
  /// matching the API range example (e.g. 2026-12-20 .. 2026-12-26).
  static DateTime startOfWeek(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final diff = normalized.weekday % 7; // Sun=0, Mon=1, ..., Sat=6
    return normalized.subtract(Duration(days: diff));
  }

  /// Returns Saturday of the week containing [date].
  static DateTime endOfWeek(DateTime date) {
    final start = startOfWeek(date);
    return DateTime(start.year, start.month, start.day + 6);
  }

  DateTime get _weekEnd =>
      DateTime(_weekStart.year, _weekStart.month, _weekStart.day + 6);

  Future<void> _onLoadEmployees(
    LoadDailyTimesheetEmployeesEvent event,
    Emitter<DailyTimesheetState> emit,
  ) async {
    _employeesLoading = true;
    final current = state;
    if (current is DailyTimesheetLoaded) {
      emit(current.copyWith(employeesLoading: true));
    }

    final list = await repository.getEmployees();
    _employees = list;
    _employeesLoading = false;

    final updated = state;
    if (updated is DailyTimesheetLoaded) {
      emit(updated.copyWith(
        employees: _employees,
        employeesLoading: false,
      ));
    }
  }

  Future<void> _onLoadTimesheets(
    LoadDailyTimesheetsEvent event,
    Emitter<DailyTimesheetState> emit,
  ) async {
    if (event.weekDate != null) {
      _weekStart = startOfWeek(event.weekDate!);
    }
    if (event.search != null) {
      _search = event.search!;
    }
    if (event.clearEmployeeFilter) {
      _selectedEmployeeId = null;
    } else if (event.employeeId != null) {
      _selectedEmployeeId =
          event.employeeId!.isEmpty ? null : event.employeeId;
    }

    if (!event.isRefresh) {
      emit(DailyTimesheetLoading(
        weekStart: _weekStart,
        weekEnd: _weekEnd,
        employees: _employees,
        selectedEmployeeId: _selectedEmployeeId,
        search: _search,
      ));
    }

    try {
      final employeeIds = _selectedEmployeeId != null
          ? <String>[_selectedEmployeeId!]
          : <String>[];

      final list = await repository.getAllDailyTimesheets(
        startDate: _apiDateFmt.format(_weekStart),
        endDate: _apiDateFmt.format(_weekEnd),
        search: _search,
        employeeIds: employeeIds,
      );

      emit(DailyTimesheetLoaded(
        timesheets: list,
        weekStart: _weekStart,
        weekEnd: _weekEnd,
        search: _search,
        selectedEmployeeId: _selectedEmployeeId,
        employees: _employees,
        employeesLoading: _employeesLoading,
      ));
    } catch (e) {
      log('❌ [DailyTimesheetBloc._onLoadTimesheets] Error: $e');
      emit(DailyTimesheetError(
        message: e.toString().replaceFirst('Exception: ', ''),
        weekStart: _weekStart,
        weekEnd: _weekEnd,
        employees: _employees,
        selectedEmployeeId: _selectedEmployeeId,
        search: _search,
      ));
    }
  }

  Future<void> _onSaveTimesheet(
    SaveDailyTimesheetEvent event,
    Emitter<DailyTimesheetState> emit,
  ) async {
    try {
      final uploadedUrls = <String>[...event.existingAttachments];

      if (event.newFiles.isNotEmpty) {
        for (var i = 0; i < event.newFiles.length; i++) {
          final file = event.newFiles[i];
          emit(DailyTimesheetFormSubmitting(
            statusText:
                'Uploading attachment ${i + 1} of ${event.newFiles.length}...',
          ));
          final uploadedUrl =
              await repository.uploadAttachment(file.path, file.name);
          uploadedUrls.add(uploadedUrl);
        }
      }

      final isEdit = event.editingEntry != null;
      emit(DailyTimesheetFormSubmitting(
        statusText: isEdit ? 'Updating timesheet...' : 'Saving timesheet...',
      ));

      final DailyTimesheetModel result;
      if (isEdit) {
        final payload = event.editingEntry!.toUpdateJson(
          date: event.date,
          description: event.htmlDescription,
          attachments: uploadedUrls,
        );
        result = await repository.updateDailyTimesheet(payload);
      } else {
        result = await repository.createDailyTimesheet(
          date: event.date,
          description: event.htmlDescription,
          attachments: uploadedUrls,
        );
      }

      emit(DailyTimesheetFormSuccess(
        entry: result,
        message: isEdit
            ? 'Daily timesheet updated successfully'
            : 'Daily timesheet created successfully',
      ));
    } catch (e) {
      log('❌ [DailyTimesheetBloc._onSaveTimesheet] Error: $e');
      emit(DailyTimesheetFormError(
        e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> _onDeleteTimesheet(
    DeleteDailyTimesheetEvent event,
    Emitter<DailyTimesheetState> emit,
  ) async {
    final current = state;
    try {
      await repository.deleteDailyTimesheet(event.dailyTimesheetId);

      if (current is DailyTimesheetLoaded) {
        final updatedList = current.timesheets
            .where((t) => t.dailyTimesheetId != event.dailyTimesheetId)
            .toList();
        emit(current.copyWith(
          timesheets: updatedList,
          actionMessage: 'Daily timesheet deleted successfully',
          isActionSuccess: true,
        ));
      }
      add(const LoadDailyTimesheetsEvent(isRefresh: true));
    } catch (e) {
      log('❌ [DailyTimesheetBloc._onDeleteTimesheet] Error: $e');
      if (current is DailyTimesheetLoaded) {
        emit(current.copyWith(
          actionMessage: e.toString().replaceFirst('Exception: ', ''),
          isActionSuccess: false,
        ));
      }
    }
  }
}
