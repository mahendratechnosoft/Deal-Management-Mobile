import 'dart:developer';

import 'package:hive/hive.dart';
import 'package:xpertbiz/core/network/dio_client.dart';
import 'package:xpertbiz/features/app_route_name.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';

import '../../bloc/user_role.dart';

class AuthLocalStorage {
  static const String _boxName = 'loginResponse';
  static const String _userKey = 'currentUser';

  static const String _credentialsBoxName = 'authCredentials';
  static const String _rememberMeKey = 'rememberMe';
  static const String _savedEmailKey = 'savedEmail';
  static const String _savedPasswordKey = 'savedPassword';

  static Box<LoginResponse> get _box => Hive.box<LoginResponse>(_boxName);
  static Box get _credentialsBox => Hive.box(_credentialsBoxName);

  static Future<void> saveUser(LoginResponse data) async {
    await _box.put(_userKey, data);
  }

  static LoginResponse? getUser() {
    return _box.get(_userKey);
  }

  static bool isLoggedIn() {
    final user = getUser();
    if (user == null || user.jwtToken.isEmpty) {
      return false;
    }
    RoleResolver.setRole(user.role);
    apiInterceptor.updateToken(user.jwtToken);
    return true;
  }

  /// ── Remember Me Credentials ──
  static Future<void> saveCredentials({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final box = Hive.isBoxOpen(_credentialsBoxName)
        ? _credentialsBox
        : await Hive.openBox(_credentialsBoxName);

    if (rememberMe) {
      await box.put(_rememberMeKey, true);
      await box.put(_savedEmailKey, email);
      await box.put(_savedPasswordKey, password);
    } else {
      await box.put(_rememberMeKey, false);
      await box.delete(_savedEmailKey);
      await box.delete(_savedPasswordKey);
    }
  }

  static bool getRememberMe() {
    if (!Hive.isBoxOpen(_credentialsBoxName)) return false;
    return _credentialsBox.get(_rememberMeKey, defaultValue: false) == true;
  }

  static String? getSavedEmail() {
    if (!Hive.isBoxOpen(_credentialsBoxName)) return null;
    return _credentialsBox.get(_savedEmailKey) as String?;
  }

  static String? getSavedPassword() {
    if (!Hive.isBoxOpen(_credentialsBoxName)) return null;
    return _credentialsBox.get(_savedPasswordKey) as String?;
  }

  static Future<void> clearSavedCredentials() async {
    if (Hive.isBoxOpen(_credentialsBoxName)) {
      await _credentialsBox.delete(_rememberMeKey);
      await _credentialsBox.delete(_savedEmailKey);
      await _credentialsBox.delete(_savedPasswordKey);
    }
  }

  /// Returns the first accessible module route based on user module access.
  /// Order matches the App Drawer: Leads -> Timesheets -> Leave Requests -> Task -> Customers.
  static String getInitialRoute([LoginResponse? user]) {
    final currentUser = user ?? getUser();
    final access = currentUser?.moduleAccess;
    if (access != null) {
      if (access.leadAccess) {
        return AppRouteName.dashboard;
      }
      if (access.timeSheetAccess) {
        return AppRouteName.timesheet;
      }
      if (access.dailyTimeSheetAccess) {
        return AppRouteName.dailyTimesheet;
      }
      if (access.leaveRequestAccess) {
        return AppRouteName.leaveRequests;
      }
      if (access.taskAccess) {
        return AppRouteName.task;
      }
      if (access.customerAccess) {
        return AppRouteName.customers;
      }
    }
    return AppRouteName.dashboard;
  }

  static Future<void> clear() async {
    await _box.clear();
    log('clear data');
  }
}
