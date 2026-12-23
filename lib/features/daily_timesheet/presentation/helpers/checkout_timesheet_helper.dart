import 'package:flutter/material.dart';
import 'package:xpertbiz/features/app_route_name.dart';
import 'package:xpertbiz/features/app_routes.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/daily_timesheet/presentation/screens/daily_timesheet_form_screen.dart';

/// Shared handler for employee check-in / check-out actions.
///
/// When checking out, if the logged-in user has Daily Timesheet access and
/// create permission, navigates to the Daily Timesheet form in
/// "Submit & Check Out" mode so the timesheet is created before checking out.
void handleEmployeePunchAction(
  BuildContext context, {
  required bool isCheckedIn,
  required VoidCallback onDirectToggle,
  bool closeDrawerFirst = false,
}) {
  final access = AuthLocalStorage.getUser()?.moduleAccess;
  final shouldPromptTimesheet = isCheckedIn &&
      (access?.dailyTimeSheetAccess ?? false) &&
      (access?.dailyTSheetCreate ?? false);

  if (shouldPromptTimesheet) {
    if (closeDrawerFirst) {
      Navigator.of(context).pop();
    }
    AppRouter.router.push(
      AppRouteName.createDailyTimesheet,
      extra: DailyTimesheetFormArgs(
        initialDate: DateTime.now(),
        checkoutOnSubmit: true,
      ),
    );
    return;
  }

  onDirectToggle();
}
