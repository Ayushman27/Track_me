import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { 
  Search, 
  UserPlus, 
  Eye, 
  Edit2, 
  RotateCcw, 
  UserCheck, 
  UserMinus
} from 'lucide-react';
import { toast } from 'react-hot-toast';
import { employeesApi } from '../api/employeesApi';
import type { GetEmployeesFilters } from '../api/employeesApi';
import { DataTable } from '../../../components/DataTable';
import type { Column } from '../../../components/DataTable';
import { StatusBadge } from '../../../components/StatusBadge';
import { Button } from '../../../components/Button';

export const EmployeeListPage: React.FC = () => {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  
  // Search and Filter states
  const [searchTerm, setSearchTerm] = useState('');
  const [roleFilter, setRoleFilter] = useState<string>('');
  const [deptFilter, setDeptFilter] = useState<string>('');
  const [currentPage, setCurrentPage] = useState(1);

  // Fetch employees list
  const queryFilters: GetEmployeesFilters = {
    page: currentPage,
    limit: 10,
    search: searchTerm || undefined,
    roleName: roleFilter ? (roleFilter as any) : undefined,
    department: deptFilter || undefined,
  };

  const { data, isLoading } = useQuery({
    queryKey: ['employees', queryFilters],
    queryFn: () => employeesApi.getEmployees(queryFilters),
  });

  // Soft Delete Mutation
  const deleteMutation = useMutation({
    mutationFn: employeesApi.deleteEmployee,
    onSuccess: () => {
      toast.success('User deactivated successfully');
      queryClient.invalidateQueries({ queryKey: ['employees'] });
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to deactivate user');
    },
  });

  // Restore Mutation
  const restoreMutation = useMutation({
    mutationFn: employeesApi.restoreEmployee,
    onSuccess: () => {
      toast.success('User activated successfully');
      queryClient.invalidateQueries({ queryKey: ['employees'] });
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to activate user');
    },
  });

  const handleDeactivate = (id: string, name: string) => {
    if (window.confirm(`Are you sure you want to deactivate employee: ${name}?`)) {
      deleteMutation.mutate(id);
    }
  };

  const handleActivate = (id: string) => {
    restoreMutation.mutate(id);
  };

  // Define Columns
  const columns: Array<Column<any>> = [
    {
      key: 'employeeId',
      label: 'Emp ID',
      className: 'font-mono text-xs text-brand-400',
      render: (row) => row.employeeId || 'N/A',
    },
    {
      key: 'name',
      label: 'Employee Name',
      render: (row) => (
        <div className="font-semibold text-slate-200">
          {row.firstName} {row.lastName}
        </div>
      ),
    },
    {
      key: 'contact',
      label: 'Contact Info',
      render: (row) => (
        <div className="text-xs space-y-0.5 font-medium">
          <div className="text-slate-350">{row.phoneNumber}</div>
          {row.email && <div className="text-slate-500">{row.email}</div>}
        </div>
      ),
    },
    {
      key: 'role',
      label: 'Role',
      render: (row) => <StatusBadge type="role" status={row.role?.name || 'EMPLOYEE'} />,
    },
    {
      key: 'department',
      label: 'Department & Designation',
      render: (row) => (
        <div className="text-xs space-y-0.5 font-medium">
          <div className="text-slate-350">{row.department || '-'}</div>
          {row.designation && <div className="text-slate-500">{row.designation}</div>}
        </div>
      ),
    },
    {
      key: 'isActive',
      label: 'Status',
      render: (row) => (
        <span className={`inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-semibold ${
          row.isActive 
            ? 'bg-emerald-500/10 text-emerald-400' 
            : 'bg-red-500/10 text-red-400'
        }`}>
          {row.isActive ? 'Active' : 'Inactive'}
        </span>
      ),
    },
    {
      key: 'actions',
      label: 'Actions',
      className: 'text-right',
      render: (row) => (
        <div className="flex items-center justify-end gap-2">
          <button
            onClick={() => navigate(`/employees/${row.id}`)}
            className="p-1.5 bg-slate-800 hover:bg-slate-700 text-slate-300 hover:text-slate-100 rounded-lg transition-colors"
            title="View Details"
          >
            <Eye className="w-4 h-4" />
          </button>
          <button
            onClick={() => navigate(`/employees/edit/${row.id}`)}
            className="p-1.5 bg-slate-850 hover:bg-slate-700 text-brand-400 hover:text-brand-300 rounded-lg transition-colors border border-slate-800"
            title="Edit Details"
          >
            <Edit2 className="w-4 h-4" />
          </button>
          {row.isActive ? (
            <button
              onClick={() => handleDeactivate(row.id, `${row.firstName} ${row.lastName}`)}
              className="p-1.5 bg-slate-850 hover:bg-red-950/20 text-slate-500 hover:text-red-400 rounded-lg transition-colors border border-slate-800"
              title="Deactivate Employee"
            >
              <UserMinus className="w-4 h-4" />
            </button>
          ) : (
            <button
              onClick={() => handleActivate(row.id)}
              className="p-1.5 bg-slate-850 hover:bg-emerald-950/20 text-emerald-500 rounded-lg transition-colors border border-slate-800"
              title="Activate Employee"
            >
              <UserCheck className="w-4 h-4" />
            </button>
          )}
        </div>
      ),
    },
  ];

  const handleResetFilters = () => {
    setSearchTerm('');
    setRoleFilter('');
    setDeptFilter('');
    setCurrentPage(1);
  };

  return (
    <div className="space-y-6">
      {/* Title block */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Employee Management</h1>
          <p className="text-xs text-slate-400 font-medium mt-1">
            Create, edit, activate, and review organizational profiles.
          </p>
        </div>
        <Button
          onClick={() => navigate('/employees/add')}
          icon={<UserPlus className="w-4 h-4" />}
          className="flex-shrink-0"
        >
          Add Employee
        </Button>
      </div>

      {/* Filter panel */}
      <div className="glass-panel p-4 rounded-xl border border-slate-800/80 flex flex-col md:flex-row gap-4 items-end bg-slate-900/10">
        <div className="flex-1 w-full flex flex-col sm:flex-row gap-4">
          {/* Search bar */}
          <div className="flex-1 min-w-[200px] relative">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-500" />
            <input
              type="text"
              placeholder="Search by name, email, or phone..."
              value={searchTerm}
              onChange={(e) => {
                setSearchTerm(e.target.value);
                setCurrentPage(1);
              }}
              className="input-field pl-10"
            />
          </div>

          {/* Role Filter */}
          <div className="min-w-[150px]">
            <select
              value={roleFilter}
              onChange={(e) => {
                setRoleFilter(e.target.value);
                setCurrentPage(1);
              }}
              className="input-field"
            >
              <option value="">All Roles</option>
              <option value="ADMIN">Admin</option>
              <option value="MANAGER">Manager</option>
              <option value="EMPLOYEE">Employee</option>
            </select>
          </div>

          {/* Department Filter */}
          <div className="min-w-[150px]">
            <input
              type="text"
              placeholder="Filter department"
              value={deptFilter}
              onChange={(e) => {
                setDeptFilter(e.target.value);
                setCurrentPage(1);
              }}
              className="input-field"
            />
          </div>
        </div>

        {/* Clear Filters */}
        <button
          onClick={handleResetFilters}
          className="btn-secondary w-full md:w-auto flex items-center justify-center gap-1.5"
        >
          <RotateCcw className="w-3.5 h-3.5" />
          <span>Reset</span>
        </button>
      </div>

      {/* Paginated Grid Table */}
      <DataTable
        columns={columns}
        data={data?.users || []}
        isLoading={isLoading}
        emptyMessage="No employees matched your filtering parameters."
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
