/// All named route paths for Track_me.
/// Always use these constants — never hardcode path strings.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String roleSelection = '/role-selection';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String adminRegister = '/register-admin';
  static const String biometricUnlock = '/biometric-unlock';

  // Role-based dashboards
  static const String adminDashboard = '/admin/dashboard';
  static const String employeeDashboard = '/employee/dashboard';

  // Sprint 2+ (declared now, implemented later)
  static const String attendance = '/attendance';
  static const String locationTracking = '/location';
  static const String tasks = '/tasks';
  static const String taskDetail = '/tasks/:id';
  static const String taskProgress = '/tasks/:id/progress';
  static const String notifications = '/notifications';
  static const String reports = '/reports';
  static const String reportDetail = '/reports/:id';
  static const String addReport = '/reports/add';
  static const String editReport = '/reports/edit/:id';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String dailyHours = '/daily-hours';
  static const String productivity = '/productivity';
  static const String employeeManagement = '/admin/employees';
  static const String adminLiveMap = '/admin/map';
  static const String employeeDetail = '/admin/employees/:id';
  static const String addEmployee = '/admin/employees/add';
  static const String editEmployee = '/admin/employees/edit/:id';
  static const String attendanceOverview = '/admin/attendance';
  static const String adminAttendanceCalendar = '/admin/attendance/calendar';
  static const String taskManagement = '/admin/tasks';
  static const String addTask = '/tasks/add';
  static const String adminReports = '/admin/reports';
  static const String auditLogs = '/audit-logs';
  static const String leaveManagement = '/leaves';
  static const String expenses = '/expenses';

  // Legacy — kept so existing imports don't break; redirects via router guard
  static const String dashboard = '/dashboard';
}
