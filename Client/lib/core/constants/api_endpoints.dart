class ApiEndpoints {
  ApiEndpoints._();

  // System
  static const String health = '/health';
  static const String upload = '/upload';

  // Auth
  static const String signup = '/auth/signup';
  static const String login = '/auth/login-password';
  static const String logout = '/auth/logout';
  static const String refreshToken = '/auth/refresh-token';
  static const String sendOtp = '/auth/send-otp';
  static const String verifyOtp = '/auth/verify-otp';
  static const String profile = '/auth/profile';
  static const String changePassword = '/auth/change-password';

  // Employee
  static const String employeeCheckIn = '/employee/attendance/check-in';
  static const String employeeCheckOut = '/employee/attendance/check-out';
  static const String employeeAttendanceToday = '/employee/attendance/today';
  static const String employeeAttendanceHistory = '/employee/attendance/history';
  static const String employeeTasks = '/employee/tasks';
  static String employeeTaskById(String id) => '/employee/tasks/$id';
  static String employeeTaskStatus(String id) => '/employee/tasks/$id/status';
  static const String employeeLocationUpdate = '/employee/locations/update';
  static const String employeeLocationHistory = '/employee/locations/history';
  static const String employeeLocationCurrent = '/employee/locations/current';
  static const String employeeReports = '/employee/reports';
  static String employeeReportById(String id) => '/employee/reports/$id';
  static const String employeeNotifications = '/employee/notifications';
  static String employeeNotificationRead(String id) => '/employee/notifications/$id/read';
  static String employeeNotificationUnread(String id) => '/employee/notifications/$id/unread';
  static const String employeeNotificationsReadAll = '/employee/notifications/read-all';
  static const String employeeRegisterFcmToken = '/employee/notifications/register-token';
  static const String employeeProfileUpdate = '/employee/profile';
  static const String employeeProductivity = '/employee/productivity';

  // Admin
  static const String adminUsers = '/admin/users';
  static String adminUserById(String id) => '/admin/users/$id';
  static const String adminAttendanceOverview = '/admin/attendance/overview';
  static const String adminAttendanceEmployees = '/admin/attendance/employees';
  static const String adminAttendanceHistory = '/admin/attendance/history';
  static const String adminTasks = '/admin/tasks';
  static String adminTaskById(String id) => '/admin/tasks/$id';
  static const String adminReports = '/admin/reports';
  static String adminReportById(String id) => '/admin/reports/$id';
  static const String adminAnalytics = '/admin/analytics';
  static const String adminAudit = '/admin/audit';
  static const String adminSettings = '/admin/settings';
  static const String settings = '/settings';
  static const String adminLocationsCurrent = '/admin/locations/current';
  static const String adminLocationsHistory = '/admin/locations/history';
  static String adminLocationEmployeeById(String id) => '/admin/location/employee/$id';
  static const String adminNotifications = '/admin/notifications';
  static String adminNotificationRead(String id) => '/admin/notifications/$id/read';
  static String adminNotificationUnread(String id) => '/admin/notifications/$id/unread';
  static const String adminNotificationsReadAll = '/admin/notifications/read-all';
  static const String adminRegisterFcmToken = '/admin/notifications/register-token';

  // Dashboard
  static const String employeeDashboard = '/dashboard/employee';
  static const String adminDashboard = '/dashboard/admin';

  // Legacy Aliases
  static const String checkIn = employeeCheckIn;
  static const String checkOut = employeeCheckOut;
  static const String attendanceToday = employeeAttendanceToday;
  static const String attendanceHistory = employeeAttendanceHistory;
  static const String tasks = employeeTasks;
  static String taskById(String id) => employeeTaskById(id);
  static const String reports = employeeReports;
  static const String notifications = employeeNotifications;
  static const String registerFcmToken = employeeRegisterFcmToken;
}
