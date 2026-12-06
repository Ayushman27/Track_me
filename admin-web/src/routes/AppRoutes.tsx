import React from 'react';
import { Routes, Route, Navigate } from 'react-router-dom';
import { ProtectedRoute } from './ProtectedRoute';
import { AdminLayout } from '../layouts/AdminLayout';

// Feature Pages Imports
import { LoginPage } from '../features/auth/pages/LoginPage';
import { ProfilePage } from '../features/profile/pages/ProfilePage';
import { DashboardPage } from '../features/dashboard/pages/DashboardPage';
import { EmployeeListPage } from '../features/employees/pages/EmployeeListPage';
import { EmployeeDetailPage } from '../features/employees/pages/EmployeeDetailPage';
import { EmployeeFormPage } from '../features/employees/pages/EmployeeFormPage';
import { AttendancePage } from '../features/attendance/pages/AttendancePage';
import { TaskListPage } from '../features/tasks/pages/TaskListPage';
import { ReportListPage } from '../features/reports/pages/ReportListPage';
import { ReportDetailPage } from '../features/reports/pages/ReportDetailPage';
import { AnalyticsPage } from '../features/analytics/pages/AnalyticsPage';
import { LocationTrackingPage } from '../features/locations/pages/LocationTrackingPage';
import { NotificationsPage } from '../features/notifications/pages/NotificationsPage';
import { SettingsPage } from '../features/settings/pages/SettingsPage';
import { AuditLogPage } from '../features/settings/pages/AuditLogPage';

export const AppRoutes: React.FC = () => {
  return (
    <Routes>
      {/* Public Routes */}
      <Route path="/login" element={<LoginPage />} />

      {/* Protected Admin/Manager Routes */}
      <Route element={<ProtectedRoute />}>
        <Route
          path="/*"
          element={
            <AdminLayout>
              <Routes>
                {/* Default redirect to Dashboard */}
                <Route path="" element={<Navigate to="/dashboard" replace />} />
                
                {/* Dashboard */}
                <Route path="dashboard" element={<DashboardPage />} />

                {/* Profile */}
                <Route path="profile" element={<ProfilePage />} />

                {/* Employee Management */}
                <Route path="employees" element={<EmployeeListPage />} />
                <Route path="employees/add" element={<EmployeeFormPage />} />
                <Route path="employees/edit/:id" element={<EmployeeFormPage />} />
                <Route path="employees/:id" element={<EmployeeDetailPage />} />

                {/* Attendance */}
                <Route path="attendance" element={<AttendancePage />} />

                {/* Tasks */}
                <Route path="tasks" element={<TaskListPage />} />

                {/* Reports */}
                <Route path="reports" element={<ReportListPage />} />
                <Route path="reports/:id" element={<ReportDetailPage />} />

                {/* Analytics */}
                <Route path="analytics" element={<AnalyticsPage />} />

                {/* Location Tracking */}
                <Route path="location-tracking" element={<LocationTrackingPage />} />

                {/* Notifications */}
                <Route path="notifications" element={<NotificationsPage />} />

                {/* Settings */}
                <Route path="settings" element={<SettingsPage />} />

                {/* Audit Logs */}
                <Route path="audit-logs" element={<AuditLogPage />} />

                {/* 404 Catch-all */}
                <Route path="*" element={<Navigate to="/dashboard" replace />} />
              </Routes>
            </AdminLayout>
          }
        />
      </Route>

      {/* Root redirect */}
      <Route path="*" element={<Navigate to="/dashboard" replace />} />
    </Routes>
  );
};
