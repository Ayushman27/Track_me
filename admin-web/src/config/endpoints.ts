export const API_ENDPOINTS = {
  // Auth
  LOGIN: '/auth/login-password',
  LOGOUT: '/auth/logout',
  REFRESH_TOKEN: '/auth/refresh-token',
  PROFILE: '/auth/profile',
  CHANGE_PASSWORD: '/auth/change-password',

  // Dashboard
  DASHBOARD_ADMIN: '/dashboard/admin',

  // Employees Management
  EMPLOYEES: '/admin/users',
  EMPLOYEE_DETAILS: (id: string) => `/admin/users/${id}`,
  EMPLOYEE_RESTORE: (id: string) => `/admin/users/${id}/restore`,

  // Attendance
  ATTENDANCE_OVERVIEW: '/admin/attendance/overview',
  ATTENDANCE_EMPLOYEES: '/admin/attendance/employees',
  ATTENDANCE_HISTORY: '/admin/attendance/history',
  ATTENDANCE_VOID_CLOCKIN: (employeeId: string) => `/admin/attendance/void-clock-in/${employeeId}`,

  // Tasks
  TASKS: '/admin/tasks',
  TASK_DETAILS: (id: string) => `/admin/tasks/${id}`,
  TASK_ATTACHMENTS: (id: string) => `/admin/tasks/${id}/attachments`,
  LOCATION_SUGGESTIONS: '/admin/tasks/location-suggestions',

  // Reports
  REPORTS: '/admin/reports',
  REPORTS_ALL: '/admin/reports/all',
  REPORTS_STATISTICS: '/admin/reports/statistics',
  REPORT_DETAILS: (id: string) => `/admin/reports/${id}`,
  REPORT_APPROVE: (id: string) => `/admin/reports/${id}/approve`,
  REPORT_REJECT: (id: string) => `/admin/reports/${id}/reject`,

  // Analytics & Audit
  ANALYTICS: '/admin/analytics',
  AUDIT_LOGS: '/admin/audit',

  // Settings
  SETTINGS: '/admin/settings',

  // Locations / Live Tracking
  LOCATIONS_CURRENT: '/admin/locations/current',
  LOCATIONS_HISTORY: '/admin/locations/history',
  LOCATION_EMPLOYEE: (id: string) => `/admin/location/employee/${id}`,

  // Notifications
  NOTIFICATIONS: '/admin/notifications',
  NOTIFICATIONS_READ_ALL: '/admin/notifications/read-all',
  NOTIFICATION_READ: (id: string) => `/admin/notifications/${id}/read`,
  NOTIFICATION_UNREAD: (id: string) => `/admin/notifications/${id}/unread`,
  NOTIFICATION_DELETE: (id: string) => `/admin/notifications/${id}`,
} as const;
