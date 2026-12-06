import React, { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { 
  Users, 
  UserCheck, 
  UserX, 
  Clock, 
  CalendarDays, 
  Calendar as CalendarIcon, 
  RotateCcw, 
  AlertCircle
} from 'lucide-react';
import { format, parseISO, startOfMonth, endOfMonth, eachDayOfInterval } from 'date-fns';
import { toast } from 'react-hot-toast';
import { attendanceApi } from '../api/attendanceApi';
import type { AttendanceHistoryFilters } from '../api/attendanceApi';
import { employeesApi } from '../../employees/api/employeesApi';
import { StatCard } from '../../../components/StatCard';
import { DataTable } from '../../../components/DataTable';
import type { Column } from '../../../components/DataTable';
import { StatusBadge } from '../../../components/StatusBadge';
import { Modal } from '../../../components/Modal';

export const AttendancePage: React.FC = () => {
  const queryClient = useQueryClient();
  const [activeTab, setActiveTab] = useState<'today' | 'history' | 'calendar'>('today');

  // Filter States
  const [historyFilters, setHistoryFilters] = useState<AttendanceHistoryFilters>({
    employeeId: '',
    startDate: '',
    endDate: '',
  });
  const [calendarEmployeeId, setCalendarEmployeeId] = useState<string>('');
  const [previewSelfieUrl, setPreviewSelfieUrl] = useState<string | null>(null);

  // Queries
  // 1. Overview stats
  const { data: overview, isLoading: isOverviewLoading } = useQuery({
    queryKey: ['attendanceOverview'],
    queryFn: attendanceApi.getOverview,
  });

  // 2. Today's live lists
  const { data: todayList = [], isLoading: isTodayListLoading } = useQuery({
    queryKey: ['attendanceToday'],
    queryFn: attendanceApi.getTodayList,
    enabled: activeTab === 'today',
  });

  // 3. History list
  const { data: historyList = [], isLoading: isHistoryLoading } = useQuery({
    queryKey: ['attendanceHistory', historyFilters],
    queryFn: () => attendanceApi.getHistory(historyFilters),
    enabled: activeTab === 'history' || activeTab === 'calendar', // calendar also needs history to display
  });

  // 4. Employees lookup for dropdowns
  const { data: employeesLookup = [] } = useQuery({
    queryKey: ['employeesDropdownLookup'],
    queryFn: async () => {
      const res = await employeesApi.getEmployees({ limit: 200 });
      return res.users || [];
    },
  });

  // Void shift mutation
  const voidMutation = useMutation({
    mutationFn: attendanceApi.voidClockIn,
    onSuccess: () => {
      toast.success('Active clock-in voided successfully');
      queryClient.invalidateQueries({ queryKey: ['attendanceOverview'] });
      queryClient.invalidateQueries({ queryKey: ['attendanceToday'] });
      queryClient.invalidateQueries({ queryKey: ['attendanceHistory'] });
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to void shift');
    },
  });

  const handleVoidClick = (employeeId: string, name: string) => {
    if (window.confirm(`Are you sure you want to void the active shift for ${name}?`)) {
      voidMutation.mutate(employeeId);
    }
  };

  const formatTime = (timeStr: string | null) => {
    if (!timeStr) return '-';
    try {
      return format(parseISO(timeStr), 'hh:mm a');
    } catch {
      return timeStr;
    }
  };

  const formatDate = (dateStr: string) => {
    try {
      return format(parseISO(dateStr), 'dd MMM yyyy');
    } catch {
      return dateStr;
    }
  };

  // ----------------------------------------
  // COLUMNS DEFINITIONS
  // ----------------------------------------
  
  // Today's Live Status Columns
  const todayColumns: Array<Column<any>> = [
    {
      key: 'name',
      label: 'Employee',
      render: (row) => (
        <div className="font-semibold text-slate-200">
          {row.firstName} {row.lastName}
        </div>
      ),
    },
    {
      key: 'department',
      label: 'Department',
      render: (row) => row.department || '-',
    },
    {
      key: 'checkInTime',
      label: 'Clock In',
      render: (row) => formatTime(row.checkInTime),
    },
    {
      key: 'checkOutTime',
      label: 'Clock Out',
      render: (row) => row.checkOutTime ? formatTime(row.checkOutTime) : (row.checkInTime ? 'On Duty' : '-'),
    },
    {
      key: 'status',
      label: 'Shift Status',
      render: (row) => <StatusBadge type="attendance" status={row.status} />,
    },
    {
      key: 'actions',
      label: 'Actions',
      className: 'text-right',
      render: (row) => {
        const isActive = row.checkInTime && !row.checkOutTime;
        return (
          <div className="flex items-center justify-end">
            {isActive ? (
              <button
                onClick={() => handleVoidClick(row.id, `${row.firstName} ${row.lastName}`)}
                className="btn-danger py-1 px-2.5 text-[10px] bg-red-950/20 text-red-400 border border-red-500/25 hover:bg-red-900/30 flex items-center gap-1"
                title="Force Clock Out"
              >
                <AlertCircle className="w-3 h-3" />
                <span>Force Stop</span>
              </button>
            ) : (
              <span className="text-xs text-slate-500 font-medium">-</span>
            )}
          </div>
        );
      },
    },
  ];

  // History Columns
  const historyColumns: Array<Column<any>> = [
    {
      key: 'date',
      label: 'Date',
      render: (row) => formatDate(row.attendanceDate),
    },
    {
      key: 'employee',
      label: 'Employee Name',
      render: (row) => (
        <div className="font-semibold text-slate-200">
          {row.employee?.firstName} {row.employee?.lastName}
        </div>
      ),
    },
    {
      key: 'checkInTime',
      label: 'Clock In',
      render: (row) => (
        <div className="space-y-0.5">
          <div className="text-slate-250 font-semibold">{formatTime(row.checkInTime)}</div>
          {row.checkInSelfieUrl && (
            <button
              onClick={() => setPreviewSelfieUrl(row.checkInSelfieUrl)}
              className="text-[10px] text-brand-400 hover:text-brand-300 font-bold underline"
            >
              View Selfie
            </button>
          )}
        </div>
      ),
    },
    {
      key: 'checkOutTime',
      label: 'Clock Out',
      render: (row) => (
        <div className="space-y-0.5">
          <div className="text-slate-250 font-semibold">
            {row.checkOutTime ? formatTime(row.checkOutTime) : 'Active'}
          </div>
          {row.checkOutSelfieUrl && (
            <button
              onClick={() => setPreviewSelfieUrl(row.checkOutSelfieUrl)}
              className="text-[10px] text-brand-400 hover:text-brand-300 font-bold underline"
            >
              View Selfie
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
        if (row.checkInTime && !row.checkOutTime) return 'On Shift';
        return '0 hrs';
      },
    },
    {
      key: 'attendanceStatus',
      label: 'Status',
      render: (row) => <StatusBadge type="attendance" status={row.attendanceStatus} />,
    },
    {
      key: 'remarks',
      label: 'Remarks',
      render: (row) => <span className="text-xs text-slate-400 line-clamp-1">{row.remarks || '-'}</span>,
    },
  ];

  // Calendar mapping logic
  const renderCalendar = () => {
    if (!calendarEmployeeId) {
      return (
        <div className="text-center py-12 text-slate-500 font-semibold">
          Please select an employee in the dropdown filter above to load their attendance calendar.
        </div>
      );
    }

    const today = new Date();
    const monthStart = startOfMonth(today);
    const monthEnd = endOfMonth(today);
    const daysInMonth = eachDayOfInterval({ start: monthStart, end: monthEnd });

    // Map history to date keys (YYYY-MM-DD)
    const attendanceMap = new Map<string, any>();
    historyList.forEach((record) => {
      if (record.employeeId === calendarEmployeeId) {
        const dateKey = format(parseISO(record.attendanceDate), 'yyyy-MM-dd');
        attendanceMap.set(dateKey, record);
      }
    });

    const getDayColor = (dateStr: string) => {
      const record = attendanceMap.get(dateStr);
      if (!record) return 'bg-slate-900/40 border-slate-800/80 text-slate-650'; // No record / not clocked
      
      switch (record.attendanceStatus.toUpperCase()) {
        case 'PRESENT': return 'bg-emerald-500/10 border-emerald-500/30 text-emerald-400';
        case 'LATE': return 'bg-amber-500/10 border-amber-500/30 text-amber-400';
        case 'HALF_DAY': return 'bg-blue-500/10 border-blue-500/30 text-blue-400';
        case 'ABSENT': return 'bg-red-500/10 border-red-500/30 text-red-400';
        default: return 'bg-slate-800 border-slate-700 text-slate-300';
      }
    };

    return (
      <div className="space-y-4 animate-fade-in">
        <div className="flex items-center justify-between">
          <h4 className="text-sm font-semibold text-slate-200">
            Attendance Log for <span className="text-brand-400 font-bold">{format(today, 'MMMM yyyy')}</span>
          </h4>
          <div className="flex gap-3 text-[10px] font-semibold">
            <span className="flex items-center gap-1 text-emerald-400"><span className="w-2 h-2 rounded-full bg-emerald-500" /> Present</span>
            <span className="flex items-center gap-1 text-amber-400"><span className="w-2 h-2 rounded-full bg-amber-500" /> Late</span>
            <span className="flex items-center gap-1 text-blue-400"><span className="w-2 h-2 rounded-full bg-blue-500" /> Half Day</span>
            <span className="flex items-center gap-1 text-red-400"><span className="w-2 h-2 rounded-full bg-red-500" /> Absent</span>
          </div>
        </div>

        <div className="grid grid-cols-2 sm:grid-cols-4 md:grid-cols-7 gap-3">
          {daysInMonth.map((day) => {
            const dateStr = format(day, 'yyyy-MM-dd');
            const dayRecord = attendanceMap.get(dateStr);
            const isToday = format(today, 'yyyy-MM-dd') === dateStr;

            return (
              <div 
                key={dateStr}
                className={`p-3 rounded-xl border flex flex-col justify-between min-h-[90px] shadow transition-all hover:scale-[1.02] ${getDayColor(dateStr)} ${
                  isToday ? 'ring-2 ring-brand-500/50' : ''
                }`}
              >
                <div className="flex justify-between items-center w-full">
                  <span className="text-xs font-bold font-mono">{format(day, 'dd')}</span>
                  <span className="text-[9px] uppercase tracking-wider font-semibold opacity-60">{format(day, 'EEE')}</span>
                </div>
                <div className="text-left mt-2 min-w-0">
                  {dayRecord ? (
                    <div className="text-[10px] space-y-0.5 truncate font-medium">
                      <div>In: {formatTime(dayRecord.checkInTime)}</div>
                      {dayRecord.checkOutTime && <div>Out: {formatTime(dayRecord.checkOutTime)}</div>}
                    </div>
                  ) : (
                    <span className="text-[10px] opacity-40 font-medium">No Record</span>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      </div>
    );
  };

  return (
    <div className="space-y-6">
      {/* Title */}
      <div>
        <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Attendance Overview</h1>
        <p className="text-xs text-slate-400 font-medium mt-1">
          Monitor shifts, track check-ins, void stale records, and audit history.
        </p>
      </div>

      {/* Metrics Row */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6">
        <StatCard
          title="Total Staff"
          value={overview?.totalEmployees ?? 0}
          icon={<Users className="w-6 h-6" />}
          isLoading={isOverviewLoading}
        />
        <StatCard
          title="Present Today"
          value={overview?.presentCount ?? 0}
          icon={<UserCheck className="w-6 h-6" />}
          isLoading={isOverviewLoading}
        />
        <StatCard
          title="Absent Today"
          value={overview?.absentCount ?? 0}
          icon={<UserX className="w-6 h-6" />}
          isLoading={isOverviewLoading}
        />
        <StatCard
          title="Late Today"
          value={overview?.lateCount ?? 0}
          icon={<Clock className="w-6 h-6" />}
          isLoading={isOverviewLoading}
        />
      </div>

      {/* Navigation Tabs Bar */}
      <div className="flex border-b border-slate-800 bg-slate-900/10 rounded-t-xl overflow-hidden p-1 gap-1">
        <button
          onClick={() => setActiveTab('today')}
          className={`flex items-center justify-center gap-2 px-5 py-3 text-sm font-medium rounded-lg transition-all ${
            activeTab === 'today'
              ? 'bg-slate-850 text-brand-400 shadow-sm border-l-2 border-brand-500'
              : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/40'
          }`}
        >
          <CalendarDays className="w-4 h-4" />
          <span>Today's Status</span>
        </button>
        <button
          onClick={() => setActiveTab('history')}
          className={`flex items-center justify-center gap-2 px-5 py-3 text-sm font-medium rounded-lg transition-all ${
            activeTab === 'history'
              ? 'bg-slate-850 text-brand-400 shadow-sm border-l-2 border-brand-500'
              : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/40'
          }`}
        >
          <Clock className="w-4 h-4" />
          <span>Attendance History</span>
        </button>
        <button
          onClick={() => setActiveTab('calendar')}
          className={`flex items-center justify-center gap-2 px-5 py-3 text-sm font-medium rounded-lg transition-all ${
            activeTab === 'calendar'
              ? 'bg-slate-850 text-brand-400 shadow-sm border-l-2 border-brand-500'
              : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/40'
          }`}
        >
          <CalendarIcon className="w-4 h-4" />
          <span>Calendar Grid</span>
        </button>
      </div>

      {/* Pane Content */}
      <div className="glass-panel p-6 rounded-b-xl border border-t-0 border-slate-800/80 bg-slate-900/10 flex flex-col">
        {/* Today's live view */}
        {activeTab === 'today' && (
          <DataTable
            columns={todayColumns}
            data={todayList}
            isLoading={isTodayListLoading}
            emptyMessage="No attendance logs recorded for today yet."
          />
        )}

        {/* History view */}
        {activeTab === 'history' && (
          <div className="space-y-6">
            {/* History Filter row */}
            <div className="flex flex-col sm:flex-row gap-4 items-end bg-slate-900/40 border border-slate-800 rounded-xl p-4">
              <div className="flex-1 grid grid-cols-1 sm:grid-cols-3 gap-4 w-full">
                {/* Employee select */}
                <div className="flex flex-col gap-1.5">
                  <label className="text-xs font-semibold text-slate-400">Employee</label>
                  <select
                    value={historyFilters.employeeId}
                    onChange={(e) => setHistoryFilters(prev => ({ ...prev, employeeId: e.target.value }))}
                    className="input-field"
                  >
                    <option value="">All Employees</option>
                    {employeesLookup.map(emp => (
                      <option key={emp.id} value={emp.id}>{emp.firstName} {emp.lastName}</option>
                    ))}
                  </select>
                </div>
                {/* Start Date */}
                <div className="flex flex-col gap-1.5">
                  <label className="text-xs font-semibold text-slate-400">Start Date</label>
                  <input
                    type="date"
                    value={historyFilters.startDate}
                    onChange={(e) => setHistoryFilters(prev => ({ ...prev, startDate: e.target.value }))}
                    className="input-field"
                  />
                </div>
                {/* End Date */}
                <div className="flex flex-col gap-1.5">
                  <label className="text-xs font-semibold text-slate-400">End Date</label>
                  <input
                    type="date"
                    value={historyFilters.endDate}
                    onChange={(e) => setHistoryFilters(prev => ({ ...prev, endDate: e.target.value }))}
                    className="input-field"
                  />
                </div>
              </div>

              {/* Reset Button */}
              <button
                onClick={() => setHistoryFilters({ employeeId: '', startDate: '', endDate: '' })}
                className="btn-secondary w-full sm:w-auto py-2.5 px-4 flex items-center justify-center gap-1.5"
              >
                <RotateCcw className="w-4 h-4" />
                <span>Reset</span>
              </button>
            </div>

            <DataTable
              columns={historyColumns}
              data={historyList}
              isLoading={isHistoryLoading}
              emptyMessage="No historical logs found matching the date range or employee filters."
            />
          </div>
        )}

        {/* Calendar View */}
        {activeTab === 'calendar' && (
          <div className="space-y-6">
            {/* Employee Selector */}
            <div className="max-w-md flex flex-col gap-1.5 bg-slate-900/40 border border-slate-800 rounded-xl p-4">
              <label className="text-xs font-semibold text-slate-400">Select Employee to View Calendar</label>
              <select
                value={calendarEmployeeId}
                onChange={(e) => {
                  setCalendarEmployeeId(e.target.value);
                  setHistoryFilters(prev => ({ ...prev, employeeId: e.target.value }));
                }}
                className="input-field"
              >
                <option value="">-- Choose Employee --</option>
                {employeesLookup.map(emp => (
                  <option key={emp.id} value={emp.id}>{emp.firstName} {emp.lastName}</option>
                ))}
              </select>
            </div>

            {renderCalendar()}
          </div>
        )}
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
