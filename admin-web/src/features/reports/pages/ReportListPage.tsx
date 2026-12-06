import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { 
  FileText, 
  Eye, 
  RotateCcw,
  Clock,
  CheckCircle,
  XCircle
} from 'lucide-react';
import { format, parseISO } from 'date-fns';
import { reportsApi } from '../api/reportsApi';
import type { GetReportsFilters } from '../api/reportsApi';
import { employeesApi } from '../../employees/api/employeesApi';
import { DataTable } from '../../../components/DataTable';
import type { Column } from '../../../components/DataTable';
import { StatusBadge } from '../../../components/StatusBadge';
import { StatCard } from '../../../components/StatCard';

export const ReportListPage: React.FC = () => {
  const navigate = useNavigate();
  const [currentPage, setCurrentPage] = useState(1);
  const [statusFilter, setStatusFilter] = useState<string>('');
  const [employeeFilter, setEmployeeFilter] = useState<string>('');
  const [dateFilter, setDateFilter] = useState<string>('');

  // 1. Fetch statistics
  const { data: stats, isLoading: isStatsLoading } = useQuery({
    queryKey: ['reportStats'],
    queryFn: reportsApi.getStatistics,
  });

  // 2. Fetch reports list
  const queryFilters: GetReportsFilters = {
    page: currentPage,
    limit: 10,
    status: statusFilter ? (statusFilter as any) : undefined,
    employeeId: employeeFilter || undefined,
    startDate: dateFilter || undefined,
    endDate: dateFilter || undefined, // Simple single date match
  };

  const { data, isLoading } = useQuery({
    queryKey: ['reportsList', queryFilters],
    queryFn: () => reportsApi.getReports(queryFilters),
  });

  // 3. Fetch employees dropdown lookup
  const { data: employeesLookup = [] } = useQuery({
    queryKey: ['employeesLookupReports'],
    queryFn: async () => {
      const res = await employeesApi.getEmployees({ limit: 150 });
      return res.users || [];
    },
  });

  const columns: Array<Column<any>> = [
    {
      key: 'reportDate',
      label: 'Report Date',
      render: (row) => (
        <span className="font-semibold text-slate-200">
          {format(parseISO(row.reportDate), 'dd MMM yyyy')}
        </span>
      ),
    },
    {
      key: 'employee',
      label: 'Submitted By',
      render: (row) => (
        <div className="font-medium">
          <div className="text-slate-200">{row.employee?.firstName} {row.employee?.lastName}</div>
          <div className="text-[10px] text-slate-500 font-mono">{row.employee?.phoneNumber}</div>
        </div>
      ),
    },
    {
      key: 'title',
      label: 'Report Title',
      render: (row) => (
        <div className="truncate max-w-[240px]">
          <div className="font-semibold text-slate-350 truncate">{row.title || 'Daily Work Update'}</div>
          {row.workSummary && <div className="text-xs text-slate-500 truncate">{row.workSummary}</div>}
        </div>
      ),
    },
    {
      key: 'hoursWorked',
      label: 'Hours Logged',
      className: 'font-mono',
      render: (row) => `${row.hoursWorked ?? 0} hrs`,
    },
    {
      key: 'status',
      label: 'Approval Status',
      render: (row) => <StatusBadge type="report" status={row.status} />,
    },
    {
      key: 'actions',
      label: 'Actions',
      className: 'text-right',
      render: (row) => (
        <button
          onClick={() => navigate(`/reports/${row.id}`)}
          className="p-1.5 bg-slate-800 hover:bg-slate-700 text-brand-400 hover:text-white rounded-lg transition-colors border border-slate-750"
          title="Review Report Details"
        >
          <Eye className="w-4 h-4" />
        </button>
      ),
    },
  ];

  const handleResetFilters = () => {
    setStatusFilter('');
    setEmployeeFilter('');
    setDateFilter('');
    setCurrentPage(1);
  };

  return (
    <div className="space-y-6">
      {/* Title block */}
      <div>
        <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Daily Reports</h1>
        <p className="text-xs text-slate-400 font-medium mt-1">
          Review working logs, check total hours logged, and approve or reject submissions.
        </p>
      </div>

      {/* Reports Stat Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6">
        <StatCard
          title="Submitted Today"
          value={stats?.totalCount ?? 0}
          icon={<FileText className="w-6 h-6" />}
          isLoading={isStatsLoading}
        />
        <StatCard
          title="Pending Approval"
          value={stats?.pendingCount ?? 0}
          icon={<Clock className="w-6 h-6" />}
          isLoading={isStatsLoading}
        />
        <StatCard
          title="Approved Logs"
          value={stats?.approvedCount ?? 0}
          icon={<CheckCircle className="w-6 h-6" />}
          isLoading={isStatsLoading}
        />
        <StatCard
          title="Rejected Logs"
          value={stats?.rejectedCount ?? 0}
          icon={<XCircle className="w-6 h-6" />}
          isLoading={isStatsLoading}
        />
      </div>

      {/* Filter panel */}
      <div className="glass-panel p-4 rounded-xl border border-slate-800/80 flex flex-col md:flex-row gap-4 items-end bg-slate-900/10">
        <div className="flex-1 w-full flex flex-col sm:flex-row gap-4">
          {/* Status Filter */}
          <div className="min-w-[150px] flex-1">
            <select
              value={statusFilter}
              onChange={(e) => {
                setStatusFilter(e.target.value);
                setCurrentPage(1);
              }}
              className="input-field"
            >
              <option value="">All Statuses</option>
              <option value="SUBMITTED">Submitted / Pending</option>
              <option value="APPROVED">Approved</option>
              <option value="REJECTED">Rejected</option>
              <option value="DRAFT">Draft</option>
            </select>
          </div>

          {/* Employee Filter */}
          <div className="min-w-[200px] flex-1">
            <select
              value={employeeFilter}
              onChange={(e) => {
                setEmployeeFilter(e.target.value);
                setCurrentPage(1);
              }}
              className="input-field"
            >
              <option value="">All Employees</option>
              {employeesLookup.map((emp) => (
                <option key={emp.id} value={emp.id}>
                  {emp.firstName} {emp.lastName}
                </option>
              ))}
            </select>
          </div>

          {/* Date Picker */}
          <div className="min-w-[150px]">
            <input
              type="date"
              value={dateFilter}
              onChange={(e) => {
                setDateFilter(e.target.value);
                setCurrentPage(1);
              }}
              className="input-field"
            />
          </div>
        </div>

        {/* Reset button */}
        <button
          onClick={handleResetFilters}
          className="btn-secondary w-full md:w-auto flex items-center justify-center gap-1.5"
        >
          <RotateCcw className="w-3.5 h-3.5" />
          <span>Reset</span>
        </button>
      </div>

      {/* Grid List Table */}
      <DataTable
        columns={columns}
        data={data?.reports || []}
        isLoading={isLoading}
        emptyMessage="No reports found matching your selected parameters."
        pagination={{
          currentPage: data?.page || 1,
          totalPages: data?.totalPages || 1,
          totalItems: data?.total || 0,
          onPageChange: (page) => setCurrentPage(page),
        }}
      />
    </div>
  );
};
