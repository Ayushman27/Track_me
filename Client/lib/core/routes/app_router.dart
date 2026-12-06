import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'app_routes.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/admin_register_screen.dart';
import '../../features/auth/presentation/screens/biometric_unlock_screen.dart';
import '../../features/dashboard/presentation/screens/admin_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/employee_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/attendance_calendar_screen.dart';
import '../../features/dashboard/presentation/screens/task_list_screen.dart';
import '../../features/dashboard/presentation/screens/profile_screen.dart';
import '../../features/notifications/presentation/screens/notification_screen.dart';
import '../../features/location_tracking/presentation/screens/location_tracking_screen.dart';
import '../../features/location_tracking/presentation/screens/admin_full_map_screen.dart';
import '../../features/dashboard/presentation/screens/daily_reports_screen.dart';
import '../../features/reports/presentation/screens/reports_list_screen.dart';
import '../../features/reports/presentation/screens/report_details_screen.dart';
import '../../features/reports/presentation/screens/add_edit_report_screen.dart';
import '../../features/dashboard/presentation/screens/employee_management_screen.dart';
import '../../features/dashboard/presentation/screens/employee_details_screen.dart';
import '../../features/dashboard/presentation/screens/add_edit_employee_screen.dart';
import '../../features/dashboard/presentation/screens/admin_attendance_overview_screen.dart';
import '../../features/dashboard/presentation/screens/admin_attendance_calendar_screen.dart';
import '../../features/dashboard/presentation/screens/admin_task_management_screen.dart';
import '../../features/dashboard/presentation/screens/task_details_screen.dart';
import '../../features/dashboard/presentation/screens/task_progress_screen.dart';
import '../../features/dashboard/presentation/screens/add_edit_task_screen.dart';
import '../../features/dashboard/presentation/screens/admin_reports_analytics_screen.dart';
import '../../features/dashboard/presentation/screens/admin_settings_screen.dart';
import '../../features/dashboard/presentation/screens/audit_logs_screen.dart';
import '../../features/dashboard/presentation/screens/daily_hours_screen.dart';
import '../../features/dashboard/presentation/screens/productivity_screen.dart';
import '../../shared/providers/auth_state_provider.dart';
import '../../shared/enums/user_role.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authStateProvider.notifier);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authNotifier,
    debugLogDiagnostics: false,
    observers: [],
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loc = state.matchedLocation;

      // 1. Always allow splash to handle its own timing and initial navigation
      if (loc == AppRoutes.splash) return null;

      // 2. Wait for auth state to be initialized before making redirection decisions
      if (!auth.isInitialized) return null;

      // 3. If not authenticated, only allow auth routes
      if (!auth.isAuthenticated) {
        final isAuthRoute = loc == AppRoutes.roleSelection ||
            loc == AppRoutes.login ||
            loc == AppRoutes.otp ||
            loc == AppRoutes.adminRegister;
        return isAuthRoute ? null : AppRoutes.roleSelection;
      }

      // 4. If authenticated but locked, redirect to biometric unlock
      if (auth.isLocked) {
        return loc == AppRoutes.biometricUnlock
            ? null
            : AppRoutes.biometricUnlock;
      }

      // 5. If authenticated but on an auth/splash/legacy route, move to the correct dashboard
      final isAtAuthOrSplash = loc == AppRoutes.roleSelection ||
          loc == AppRoutes.login ||
          loc == AppRoutes.otp ||
          loc == AppRoutes.adminRegister ||
          loc == AppRoutes.biometricUnlock ||
          loc == AppRoutes.dashboard;

      if (isAtAuthOrSplash) {
        return auth.role == UserRole.admin
            ? AppRoutes.adminDashboard
            : AppRoutes.employeeDashboard;
      }

      // 4. Role-based protection for sub-routes
      if (auth.role == UserRole.admin && loc.startsWith('/employee')) {
        return AppRoutes.adminDashboard;
      }
      if (auth.role != UserRole.admin && loc.startsWith('/admin')) {
        return AppRoutes.employeeDashboard;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (context, state) => _fadePage(state, const SplashScreen()),
      ),
      GoRoute(
        path: AppRoutes.roleSelection,
        name: 'role-selection',
        pageBuilder: (context, state) =>
            _fadePage(state, const RoleSelectionScreen()),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) {
          final role = state.extra as UserRole? ?? UserRole.employee;
          return _fadePage(state, LoginScreen(role: role));
        },
      ),
      GoRoute(
        path: AppRoutes.otp,
        name: 'otp',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final phone = extra?['phone'] as String? ?? '';
          final role = extra?['role'] as UserRole? ?? UserRole.employee;
          return _slidePage(state, OtpScreen(phoneNumber: phone, role: role));
        },
      ),
      GoRoute(
        path: AppRoutes.adminRegister,
        name: 'admin-register',
        pageBuilder: (context, state) =>
            _slidePage(state, const AdminRegisterScreen()),
      ),
      GoRoute(
        path: AppRoutes.biometricUnlock,
        name: 'biometric-unlock',
        pageBuilder: (context, state) =>
            _fadePage(state, const BiometricUnlockScreen()),
      ),

      // ── Role-based dashboards ────────────────────────────────
      GoRoute(
        path: AppRoutes.adminDashboard,
        name: 'admin-dashboard',
        pageBuilder: (context, state) =>
            _fadePage(state, const AdminDashboardScreen()),
      ),
      GoRoute(
        path: AppRoutes.employeeDashboard,
        name: 'employee-dashboard',
        pageBuilder: (context, state) =>
            _fadePage(state, const EmployeeDashboardScreen()),
      ),

      GoRoute(
        path: AppRoutes.attendance,
        name: 'attendance',
        pageBuilder: (context, state) =>
            _slidePage(state, const AttendanceCalendarScreen()),
      ),

      GoRoute(
        path: AppRoutes.tasks,
        name: 'tasks',
        pageBuilder: (context, state) =>
            _slidePage(state, const TaskListScreen()),
      ),

      GoRoute(
        path: AppRoutes.addTask,
        name: 'add-task',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final isPersonal = extra?['isPersonal'] as bool? ?? false;
          final employeeId = extra?['employeeId'] as String?;

          return _slidePage(
              state,
              AddEditTaskScreen(
                isPersonal: isPersonal,
                initialEmployeeId: employeeId,
              ));
        },
      ),

      GoRoute(
        path: AppRoutes.taskDetail,
        name: 'task-detail',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, TaskDetailsScreen(taskId: id));
        },
      ),

      GoRoute(
        path: AppRoutes.taskProgress,
        name: 'task-progress',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, TaskProgressScreen(taskId: id));
        },
      ),

      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        pageBuilder: (context, state) =>
            _slidePage(state, const ProfileScreen()),
      ),

      GoRoute(
        path: AppRoutes.notifications,
        name: 'notifications',
        pageBuilder: (context, state) =>
            _slidePage(state, const NotificationScreen()),
      ),

      GoRoute(
        path: AppRoutes.locationTracking,
        name: 'location-tracking',
        pageBuilder: (context, state) =>
            _slidePage(state, const LocationTrackingScreen()),
      ),

      GoRoute(
        path: AppRoutes.reports,
        name: 'daily-reports',
        pageBuilder: (context, state) =>
            _slidePage(state, const ReportsListScreen()),
      ),

      GoRoute(
        path: AppRoutes.addReport,
        name: 'add-report',
        pageBuilder: (context, state) =>
            _slidePage(state, const AddEditReportScreen()),
      ),

      GoRoute(
        path: AppRoutes.reportDetail,
        name: 'report-detail',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, ReportDetailsScreen(reportId: id));
        },
      ),

      GoRoute(
        path: AppRoutes.editReport,
        name: 'edit-report',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, AddEditReportScreen(reportId: id));
        },
      ),

      GoRoute(
        path: AppRoutes.dailyHours,
        name: 'daily_hours',
        pageBuilder: (context, state) =>
            _slidePage(state, const DailyHoursScreen()),
      ),

      GoRoute(
        path: AppRoutes.productivity,
        name: 'productivity_insights',
        pageBuilder: (context, state) =>
            _slidePage(state, const ProductivityScreen()),
      ),

      GoRoute(
        path: AppRoutes.employeeManagement,
        name: 'employee-management',
        pageBuilder: (context, state) =>
            _slidePage(state, const EmployeeManagementScreen()),
      ),

      GoRoute(
        path: AppRoutes.adminLiveMap,
        name: 'admin-live-map',
        pageBuilder: (context, state) {
          final employeeId = state.extra as String?;
          return _slidePage(state, AdminFullMapScreen(initialEmployeeId: employeeId));
        },
      ),

      GoRoute(
        path: AppRoutes.addEmployee,
        name: 'add-employee',
        pageBuilder: (context, state) =>
            _slidePage(state, const AddEditEmployeeScreen()),
      ),

      GoRoute(
        path: AppRoutes.employeeDetail,
        name: 'employee-detail',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, EmployeeDetailsScreen(employeeId: id));
        },
      ),

      GoRoute(
        path: AppRoutes.editEmployee,
        name: 'edit-employee',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slidePage(state, AddEditEmployeeScreen(employeeId: id));
        },
      ),

      GoRoute(
        path: AppRoutes.attendanceOverview,
        name: 'attendance-overview',
        pageBuilder: (context, state) =>
            _slidePage(state, const AdminAttendanceOverviewScreen()),
      ),

      GoRoute(
        path: AppRoutes.adminAttendanceCalendar,
        name: 'admin-attendance-calendar',
        pageBuilder: (context, state) =>
            _slidePage(state, const AdminAttendanceCalendarScreen()),
      ),

      GoRoute(
        path: AppRoutes.taskManagement,
        name: 'task-management',
        pageBuilder: (context, state) =>
            _slidePage(state, const AdminTaskManagementScreen()),
      ),

      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        pageBuilder: (context, state) =>
            _slidePage(state, const AdminSettingsScreen()),
      ),

      GoRoute(
        path: AppRoutes.adminReports,
        name: 'admin-reports',
        pageBuilder: (context, state) =>
            _slidePage(state, const AdminReportsAnalyticsScreen()),
      ),

      GoRoute(
        path: AppRoutes.auditLogs,
        name: 'audit-logs',
        pageBuilder: (context, state) =>
            _slidePage(state, const AuditLogsScreen()),
      ),

      // Legacy /dashboard — redirect handled in [redirect] above
      GoRoute(
        path: AppRoutes.dashboard,
        name: 'dashboard-legacy',
        redirect: (context, state) {
          final auth = ref.read(authStateProvider);
          return auth.role == UserRole.admin
              ? AppRoutes.adminDashboard
              : AppRoutes.employeeDashboard;
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text(
          'Operational Fault: ${state.matchedLocation} not found',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    ),
  );
});

// ── Page transition helpers ──────────────────────────────────────────────────

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 400),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeThroughTransition(animation: animation, child: child);
    },
  );
}

CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child,
    {Offset begin = const Offset(1.0, 0.0)}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 400),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final tween = Tween(
        begin: begin,
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic));

      return SlideTransition(
        position: animation.drive(tween),
        child: FadeTransition(opacity: animation, child: child),
      );
    },
  );
}

// Custom FadeThrough implementation since 'animations' package is missing
class FadeThroughTransition extends StatelessWidget {
  const FadeThroughTransition({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOut),
        ),
        child: child,
      ),
    );
  }
}
