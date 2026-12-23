import 'package:equatable/equatable.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';
import 'package:xpertbiz/features/timesheet/data/model/employee_item_model.dart';

abstract class DailyTimesheetState extends Equatable {
  const DailyTimesheetState();

  @override
  List<Object?> get props => [];
}

class DailyTimesheetInitial extends DailyTimesheetState {
  const DailyTimesheetInitial();
}

class DailyTimesheetLoading extends DailyTimesheetState {
  final DateTime weekStart;
  final DateTime weekEnd;
  final List<EmployeeItemModel> employees;
  final String? selectedEmployeeId;
  final String search;

  const DailyTimesheetLoading({
    required this.weekStart,
    required this.weekEnd,
    this.employees = const [],
    this.selectedEmployeeId,
    this.search = '',
  });

  @override
  List<Object?> get props => [
        weekStart,
        weekEnd,
        employees,
        selectedEmployeeId,
        search,
      ];
}

class DailyTimesheetLoaded extends DailyTimesheetState {
  final List<DailyTimesheetModel> timesheets;
  final DateTime weekStart;
  final DateTime weekEnd;
  final String search;
  final String? selectedEmployeeId;
  final List<EmployeeItemModel> employees;
  final bool employeesLoading;
  final String? actionMessage;
  final bool isActionSuccess;

  const DailyTimesheetLoaded({
    required this.timesheets,
    required this.weekStart,
    required this.weekEnd,
    this.search = '',
    this.selectedEmployeeId,
    this.employees = const [],
    this.employeesLoading = false,
    this.actionMessage,
    this.isActionSuccess = true,
  });

  DailyTimesheetLoaded copyWith({
    List<DailyTimesheetModel>? timesheets,
    DateTime? weekStart,
    DateTime? weekEnd,
    String? search,
    String? selectedEmployeeId,
    bool clearSelectedEmployee = false,
    List<EmployeeItemModel>? employees,
    bool? employeesLoading,
    String? actionMessage,
    bool clearActionMessage = false,
    bool? isActionSuccess,
  }) {
    return DailyTimesheetLoaded(
      timesheets: timesheets ?? this.timesheets,
      weekStart: weekStart ?? this.weekStart,
      weekEnd: weekEnd ?? this.weekEnd,
      search: search ?? this.search,
      selectedEmployeeId: clearSelectedEmployee
          ? null
          : (selectedEmployeeId ?? this.selectedEmployeeId),
      employees: employees ?? this.employees,
      employeesLoading: employeesLoading ?? this.employeesLoading,
      actionMessage:
          clearActionMessage ? null : (actionMessage ?? this.actionMessage),
      isActionSuccess: isActionSuccess ?? this.isActionSuccess,
    );
  }

  /// Groups timesheets by date key `YYYY-MM-DD`.
  Map<String, List<DailyTimesheetModel>> get groupedByDate {
    final map = <String, List<DailyTimesheetModel>>{};
    for (final entry in timesheets) {
      map.putIfAbsent(entry.date, () => []).add(entry);
    }
    return map;
  }

  /// Returns all 7 days of the selected week (Sun..Sat).
  List<DateTime> get weekDays => List.generate(
        7,
        (index) => DateTime(
          weekStart.year,
          weekStart.month,
          weekStart.day + index,
        ),
      );

  @override
  List<Object?> get props => [
        timesheets,
        weekStart,
        weekEnd,
        search,
        selectedEmployeeId,
        employees,
        employeesLoading,
        actionMessage,
        isActionSuccess,
      ];
}

class DailyTimesheetError extends DailyTimesheetState {
  final String message;
  final DateTime weekStart;
  final DateTime weekEnd;
  final List<EmployeeItemModel> employees;
  final String? selectedEmployeeId;
  final String search;

  const DailyTimesheetError({
    required this.message,
    required this.weekStart,
    required this.weekEnd,
    this.employees = const [],
    this.selectedEmployeeId,
    this.search = '',
  });

  @override
  List<Object?> get props => [
        message,
        weekStart,
        weekEnd,
        employees,
        selectedEmployeeId,
        search,
      ];
}

class DailyTimesheetFormSubmitting extends DailyTimesheetState {
  final String statusText;

  const DailyTimesheetFormSubmitting({this.statusText = 'Saving...'});

  @override
  List<Object?> get props => [statusText];
}

class DailyTimesheetFormSuccess extends DailyTimesheetState {
  final DailyTimesheetModel entry;
  final String message;

  const DailyTimesheetFormSuccess({
    required this.entry,
    required this.message,
  });

  @override
  List<Object?> get props => [entry, message];
}

class DailyTimesheetFormError extends DailyTimesheetState {
  final String message;

  const DailyTimesheetFormError(this.message);

  @override
  List<Object?> get props => [message];
}
