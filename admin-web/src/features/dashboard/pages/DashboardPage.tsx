import React from 'react';
import { useQuery } from '@tanstack/react-query';
import { 
  Users, 
  UserCheck, 
  Clock, 
  FileCheck, 
  AlertCircle, 
  Activity, 
  TrendingUp,
  RefreshCw,
  ClipboardList
} from 'lucide-react';
import { formatDistanceToNow, parseISO } from 'date-fns';
import { ResponsiveContainer, PieChart, Pie, Cell, BarChart, Bar, XAxis, YAxis, Tooltip } from 'recharts';
import { dashboardApi } from '../api/dashboardApi';
import { StatCard } from '../../../components/StatCard';
import { LoadingSkeleton } from '../../../components/LoadingSkeleton';

export const DashboardPage: React.FC = () => {
  const { data, isLoading, isError, refetch, isRefetching } = useQuery({
    queryKey: ['adminDashboard'],
    queryFn: dashboardApi.getAdminStats,
    refetchInterval: 60000, // Poll every minute to stay up-to-date
  });

  const getActionIcon = (action: string) => {
    const act = action.toUpperCase();
    if (act.includes('LOGIN')) return <Activity className="w-4 h-4 text-brand-400" />;
    if (act.includes('CHECK_IN') || act.includes('CLOCK_IN')) return <UserCheck className="w-4 h-4 text-emerald-400" />;
    if (act.includes('CHECK_OUT') || act.includes('CLOCK_OUT')) return <Clock className="w-4 h-4 text-amber-400" />;
    if (act.includes('REPORT')) return <FileCheck className="w-4 h-4 text-indigo-400" />;
    if (act.includes('TASK')) return <ClipboardList className="w-4 h-4 text-purple-400" />;
    return <Activity className="w-4 h-4 text-slate-400" />;
  };

  if (isError) {
    return (
      <div className="glass-panel rounded-2xl p-8 border border-slate-800 text-center max-w-md mx-auto my-12 flex flex-col items-center">
        <AlertCircle className="w-12 h-12 text-red-500 mb-4" />
        <h3 className="text-lg font-semibold text-slate-200 mb-2">Failed to load dashboard data</h3>
        <p className="text-xs text-slate-400 mb-6">
          There was an error communicating with the server. Please verify your connection or retry the request.
        </p>
        <button
          onClick={() => refetch()}
          className="btn-primary flex items-center gap-2"
        >
          <RefreshCw className="w-4 h-4" />
          <span>Retry Loading</span>
        </button>
      </div>
    );
  }

  // Chart data definitions
  const employeeData = data ? [
    { name: 'Working', value: data.workingEmployees, color: '#0ea5e9' }, // Sky-500
    { name: 'Available', value: data.availableEmployees, color: '#10b981' }, // Emerald-500
    { name: 'Absent', value: data.absentEmployees, color: '#ef4444' }, // Red-500
  ].filter(item => item.value > 0) : [];

  const taskData = data ? [
    { name: 'Completed', qty: data.completedTasks, fill: '#10b981' },
    { name: 'In Progress', qty: data.inProgressTasks, fill: '#0ea5e9' },
    { name: 'Pending', qty: data.pendingTasks, fill: '#64748b' },
    { name: 'Overdue', qty: data.overdueTasks, fill: '#ef4444' },
  ] : [];

  const formatActivityTime = (isoString: string) => {
    try {
      return formatDistanceToNow(parseISO(isoString), { addSuffix: true });
    } catch {
      return 'just now';
    }
  };

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Title block with refresh action */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Admin Dashboard</h1>
          <p className="text-xs text-slate-400 font-medium mt-1">
            Real-time operations tracking and key analytics overview.
          </p>
        </div>
        <button
          onClick={() => refetch()}
          disabled={isLoading || isRefetching}
          className="btn-secondary p-2.5 rounded-xl flex items-center justify-center text-slate-400 hover:text-slate-200 border border-slate-800 disabled:opacity-40"
        >
          <RefreshCw className={`w-4 h-4 ${isRefetching ? 'animate-spin' : ''}`} />
        </button>
      </div>

      {/* Stats Cards Row */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6">
        <StatCard
          title="Total Employees"
          value={data?.totalEmployees ?? 0}
          icon={<Users className="w-6 h-6" />}
          isLoading={isLoading}
        />
        <StatCard
          title="Active Shifts"
          value={`${data?.presentEmployees ?? 0} present`}
          icon={<UserCheck className="w-6 h-6" />}
          trend={{
            value: `${data?.todayAttendancePercentage ?? 0}%`,
            isPositive: (data?.todayAttendancePercentage ?? 0) >= 80,
            label: 'attendance rate',
          }}
          isLoading={isLoading}
        />
        <StatCard
          title="Active Tasks"
          value={data?.inProgressTasks ?? 0}
          icon={<ClipboardList className="w-6 h-6" />}
          trend={{
            value: data?.overdueTasks ?? 0,
            isPositive: (data?.overdueTasks ?? 0) === 0,
            label: 'overdue tasks',
          }}
          isLoading={isLoading}
        />
        <StatCard
          title="Pending Daily Reports"
          value={data?.pendingReports ?? 0}
          icon={<FileCheck className="w-6 h-6" />}
          trend={{
            value: data?.totalReports ?? 0,
            isPositive: true,
            label: 'reports submitted',
          }}
          isLoading={isLoading}
        />
      </div>

      {/* Analytics Charts Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Chart 1: Task status count */}
        <div className="glass-card lg:col-span-2 flex flex-col justify-between">
          <div>
            <h3 className="text-sm font-semibold text-slate-200 flex items-center gap-2 mb-1 uppercase tracking-wider">
              Task Status Distribution
            </h3>
            <p className="text-[11px] text-slate-500 font-medium mb-6">
              Visualizing the breakdown of current task progress indicators.
            </p>
          </div>
          <div className="h-64 w-full">
            {isLoading ? (
              <LoadingSkeleton className="h-full w-full rounded" />
            ) : taskData.length === 0 ? (
              <div className="h-full flex items-center justify-center text-xs text-slate-500 font-medium">No tasks logged</div>
            ) : (
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={taskData} margin={{ top: 10, right: 10, left: -25, bottom: 0 }}>
                  <XAxis dataKey="name" stroke="#475569" fontSize={11} tickLine={false} />
                  <YAxis stroke="#475569" fontSize={11} tickLine={false} />
                  <Tooltip
                    contentStyle={{ background: '#0f172a', border: '1px solid #334155', borderRadius: '8px' }}
                    labelStyle={{ color: '#94a3b8', fontSize: '12px', fontWeight: 'bold' }}
                    itemStyle={{ color: '#f1f5f9', fontSize: '12px' }}
                  />
                  <Bar dataKey="qty" radius={[4, 4, 0, 0]} barSize={40}>
                    {taskData.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.fill} />
                    ))}
                  </Bar>
                </BarChart>
              </ResponsiveContainer>
            )}
          </div>
        </div>

        {/* Chart 2: Employee Allocation (Donut Chart) */}
        <div className="glass-card flex flex-col justify-between">
          <div>
            <h3 className="text-sm font-semibold text-slate-200 flex items-center gap-2 mb-1 uppercase tracking-wider">
              Employee Today Status
            </h3>
            <p className="text-[11px] text-slate-500 font-medium mb-6">
              Proportional view of staff availability.
            </p>
          </div>
          <div className="h-64 w-full relative flex items-center justify-center">
            {isLoading ? (
              <LoadingSkeleton className="h-full w-full rounded" />
            ) : employeeData.length === 0 ? (
              <div className="text-xs text-slate-500 font-medium">No attendance logs today</div>
            ) : (
              <>
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie
                      data={employeeData}
                      cx="50%"
                      cy="50%"
                      innerRadius={60}
                      outerRadius={80}
                      paddingAngle={3}
                      dataKey="value"
                    >
                      {employeeData.map((entry, index) => (
                        <Cell key={`cell-${index}`} fill={entry.color} />
                      ))}
                    </Pie>
                    <Tooltip
                      contentStyle={{ background: '#0f172a', border: '1px solid #334155', borderRadius: '8px' }}
                      itemStyle={{ color: '#f1f5f9', fontSize: '12px' }}
                    />
                  </PieChart>
                </ResponsiveContainer>
                {/* Center text overlay */}
                <div className="absolute flex flex-col items-center justify-center text-center">
                  <span className="text-2xl font-bold text-white">{data?.presentEmployees ?? 0}</span>
                  <span className="text-[10px] text-slate-400 font-semibold uppercase tracking-wider">Present</span>
                </div>
              </>
            )}
          </div>
          {/* Legend indicators */}
          {!isLoading && employeeData.length > 0 && (
            <div className="flex justify-center gap-4 mt-2 text-xs">
              {employeeData.map((item, index) => (
                <div key={index} className="flex items-center gap-1.5 font-medium">
                  <span className="w-2.5 h-2.5 rounded-full" style={{ backgroundColor: item.color }} />
                  <span className="text-slate-350">{item.name} ({item.value})</span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {/* Recent Activity Feed */}
      <div className="glass-card">
        <div className="flex items-center justify-between border-b border-slate-800 pb-4 mb-4">
          <div className="flex items-center gap-2">
            <TrendingUp className="w-4 h-4 text-brand-500" />
            <h3 className="text-sm font-semibold text-slate-200 uppercase tracking-wider m-0">Recent Activity Logs</h3>
          </div>
          <span className="text-[10px] bg-slate-900 border border-slate-800 text-slate-400 font-bold px-2 py-0.5 rounded-full">
            Live Stream
          </span>
        </div>

        {isLoading ? (
          <div className="space-y-4">
            {Array.from({ length: 4 }).map((_, idx) => (
              <div key={idx} className="flex items-start gap-4">
                <LoadingSkeleton className="h-8 w-8 rounded-full flex-shrink-0" />
                <div className="flex-1 space-y-2">
                  <LoadingSkeleton className="h-4 w-48 rounded" />
                  <LoadingSkeleton className="h-3 w-72 rounded" />
                </div>
              </div>
            ))}
          </div>
        ) : !data || data.recentActivities.length === 0 ? (
          <div className="text-center py-8 text-xs text-slate-500 font-semibold">
            No recent activity logged in audit trails.
          </div>
        ) : (
          <div className="relative border-l border-slate-800 ml-4 space-y-6 py-2">
            {data.recentActivities.map((activity) => (
              <div key={activity.id} className="relative pl-7 group">
                {/* Visual Timeline Marker Node */}
                <div className="absolute -left-[14px] top-1.5 p-1 bg-slate-950 border border-slate-800 text-slate-450 group-hover:text-brand-400 group-hover:border-slate-700 rounded-full transition-colors z-10 shadow shadow-slate-950">
                  {getActionIcon(activity.action)}
                </div>

                <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-1">
                  <span className="text-sm font-semibold text-slate-200">
                    {activity.userName} <span className="text-slate-450 font-normal">performed</span> {activity.action.replace(/_/g, ' ').toLowerCase()}
                  </span>
                  <span className="text-[10px] text-slate-500 font-medium sm:text-right">
                    {formatActivityTime(activity.timestamp)}
                  </span>
                </div>
                
                {activity.details && (
                  <p className="text-xs text-slate-400 mt-1 leading-normal">
                    {activity.details}
                  </p>
                )}
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};
