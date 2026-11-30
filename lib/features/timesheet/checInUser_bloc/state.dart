import '../data/model/checkIn_status_model.dart';

abstract class CheckInUserState {}

class CheckInInitial extends CheckInUserState {}

class CheckInLoading extends CheckInUserState {
  final CheckInLoaded? previousState;

  CheckInLoading({this.previousState});
}

class CheckInLoaded extends CheckInUserState {
  final bool isCheckedIn;
  final int startTimestamp;
  final int accumulatedDurationMs;
  final EmployeeAttendanceResponse checkInStatus;
  final bool isFromToggle;

  CheckInLoaded({
    required this.isCheckedIn,
    required this.startTimestamp,
    this.accumulatedDurationMs = 0,
    required this.checkInStatus,
    this.isFromToggle = false,
  });
}

class CheckInError extends CheckInUserState {
  final String message;
  final CheckInLoaded? previousState;

  CheckInError(this.message, {this.previousState});
}
