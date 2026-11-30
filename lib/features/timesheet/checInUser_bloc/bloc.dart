import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/event.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/state.dart';
import 'package:xpertbiz/features/timesheet/data/model/checkIn_status_model.dart';
import 'package:xpertbiz/features/timesheet/data/repo/repo.dart';

class CheckInBloc extends Bloc<CheckInEvent, CheckInUserState> {
  final TimeSheetRepository repository;
  CheckInLoaded? _lastLoaded;

  CheckInBloc(this.repository) : super(CheckInInitial()) {
    on<CheckInUserEvent>(_onFetchStatus);
    on<ToggleCheckIn>(_onToggleCheckIn);
  }

  Future<void> _onFetchStatus(
    CheckInUserEvent event,
    Emitter<CheckInUserState> emit,
  ) async {
    final current = state is CheckInLoaded ? state as CheckInLoaded : _lastLoaded;
    try {
      if (state is! CheckInLoaded) {
        emit(CheckInLoading(previousState: current));
      }

      final result = await repository.checkInStatus(
        fromDate: event.fromDate,
        toDate: event.toDate,
        employeeId: event.employeeId,
      );

      final loaded = _buildLoadedState(
        result,
        targetDate: event.fromDate,
      );
      _lastLoaded = loaded;
      emit(loaded);
    } catch (e) {
      emit(CheckInError(e.toString(), previousState: current));
    }
  }

  Future<void> _onToggleCheckIn(
    ToggleCheckIn event,
    Emitter<CheckInUserState> emit,
  ) async {
    final current = state is CheckInLoaded ? state as CheckInLoaded : _lastLoaded;
    try {
      final currentlyCheckedIn = current?.isCheckedIn ?? false;
      final nextStatus = !currentlyCheckedIn;

      emit(CheckInLoading(previousState: current));

      final res = await repository.checkIn(nextStatus);
      final int effectiveTs =
          res.timeStamp > 0 ? res.timeStamp : DateTime.now().millisecondsSinceEpoch;
      final String todayKey = DateFormat('yyyy-MM-dd')
          .format(DateTime.fromMillisecondsSinceEpoch(effectiveTs));

      final newRecord = CheckInStatusModel(
        attendanceId: res.attendanceId,
        adminId: res.adminId,
        employeeId: res.employeeId,
        employeeName: current?.checkInStatus.employeeName ?? '',
        timeStamp: effectiveTs,
        status: res.status,
      );

      EmployeeAttendanceResponse baseResponse = current?.checkInStatus ??
          EmployeeAttendanceResponse(employeeName: '', dates: []);

      // If status was not loaded yet before toggle, fetch today's punches so
      // earlier check-in/check-out records are preserved.
      if (current == null && res.employeeId.isNotEmpty) {
        try {
          baseResponse = await repository.checkInStatus(
            fromDate: todayKey,
            toDate: todayKey,
            employeeId: res.employeeId,
          );
        } catch (_) {}
      }

      final mergedResponse = _mergePunchRecord(
        baseResponse,
        todayKey: todayKey,
        newRecord: newRecord,
      );

      final loaded = _buildLoadedState(
        mergedResponse,
        targetDate: todayKey,
        isFromToggle: true,
      );
      _lastLoaded = loaded;
      emit(loaded);
    } catch (e) {
      emit(CheckInError(e.toString(), previousState: current));
    }
  }

  EmployeeAttendanceResponse _mergePunchRecord(
    EmployeeAttendanceResponse base, {
    required String todayKey,
    required CheckInStatusModel newRecord,
  }) {
    final updatedDates = <DateAttendance>[];
    bool updatedToday = false;

    for (final d in base.dates) {
      if (d.date == todayKey || (base.dates.length == 1 && d.date.isEmpty)) {
        final mergedRecords = List<CheckInStatusModel>.from(d.records);
        final exists = mergedRecords.any(
          (r) =>
              (newRecord.attendanceId.isNotEmpty &&
                  r.attendanceId == newRecord.attendanceId) ||
              (r.timeStamp == newRecord.timeStamp &&
                  r.status == newRecord.status),
        );
        if (!exists) {
          mergedRecords.add(newRecord);
        }
        updatedDates.add(DateAttendance(date: todayKey, records: mergedRecords));
        updatedToday = true;
      } else {
        updatedDates.add(d);
      }
    }

    if (!updatedToday) {
      updatedDates.add(DateAttendance(date: todayKey, records: [newRecord]));
    }

    return EmployeeAttendanceResponse(
      employeeName: base.employeeName,
      dates: updatedDates,
    );
  }

  CheckInLoaded _buildLoadedState(
    EmployeeAttendanceResponse response, {
    required String targetDate,
    bool isFromToggle = false,
  }) {
    final List<CheckInStatusModel> rawRecords = [];
    final matchingDates =
        response.dates.where((d) => d.date == targetDate).toList();
    if (matchingDates.isNotEmpty) {
      for (final d in matchingDates) {
        rawRecords.addAll(d.records);
      }
    } else if (response.dates.isNotEmpty) {
      rawRecords.addAll(response.dates.first.records);
    }

    final sorted = _sortAndDeduplicate(rawRecords);

    int accumulatedMs = 0;
    int? openSessionStartTs;

    for (final r in sorted) {
      if (r.status) {
        openSessionStartTs = r.timeStamp;
      } else if (openSessionStartTs != null &&
          r.timeStamp >= openSessionStartTs) {
        accumulatedMs += (r.timeStamp - openSessionStartTs);
        openSessionStartTs = null;
      }
    }

    final bool isCheckedIn = sorted.isNotEmpty ? sorted.last.status : false;
    final int startTimestamp =
        isCheckedIn ? (openSessionStartTs ?? sorted.last.timeStamp) : 0;

    final normalizedDates = response.dates.isEmpty
        ? <DateAttendance>[]
        : response.dates.map((d) {
            if (d.date == targetDate ||
                (matchingDates.isEmpty && d == response.dates.first)) {
              return DateAttendance(date: d.date, records: sorted);
            }
            return d;
          }).toList();

    return CheckInLoaded(
      isCheckedIn: isCheckedIn,
      startTimestamp: startTimestamp,
      accumulatedDurationMs: accumulatedMs,
      checkInStatus: EmployeeAttendanceResponse(
        employeeName: response.employeeName,
        dates: normalizedDates,
      ),
      isFromToggle: isFromToggle,
    );
  }

  List<CheckInStatusModel> _sortAndDeduplicate(
    List<CheckInStatusModel> rawRecords,
  ) {
    if (rawRecords.isEmpty) return const [];
    final sorted = List<CheckInStatusModel>.from(rawRecords)
      ..sort((a, b) => a.timeStamp.compareTo(b.timeStamp));

    final List<CheckInStatusModel> deduplicated = [];
    for (final r in sorted) {
      if (deduplicated.isEmpty) {
        deduplicated.add(r);
        continue;
      }
      final prev = deduplicated.last;
      final bool sameId =
          r.attendanceId.isNotEmpty && r.attendanceId == prev.attendanceId;
      final bool sameTimestamp = r.timeStamp > 0 && r.timeStamp == prev.timeStamp;
      if (sameId || sameTimestamp) {
        continue;
      }
      deduplicated.add(r);
    }
    return deduplicated;
  }
}
