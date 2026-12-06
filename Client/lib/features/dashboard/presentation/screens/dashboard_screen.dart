// This file is kept to avoid any stale imports that reference DashboardScreen.
// The router's redirect guard routes authenticated users to either
// AdminDashboardScreen or EmployeeDashboardScreen based on their role.
// Do NOT add UI here — use admin_dashboard_screen.dart or employee_dashboard_screen.dart.
export 'admin_dashboard_screen.dart';
export 'employee_dashboard_screen.dart';