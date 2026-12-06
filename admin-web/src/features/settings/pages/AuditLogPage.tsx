import React, { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { 
  RotateCcw
} from 'lucide-react';
import { format, parseISO } from 'date-fns';
import { auditApi } from '../api/auditApi';
import type { AuditLogFilters, AuditLog } from '../api/auditApi';
import { employeesApi } from '../../employees/api/employeesApi';
import { DataTable } from '../../../components/DataTable';
import type { Column } from '../../../components/DataTable';

export const AuditLogPage: React.FC = () => {
  const [filters, setFilters] = useState<AuditLogFilters>({
    userId: '',
    action: '',
    limit: 50,
    offset: 0,
  });

  // Queries
  // 1. Fetch Logs
  const { data: logs = [], isLoading } = useQuery({
    queryKey: ['auditLogs', filters],
    queryFn: () => auditApi.getLogs(filters),
  });

  // 2. Fetch employees for dropdown lookup
  const { data: staffList = [] } = useQuery({
    queryKey: ['staffListLookupAudit'],
    queryFn: async () => {
      const res = await employeesApi.getEmployees({ limit: 150 });
      return res.users || [];
    },
  });

  const columns: Array<Column<AuditLog>> = [
    {
      key: 'createdAt',
      label: 'Timestamp',
      className: 'font-semibold text-slate-200',
      render: (row) => format(parseISO(row.createdAt), 'dd MMM yyyy, hh:mm a'),
    },
    {
      key: 'user',
      label: 'Initiated By',
      render: (row) => row.user ? (
        <div className="font-semibold text-slate-350">
          {row.user.firstName} {row.user.lastName}
        </div>
      ) : (
        <span className="text-slate-500 italic">System</span>
      ),
    },
    {
      key: 'action',
      label: 'Action',
      render: (row) => (
        <span className={`inline-flex items-center gap-1 px-2.5 py-0.5 rounded text-[10px] font-bold font-mono tracking-wider ${
          row.action.includes('VOID') || row.action.includes('DELETE') 
            ? 'bg-red-500/10 text-red-400' 
            : row.action.includes('CLOCK') 
              ? 'bg-emerald-500/10 text-emerald-400'
              : 'bg-indigo-500/10 text-indigo-400'
        }`}>
          {row.action}
        </span>
      ),
    },
    {
      key: 'details',
      label: 'Audit Details',
      className: 'text-xs text-slate-400 max-w-[280px] truncate',
      render: (row) => row.details || '-',
    },
    {
      key: 'ipAddress',
      label: 'IP Address',
      className: 'font-mono text-slate-500 text-xs',
      render: (row) => row.ipAddress || '127.0.0.1',
    },
    {
      key: 'userAgent',
      label: 'Device Agent',
      className: 'text-[10px] text-slate-500 truncate max-w-[150px]',
      render: (row) => row.userAgent ? (
        <span title={row.userAgent}>
          {row.userAgent.split(' ')[0]} ({row.userAgent.includes('Mobile') ? 'Mobile' : 'Desktop'})
        </span>
      ) : '-',
    },
  ];

  const handleReset = () => {
    setFilters({
      userId: '',
      action: '',
      limit: 50,
      offset: 0,
    });
  };

  return (
    <div className="space-y-6">
      {/* Title */}
      <div>
        <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Security Audit Logs</h1>
        <p className="text-xs text-slate-400 font-medium mt-1">
          Review administrator logins, clock-in overrides, database updates, and settings revisions.
        </p>
      </div>

      {/* Filter row */}
      <div className="glass-panel p-4 rounded-xl border border-slate-800/80 flex flex-col sm:flex-row gap-4 items-end bg-slate-900/10">
        <div className="flex-1 grid grid-cols-1 sm:grid-cols-2 gap-4 w-full">
          {/* Action Filter */}
          <div className="flex flex-col gap-1.5">
            <label className="text-[11px] font-semibold text-slate-400">Filter Action</label>
            <select
              value={filters.action}
              onChange={(e) => setFilters(prev => ({ ...prev, action: e.target.value }))}
              className="input-field"
            >
              <option value="">All Actions</option>
              <option value="LOGIN">LOGIN</option>
              <option value="CLOCK_IN">CLOCK_IN</option>
              <option value="CLOCK_OUT">CLOCK_OUT</option>
              <option value="VOID_CLOCK_IN">VOID_CLOCK_IN</option>
              <option value="CREATE_USER">CREATE_USER</option>
              <option value="UPDATE_USER">UPDATE_USER</option>
              <option value="UPDATE_SETTINGS">UPDATE_SETTINGS</option>
            </select>
          </div>

          {/* User Filter */}
          <div className="flex flex-col gap-1.5">
            <label className="text-[11px] font-semibold text-slate-400">Initiator (User)</label>
            <select
              value={filters.userId}
              onChange={(e) => setFilters(prev => ({ ...prev, userId: e.target.value }))}
              className="input-field"
            >
              <option value="">All Users</option>
              {staffList.map((emp) => (
                <option key={emp.id} value={emp.id}>{emp.firstName} {emp.lastName}</option>
              ))}
            </select>
          </div>
        </div>

        {/* Clear Filters */}
        <button
          onClick={handleReset}
          className="btn-secondary w-full sm:w-auto flex items-center justify-center gap-1.5 py-2.5 px-4"
        >
          <RotateCcw className="w-4 h-4" />
          <span>Reset</span>
        </button>
      </div>

      {/* Logs Table */}
      <DataTable
        columns={columns}
        data={logs}
        isLoading={isLoading}
        emptyMessage="No audit logs matched your query."
      />
    </div>
  );
};
