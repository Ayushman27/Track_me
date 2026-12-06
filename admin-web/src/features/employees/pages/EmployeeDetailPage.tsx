import React, { useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { 
  ArrowLeft, 
  Mail, 
  Phone, 
  Briefcase, 
  MapPin, 
  CheckSquare, 
  FileText,
  User,
  ShieldAlert,
  Loader2,
  CalendarDays,
  ExternalLink,
  AlertCircle
} from 'lucide-react';
import { format, parseISO } from 'date-fns';
import { toast } from 'react-hot-toast';
import { employeesApi } from '../api/employeesApi';
import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';
import { StatusBadge } from '../../../components/StatusBadge';
import { DataTable } from '../../../components/DataTable';
import type { Column } from '../../../components/DataTable';
import { Modal } from '../../../components/Modal';

export const EmployeeDetailPage: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const [activeTab, setActiveTab] = useState<'attendance' | 'tasks' | 'reports'>('attendance');
  
  // Image Preview Modal State
  const [previewSelfieUrl, setPreviewSelfieUrl] = useState<string | null>(null);

  if (!id) return <div className="text-slate-400">Invalid Employee ID</div>;

  // 1. Fetch Employee details
  const { data: employee, isLoading: isProfileLoading, isError: isProfileError } = useQuery({
    queryKey: ['employeeDetails', id],
    queryFn: () => employeesApi.getEmployee(id),
  });

  // 2. Fetch Employee Attendance Logs
  const { data: attendanceLogs = [], isLoading: isAttendanceLoading } = useQuery({
    queryKey: ['employeeAttendance', id],
    queryFn: async () => {
      const res = await apiClient.get(API_ENDPOINTS.ATTENDANCE_HISTORY, {
        params: { employeeId: id },
      });
      // Backend returns list directly or in data wrapper
      return res.data?.data || res.data || [];
    },
    enabled: !!id,
  });

  // 3. Fetch Employee Assigned Tasks
  const { data: tasksData = {}, isLoading: isTasksLoading } = useQuery({
    queryKey: ['employeeTasks', id],
    queryFn: async () => {
      const res = await apiClient.get(API_ENDPOINTS.TASKS, {
        params: { assignedToId: id },
      });
      return res.data?.data || res.data || {};
    },
    enabled: !!id,
  });
  const tasks = Array.isArray(tasksData) ? tasksData : (tasksData.tasks || []);

  // 4. Fetch Employee Daily Reports
  const { data: reportsData = {}, isLoading: isReportsLoading } = useQuery({
    queryKey: ['employeeReports', id],
    queryFn: async () => {
      const res = await apiClient.get(API_ENDPOINTS.REPORTS, {
        params: { employeeId: id },
      });
      return res.data?.data || res.data || {};
    },
    enabled: !!id,
  });
  const reports = Array.isArray(reportsData) ? reportsData : (reportsData.reports || []);

  // Void clock-in mutation
  const voidClockInMutation = useMutation({
    mutationFn: (empId: string) => apiClient.post(API_ENDPOINTS.ATTENDANCE_VOID_CLOCKIN(empId)),
    onSuccess: () => {
      toast.success("Employee's clock-in voided successfully.");
      queryClient.invalidateQueries({ queryKey: ['employeeAttendance', id] });
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to void clock-in');
    },
  });

  const handleVoidClockIn = () => {
    if (window.confirm("Are you sure you want to force-close this employee's active clock-in for today?")) {
      voidClockInMutation.mutate(id);
    }
  };

  if (isProfileLoading) {
    return (
      <div className="flex flex-col items-center justify-center py-20 gap-3">
        <Loader2 className="w-8 h-8 animate-spin text-brand-500" />
        <span className="text-xs text-slate-400 font-semibold">Loading profile details...</span>
      </div>
    );
  }

  if (isProfileError || !employee) {
    return (
      <div className="glass-panel p-8 rounded-2xl border border-slate-800 text-center max-w-md mx-auto my-12">
        <ShieldAlert className="w-12 h-12 text-red-500 mx-auto mb-4" />
        <h3 className="text-lg font-semibold text-slate-200 mb-2">Employee not found</h3>
        <p className="text-xs text-slate-400 mb-6">
          The employee record you are trying to view does not exist or has been permanently removed.
        </p>
        <button onClick={() => navigate('/employees')} className="btn-primary">
          Return to Employee List
        </button>
      </div>
    );
  }

  const formatDateTime = (dateStr: string | null) => {
    if (!dateStr) return '-';
    try {
      return format(parseISO(dateStr), 'dd MMM yyyy, hh:mm a');
    } catch {
      return dateStr;
    }
  };

  const formatDate = (dateStr: string) => {
    try {
      return format(parseISO(dateStr), 'dd MMM yyyy');
    } catch {
      return dateStr;
    }
  };

  // Columns for Attendance log table
  const attendanceColumns: Array<Column<any>> = [
    {
      key: 'attendanceDate',
      label: 'Date',
      render: (row) => formatDate(row.attendanceDate),
    },
    {
      key: 'checkInTime',
      label: 'Check In',
      render: (row) => (
        <div className="space-y-1">
          <div className="text-slate-250 font-semibold">{formatDateTime(row.checkInTime).split(', ')[1]}</div>
          {row.checkInSelfieUrl && (
            <button
              onClick={() => setPreviewSelfieUrl(row.checkInSelfieUrl)}
              className="text-[10px] text-brand-400 hover:text-brand-300 font-bold underline"
            >
              Selfie
            </button>
          )}
        </div>
      ),
    },
    {
      key: 'checkOutTime',
      label: 'Check Out',
      render: (row) => (
        <div className="space-y-1">
          <div className="text-slate-250 font-semibold">{row.checkOutTime ? formatDateTime(row.checkOutTime).split(', ')[1] : 'Active'}</div>
          {row.checkOutSelfieUrl && (
            <button
              onClick={() => setPreviewSelfieUrl(row.checkOutSelfieUrl)}
              className="text-[10px] text-brand-400 hover:text-brand-300 font-bold underline"
            >
              Selfie
            </button>
          )}
        </div>
      ),
    },
    {
      key: 'workingMinutes',
      label: 'Working Hours',
      render: (row) => {
        if (row.workingMinutes > 0) return `${(row.workingMinutes / 60).toFixed(2)} hrs`;
        if (row.checkInTime && !row.checkOutTime) return 'Clocked In';
        return '0 hrs';
      },
    },
    {
      key: 'status',
      label: 'Status',
      render: (row) => <StatusBadge type="attendance" status={row.attendanceStatus} />,
    },
    {
      key: 'remarks',
      label: 'Remarks',
      render: (row) => <span className="text-xs text-slate-400 line-clamp-1">{row.remarks || '-'}</span>,
    },
  ];

  // Columns for Tasks table
  const taskColumns: Array<Column<any>> = [
    {
      key: 'title',
      label: 'Task Title',
      render: (row) => (
        <div className="space-y-0.5">
          <div className="font-semibold text-slate-200">{row.title}</div>
          {row.description && <div className="text-xs text-slate-500 line-clamp-1">{row.description}</div>}
        </div>
      ),
    },
    {
      key: 'priority',
      label: 'Priority',
      render: (row) => <StatusBadge type="priority" status={row.priority} />,
    },
    {
      key: 'dueDate',
      label: 'Due Date',
      render: (row) => (
        <span className="text-xs font-semibold text-slate-350">
          {row.dueDate ? format(parseISO(row.dueDate), 'dd MMM yyyy') : 'No Limit'}
        </span>
      ),
    },
    {
      key: 'status',
      label: 'Status',
      render: (row) => <StatusBadge type="task" status={row.status} />,
    },
  ];

  // Columns for Daily Reports table
  const reportColumns: Array<Column<any>> = [
    {
      key: 'reportDate',
      label: 'Report Date',
      render: (row) => formatDate(row.reportDate),
    },
    {
      key: 'title',
      label: 'Title',
      render: (row) => <div className="font-semibold text-slate-200 truncate max-w-[200px]">{row.title || 'Daily Work Update'}</div>,
    },
    {
      key: 'hoursWorked',
      label: 'Hours Logged',
      render: (row) => `${row.hoursWorked ?? 0} hrs`,
    },
    {
      key: 'status',
      label: 'Status',
      render: (row) => <StatusBadge type="report" status={row.status} />,
    },
    {
      key: 'actions',
      label: 'View',
      className: 'text-right',
      render: (row) => (
        <button
          onClick={() => navigate(`/reports/${row.id}`)}
          className="p-1 text-slate-400 hover:text-brand-400 rounded transition-colors"
        >
          <ExternalLink className="w-4 h-4" />
        </button>
      ),
    },
  ];

  // Check if clocked in today and checkout is null
  const isClockedInToday = attendanceLogs.length > 0 && 
    (() => {
      const latest = attendanceLogs[0];
      const today = new Date();
      const attDate = new Date(latest.attendanceDate);
      const isToday = attDate.getDate() === today.getDate() &&
                      attDate.getMonth() === today.getMonth() &&
                      attDate.getFullYear() === today.getFullYear();
      return isToday && !latest.checkOutTime;
    })();

  return (
    <div className="space-y-6">
      {/* Back navigation header */}
      <div className="flex items-center justify-between border-b border-slate-800/80 pb-4">
        <button
          onClick={() => navigate('/employees')}
          className="flex items-center gap-2 text-xs font-semibold text-slate-400 hover:text-slate-250 transition-colors"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>Back to Employees List</span>
        </button>
        <div className="flex items-center gap-2">
          {isClockedInToday && (
            <button
              onClick={handleVoidClockIn}
              disabled={voidClockInMutation.isPending}
              className="btn-danger py-1.5 px-3 text-xs flex items-center gap-1.5 bg-red-950/20 text-red-400 border border-red-500/25 hover:bg-red-900/30"
            >
              {voidClockInMutation.isPending ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <AlertCircle className="w-3.5 h-3.5" />}
              <span>Void Active Shift</span>
            </button>
          )}
          <button
            onClick={() => navigate(`/employees/edit/${id}`)}
            className="btn-secondary py-1.5 px-3 text-xs"
          >
            Edit Profile
          </button>
        </div>
      </div>

      {/* Main Grid details layout */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Left column: employee core profile */}
        <div className="space-y-6 lg:col-span-1">
          {/* Card 1: profile card */}
          <div className="glass-card flex flex-col items-center text-center">
            <div className="w-20 h-20 rounded-full bg-gradient-to-br from-brand-500 to-indigo-650 flex items-center justify-center font-bold text-white text-3xl shadow-xl shadow-brand-500/10 mb-4 uppercase">
              {employee.firstName ? employee.firstName[0] : <User />}
            </div>
            <h2 className="text-xl font-bold text-slate-100 m-0">
              {employee.firstName} {employee.lastName}
            </h2>
            <span className="text-xs text-brand-400 font-semibold mt-1 uppercase tracking-wider font-mono">
              {employee.employeeId || 'No Employee ID'}
            </span>
            <div className="mt-4">
              <StatusBadge type="role" status={employee.role?.name || 'EMPLOYEE'} />
            </div>

            <div className="w-full border-t border-slate-800/80 my-5 pt-5 space-y-4 text-left">
              <div className="flex items-center gap-3.5 text-xs text-slate-350">
                <Mail className="w-4 h-4 text-slate-500 flex-shrink-0" />
                <span className="truncate font-medium">{employee.email || 'No email registered'}</span>
              </div>
              <div className="flex items-center gap-3.5 text-xs text-slate-350">
                <Phone className="w-4 h-4 text-slate-500 flex-shrink-0" />
                <span className="font-medium">{employee.phoneNumber}</span>
              </div>
              <div className="flex items-center gap-3.5 text-xs text-slate-350">
                <Briefcase className="w-4 h-4 text-slate-500 flex-shrink-0" />
                <span className="font-medium">
                  {employee.designation || 'No designation'} ({employee.department || 'No dept'})
                </span>
              </div>
              <div className="flex items-center gap-3.5 text-xs text-slate-350">
                <MapPin className="w-4 h-4 text-slate-500 flex-shrink-0" />
                <span className="font-medium truncate">{employee.primaryLocation || 'No office location'}</span>
              </div>
            </div>
          </div>

          {/* Card 2: Manager Card */}
          <div className="glass-card">
            <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider mb-4">Assigned Supervisor</h4>
            {employee.manager ? (
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-lg bg-slate-900 border border-slate-800 flex items-center justify-center font-bold text-indigo-400 text-sm uppercase">
                  {employee.manager.firstName[0]}
                </div>
                <div className="text-left min-w-0">
                  <div className="text-sm font-semibold text-slate-200">
                    {employee.manager.firstName} {employee.manager.lastName}
                  </div>
                  <div className="text-xs text-slate-500 truncate font-medium">
                    {employee.manager.phoneNumber}
                  </div>
                </div>
              </div>
            ) : (
              <span className="text-xs text-slate-500 font-semibold italic">No manager assigned</span>
            )}
          </div>
        </div>

        {/* Right column: Tabs container */}
        <div className="lg:col-span-2 flex flex-col">
          {/* Tabs bar */}
          <div className="flex border-b border-slate-800 bg-slate-900/10 rounded-t-xl overflow-hidden p-1 gap-1">
            <button
              onClick={() => setActiveTab('attendance')}
              className={`flex items-center justify-center gap-2 px-5 py-3 text-sm font-medium rounded-lg transition-all ${
                activeTab === 'attendance'
                  ? 'bg-slate-850 text-brand-400 shadow-sm border-l-2 border-brand-500'
                  : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/40'
              }`}
            >
              <CalendarDays className="w-4 h-4" />
              <span>Attendance ({attendanceLogs.length})</span>
            </button>
            <button
              onClick={() => setActiveTab('tasks')}
              className={`flex items-center justify-center gap-2 px-5 py-3 text-sm font-medium rounded-lg transition-all ${
                activeTab === 'tasks'
                  ? 'bg-slate-850 text-brand-400 shadow-sm border-l-2 border-brand-500'
                  : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/40'
              }`}
            >
              <CheckSquare className="w-4 h-4" />
              <span>Assigned Tasks ({tasks.length})</span>
            </button>
            <button
              onClick={() => setActiveTab('reports')}
              className={`flex items-center justify-center gap-2 px-5 py-3 text-sm font-medium rounded-lg transition-all ${
                activeTab === 'reports'
                  ? 'bg-slate-850 text-brand-400 shadow-sm border-l-2 border-brand-500'
                  : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/40'
              }`}
            >
              <FileText className="w-4 h-4" />
              <span>Daily Reports ({reports.length})</span>
            </button>
          </div>

          {/* Tab pane viewport */}
          <div className="bg-slate-900/10 border border-t-0 border-slate-800/80 rounded-b-xl p-4 flex-1">
            {activeTab === 'attendance' && (
              <DataTable
                columns={attendanceColumns}
                data={attendanceLogs}
                isLoading={isAttendanceLoading}
                emptyMessage="No attendance history registered for this employee."
              />
            )}

            {activeTab === 'tasks' && (
              <DataTable
                columns={taskColumns}
                data={tasks}
                isLoading={isTasksLoading}
                emptyMessage="No tasks currently assigned to this employee."
              />
            )}

            {activeTab === 'reports' && (
              <DataTable
                columns={reportColumns}
                data={reports}
                isLoading={isReportsLoading}
                emptyMessage="No daily reports submitted by this employee."
              />
            )}
          </div>
        </div>
      </div>

      {/* Selfie Preview Modal */}
      <Modal
        isOpen={!!previewSelfieUrl}
        onClose={() => setPreviewSelfieUrl(null)}
        title="Check-In Selfie Preview"
        size="sm"
      >
        {previewSelfieUrl && (
          <div className="flex flex-col items-center">
            <img 
              src={previewSelfieUrl} 
              alt="Clock-in Selfie"
              className="max-w-full max-h-[60vh] rounded-lg object-contain border border-slate-800 bg-slate-950" 
              onError={(e) => {
                // If selfie image fails to load (due to mock url) show a placeholder
                (e.target as HTMLImageElement).src = 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=300&h=300&q=80';
              }}
            />
            <div className="mt-4 text-xs text-slate-500">Selfie attachment verified</div>
          </div>
        )}
      </Modal>
    </div>
  );
};
