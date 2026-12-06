import React from 'react';
import { ArrowUpDown, ArrowUp, ArrowDown } from 'lucide-react';
import { LoadingSkeleton } from './LoadingSkeleton';
import { EmptyState } from './EmptyState';

export interface Column<T> {
  key: string;
  label: string;
  sortable?: boolean;
  className?: string;
  render?: (item: T, index: number) => React.ReactNode;
}

interface PaginationConfig {
  currentPage: number;
  totalPages: number;
  totalItems?: number;
  onPageChange: (page: number) => void;
}

interface SortConfig {
  key: string;
  order: 'asc' | 'desc';
  onSortChange: (key: string, order: 'asc' | 'desc') => void;
}

interface DataTableProps<T> {
  columns: Array<Column<T>>;
  data: T[];
  isLoading?: boolean;
  pagination?: PaginationConfig;
  sort?: SortConfig;
  emptyMessage?: string;
}

export function DataTable<T>({
  columns,
  data,
  isLoading = false,
  pagination,
  sort,
  emptyMessage = 'No records found',
}: DataTableProps<T>) {
  const handleSort = (key: string) => {
    if (!sort) return;
    const isCurrentKey = sort.key === key;
    const newOrder = isCurrentKey && sort.order === 'asc' ? 'desc' : 'asc';
    sort.onSortChange(key, newOrder);
  };

  const renderSortIcon = (key: string) => {
    if (!sort) return null;
    if (sort.key !== key) return <ArrowUpDown className="w-3.5 h-3.5 opacity-40 group-hover:opacity-100 transition-opacity" />;
    return sort.order === 'asc' ? (
      <ArrowUp className="w-3.5 h-3.5 text-brand-500" />
    ) : (
      <ArrowDown className="w-3.5 h-3.5 text-brand-500" />
    );
  };

  return (
    <div className="w-full flex flex-col glass-panel rounded-xl overflow-hidden border border-slate-800/80">
      {/* Table container */}
      <div className="w-full overflow-x-auto">
        <table className="w-full text-left border-collapse">
          <thead>
            <tr className="bg-slate-900 border-b border-slate-800">
              {columns.map((column) => (
                <th
                  key={column.key}
                  className={`px-6 py-4 text-xs font-semibold uppercase tracking-wider text-slate-400 ${
                    column.sortable && sort ? 'cursor-pointer select-none hover:text-slate-200 group' : ''
                  } ${column.className || ''}`}
                  onClick={() => column.sortable && handleSort(column.key)}
                >
                  <div className="flex items-center gap-1.5">
                    {column.label}
                    {column.sortable && sort && renderSortIcon(column.key)}
                  </div>
                </th>
              ))}
            </tr>
          </thead>
          
          <tbody className="divide-y divide-slate-800 bg-slate-900/10">
            {isLoading ? (
              // Loading State skeleton rows
              Array.from({ length: 5 }).map((_, rIdx) => (
                <tr key={rIdx} className="hover:bg-slate-800/10">
                  {columns.map((_, cIdx) => (
                    <td key={cIdx} className="px-6 py-4">
                      <LoadingSkeleton className="h-4 w-full max-w-[120px] rounded" />
                    </td>
                  ))}
                </tr>
              ))
            ) : data.length === 0 ? (
              // Empty State
              <tr>
                <td colSpan={columns.length} className="px-6 py-12">
                  <EmptyState title="No Data Available" description={emptyMessage} />
                </td>
              </tr>
            ) : (
              // Data Rows
              data.map((item, index) => (
                <tr key={index} className="hover:bg-slate-850/40 transition-colors group">
                  {columns.map((column) => (
                    <td
                      key={column.key}
                      className={`px-6 py-3.5 text-sm text-slate-300 font-medium ${column.className || ''}`}
                    >
                      {column.render ? column.render(item, index) : (item as any)[column.key]?.toString() || '-'}
                    </td>
                  ))}
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      {/* Pagination Controls */}
      {pagination && pagination.totalPages > 1 && (
        <div className="flex items-center justify-between px-6 py-4 border-t border-slate-800 bg-slate-900/40">
          <div className="text-xs text-slate-400">
            {pagination.totalItems && (
              <span>Total: <strong className="text-slate-200">{pagination.totalItems}</strong> entries</span>
            )}
          </div>
          <div className="flex items-center gap-1.5">
            <button
              onClick={() => pagination.onPageChange(pagination.currentPage - 1)}
              disabled={pagination.currentPage === 1}
              className="px-3 py-1.5 text-xs font-semibold rounded bg-slate-800 border border-slate-700 hover:bg-slate-700 text-slate-200 disabled:opacity-40 disabled:pointer-events-none transition-colors"
            >
              Previous
            </button>
            <span className="text-xs text-slate-400 px-2 select-none">
              Page <strong className="text-slate-200">{pagination.currentPage}</strong> of <strong className="text-slate-200">{pagination.totalPages}</strong>
            </span>
            <button
              onClick={() => pagination.onPageChange(pagination.currentPage + 1)}
              disabled={pagination.currentPage === pagination.totalPages}
              className="px-3 py-1.5 text-xs font-semibold rounded bg-slate-800 border border-slate-700 hover:bg-slate-700 text-slate-200 disabled:opacity-40 disabled:pointer-events-none transition-colors"
            >
              Next
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
