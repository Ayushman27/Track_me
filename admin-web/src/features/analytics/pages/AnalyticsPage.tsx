import React from 'react';
import { useQuery } from '@tanstack/react-query';
import { 
  ResponsiveContainer, 
  AreaChart, 
  Area, 
  XAxis, 
  YAxis, 
  CartesianGrid, 
  Tooltip, 
  Legend, 
  PieChart, 
  Pie, 
  Cell, 
  BarChart, 
  Bar 
} from 'recharts';
import { 
  TrendingUp, 
  Users, 
  CheckSquare, 
  FileSpreadsheet, 
  Loader2,
  Calendar,
  Zap
} from 'lucide-react';
import { analyticsApi } from '../api/analyticsApi';
import { StatCard } from '../../../components/StatCard';

const COLORS = {
  working: '#10b981', // emerald
  available: '#06b6d4', // cyan
  onLeave: '#f59e0b', // amber
  absent: '#ef4444', // rose
  completed: '#10b981',
  inProgress: '#6366f1', // indigo
  pending: '#cbd5e1', // slate
  overdue: '#ef4444'
};

export const AnalyticsPage: React.FC = () => {
  // Queries
  // 1. Core Analytics
  const { data: metrics, isLoading: isMetricsLoading } = useQuery({
    queryKey: ['adminAnalyticsFull'],
    queryFn: analyticsApi.getAdminAnalytics,
  });

  // 2. Productivity leaderboard
  const { data: productivity = [], isLoading: isProductivityLoading } = useQuery({
    queryKey: ['productivityLeaderboard'],
    queryFn: analyticsApi.getProductivityAnalytics,
  });

  const isLoading = isMetricsLoading || isProductivityLoading;

  if (isLoading) {
    return (
      <div className="flex flex-col items-center justify-center py-20 gap-3">
        <Loader2 className="w-8 h-8 animate-spin text-brand-500" />
        <span className="text-xs text-slate-400 font-semibold">Compiling business intelligence metrics...</span>
      </div>
    );
  }

  // Format Employee distribution data
  const employeeData = metrics ? [
    { name: 'Working', value: metrics.employees.working, color: COLORS.working },
    { name: 'Available', value: metrics.employees.available, color: COLORS.available },
    { name: 'On Leave', value: metrics.employees.onLeave, color: COLORS.onLeave },
    { name: 'Absent', value: metrics.employees.absent, color: COLORS.absent },
  ].filter(d => d.value > 0) : [];

  // Format Task breakdown data
  const taskData = metrics ? [
    { name: 'Completed', value: metrics.tasks.completed, color: COLORS.completed },
    { name: 'In Progress', value: metrics.tasks.inProgress, color: COLORS.inProgress },
    { name: 'Pending', value: metrics.tasks.pending, color: COLORS.pending },
    { name: 'Overdue', value: metrics.tasks.overdue, color: COLORS.overdue },
  ] : [];

  // Format Weekly attendance trends (last 7 days)
  const last7DaysLabels = Array.from({ length: 7 }).map((_, i) => {
    const d = new Date();
    d.setDate(d.getDate() - (6 - i));
    return d.toLocaleDateString('en-US', { weekday: 'short' });
  });

  const trendData = metrics?.weeklyTrends?.map((rate, idx) => ({
    day: last7DaysLabels[idx] || `Day ${idx + 1}`,
    'Attendance Rate (%)': rate,
  })) || [];

  // Format Productivity Data
  const productivityData = productivity.map((emp) => ({
    name: `${emp.firstName} ${emp.lastName[0]}.`,
    'Completion Rate (%)': emp.taskCompletionRate,
    'Hours Logged': emp.totalHoursWorked,
  })).slice(0, 8); // Top 8 for clean charts

  return (
    <div className="space-y-6">
      {/* Title */}
      <div>
        <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">BI & Analytics</h1>
        <p className="text-xs text-slate-400 font-medium mt-1">
          Review business intelligence metrics, employee productivity trends, and operational bottlenecks.
        </p>
      </div>

      {/* KPI Stats Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6">
        <StatCard
          title="Avg Attendance Today"
          value={metrics ? `${metrics.employees.attendanceRate}%` : '0%'}
          icon={<Users className="w-6 h-6 text-emerald-400" />}
          trend={{ value: 2.4, isPositive: true }}
        />
        <StatCard
          title="Task Completion Rate"
          value={metrics ? `${metrics.tasks.completionRate}%` : '0%'}
          icon={<CheckSquare className="w-6 h-6 text-brand-400" />}
          trend={{ value: 4.8, isPositive: true }}
        />
        <StatCard
          title="Pending Daily Reports"
          value={metrics?.reports.pending ?? 0}
          icon={<FileSpreadsheet className="w-6 h-6 text-amber-400" />}
        />
        <StatCard
          title="Overdue Backlog Tasks"
          value={metrics?.tasks.overdue ?? 0}
          icon={<Zap className="w-6 h-6 text-red-400" />}
        />
      </div>

      {/* Analytics Charts Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Chart 1: Employee status donut */}
        <div className="glass-card flex flex-col min-h-[380px]">
          <h3 className="text-sm font-semibold text-slate-200 mb-4 flex items-center gap-2">
            <Users className="w-4.5 h-4.5 text-brand-400" />
            <span>Staff Shift Allocation Today</span>
          </h3>
          <div className="flex-1 flex flex-col sm:flex-row items-center justify-center gap-6">
            <div className="w-full sm:w-1/2 h-56">
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={employeeData}
                    cx="50%"
                    cy="50%"
                    innerRadius={60}
                    outerRadius={80}
                    paddingAngle={4}
                    dataKey="value"
                  >
                    {employeeData.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.color} />
                    ))}
                  </Pie>
                  <Tooltip 
                    contentStyle={{ backgroundColor: '#0f172a', borderColor: '#1e293b', borderRadius: '8px' }}
                    labelStyle={{ color: '#94a3b8' }}
                  />
                </PieChart>
              </ResponsiveContainer>
            </div>
            {/* Custom legends */}
            <div className="flex-1 flex flex-col gap-2.5 w-full sm:w-auto font-medium">
              {employeeData.map((d, index) => (
                <div key={index} className="flex items-center justify-between text-xs border-b border-slate-900/60 pb-1.5">
                  <div className="flex items-center gap-2 text-slate-350">
                    <span className="w-2.5 h-2.5 rounded-full" style={{ backgroundColor: d.color }} />
                    <span>{d.name}</span>
                  </div>
                  <span className="font-bold text-slate-200">{d.value} employees</span>
                </div>
              ))}
              {employeeData.length === 0 && (
                <span className="text-xs text-slate-500 italic">No attendance recorded today</span>
              )}
            </div>
          </div>
        </div>

        {/* Chart 2: Weekly attendance Area */}
        <div className="glass-card flex flex-col min-h-[380px]">
          <h3 className="text-sm font-semibold text-slate-200 mb-4 flex items-center gap-2">
            <Calendar className="w-4.5 h-4.5 text-emerald-400" />
            <span>Weekly Shift Attendance Rate (%)</span>
          </h3>
          <div className="flex-1 min-h-[260px] w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={trendData}>
                <defs>
                  <linearGradient id="colorRate" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#10b981" stopOpacity={0.25}/>
                    <stop offset="95%" stopColor="#10b981" stopOpacity={0}/>
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="#1e293b" />
                <XAxis dataKey="day" stroke="#64748b" style={{ fontSize: 10, fontWeight: 500 }} />
                <YAxis stroke="#64748b" style={{ fontSize: 10, fontWeight: 500 }} domain={[0, 100]} />
                <Tooltip 
                  contentStyle={{ backgroundColor: '#0f172a', borderColor: '#1e293b', borderRadius: '8px' }}
                  labelStyle={{ color: '#94a3b8' }}
                />
                <Area 
                  type="monotone" 
                  dataKey="Attendance Rate (%)" 
                  stroke="#10b981" 
                  fillOpacity={1} 
                  fill="url(#colorRate)" 
                  strokeWidth={2}
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Chart 3: Tasks completion Bar */}
        <div className="glass-card flex flex-col min-h-[380px]">
          <h3 className="text-sm font-semibold text-slate-200 mb-4 flex items-center gap-2">
            <CheckSquare className="w-4.5 h-4.5 text-indigo-400" />
            <span>Task Backlog & Status Breakdown</span>
          </h3>
          <div className="flex-1 min-h-[260px] w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={taskData}>
                <CartesianGrid strokeDasharray="3 3" stroke="#1e293b" />
                <XAxis dataKey="name" stroke="#64748b" style={{ fontSize: 10, fontWeight: 500 }} />
                <YAxis stroke="#64748b" style={{ fontSize: 10, fontWeight: 500 }} allowDecimals={false} />
                <Tooltip
                  contentStyle={{ backgroundColor: '#0f172a', borderColor: '#1e293b', borderRadius: '8px' }}
                  labelStyle={{ color: '#94a3b8' }}
                />
                <Bar dataKey="value" name="Task Count" radius={[4, 4, 0, 0]}>
                  {taskData.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={entry.color} />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Chart 4: Productivity leaderboard compare */}
        <div className="glass-card flex flex-col min-h-[380px]">
          <h3 className="text-sm font-semibold text-slate-200 mb-4 flex items-center gap-2">
            <TrendingUp className="w-4.5 h-4.5 text-brand-400" />
            <span>Staff Productivity Matrix (Top 8 Employees)</span>
          </h3>
          <div className="flex-1 min-h-[260px] w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={productivityData} margin={{ bottom: 20 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="#1e293b" />
                <XAxis dataKey="name" stroke="#64748b" style={{ fontSize: 9, fontWeight: 500 }} />
                <YAxis stroke="#64748b" style={{ fontSize: 9, fontWeight: 500 }} />
                <Tooltip
                  contentStyle={{ backgroundColor: '#0f172a', borderColor: '#1e293b', borderRadius: '8px' }}
                  labelStyle={{ color: '#94a3b8' }}
                />
                <Legend wrapperStyle={{ fontSize: 10, paddingTop: 10 }} />
                <Bar dataKey="Completion Rate (%)" fill="#6366f1" radius={[2, 2, 0, 0]} />
                <Bar dataKey="Hours Logged" fill="#06b6d4" radius={[2, 2, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>
    </div>
  );
};
