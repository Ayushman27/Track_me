import React, { useState, useEffect } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { 
  Plus, 
  MapPin, 
  Calendar, 
  User, 
  Edit2, 
  Trash2, 
  Eye, 
  Paperclip, 
  MessageSquare, 
  ExternalLink, 
  Sparkles, 
  LayoutGrid, 
  ListTodo,
  RotateCcw
} from 'lucide-react';
import { format, parseISO } from 'date-fns';
import { toast } from 'react-hot-toast';
import { tasksApi } from '../api/tasksApi';
import type { Task, TaskFilters } from '../api/tasksApi';
import { employeesApi } from '../../employees/api/employeesApi';
import { StatusBadge } from '../../../components/StatusBadge';
import { Modal } from '../../../components/Modal';
import { FormField } from '../../../components/FormField';
import { Button } from '../../../components/Button';
import { DataTable } from '../../../components/DataTable';
import type { Column } from '../../../components/DataTable';
import { LoadingSkeleton } from '../../../components/LoadingSkeleton';

// Schema for Task Creation/Editing
const taskFormSchema = z.object({
  title: z.string().min(1, 'Task title is required'),
  description: z.string().optional(),
  priority: z.enum(['LOW', 'MEDIUM', 'HIGH', 'CRITICAL']),
  assignedToId: z.string().uuid('Please select an assignee'),
  dueDate: z.string().optional(),
  locationName: z.string().optional(),
  locationLink: z.string().optional(),
});

type TaskFormValues = z.infer<typeof taskFormSchema>;

// Helper function to resolve name & coordinates from pasted text/URLs
const resolveLocation = async (inputValue: string, existingLink?: string) => {
  const name = inputValue.trim();
  const link = existingLink ? existingLink.trim() : '';

  if (!name && !link) {
    return { locationName: '', locationLink: '' };
  }

  let lat: number | null = null;
  let lng: number | null = null;

  // Helper to validate if LatLng is inside India bounds
  const isInsideIndia = (latitude: number, longitude: number) => {
    return latitude >= 8.0 && latitude <= 38.0 && longitude >= 68.0 && longitude <= 98.0;
  };

  // 1. Try to parse coordinates directly from the link if it is present
  if (link) {
    const coordMatch = link.match(/@(-?\d+\.\d+),(-?\d+\.\d+)/) || 
                       link.match(/query=(-?\d+\.\d+),(-?\d+\.\d+)/) ||
                       link.match(/place\/(-?\d+\.\d+),(-?\d+\.\d+)/);
    if (coordMatch) {
      const parsedLat = parseFloat(coordMatch[1]);
      const parsedLng = parseFloat(coordMatch[2]);
      if (isInsideIndia(parsedLat, parsedLng)) {
        lat = parsedLat;
        lng = parsedLng;
      }
    }
  }

  // 2. Compile the final link
  let finalLink = link;
  if (lat !== null && lng !== null) {
    if (!finalLink.includes('query=')) {
      const separator = finalLink.includes('?') ? '&' : '?';
      finalLink = `${finalLink}${separator}query=${lat},${lng}`;
    }
  } else if (!finalLink && name) {
    // If they typed a custom name but no link, generate a search URL without coordinates
    finalLink = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(name)}`;
  }

  return {
    locationName: name || 'Pinned Location',
    locationLink: finalLink,
  };
};

export const TaskListPage: React.FC = () => {
  const queryClient = useQueryClient();
  const [viewMode, setViewMode] = useState<'board' | 'list'>('board');
  const [selectedTask, setSelectedTask] = useState<Task | null>(null);
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [isDetailModalOpen, setIsDetailModalOpen] = useState(false);

  // Filters State
  const [filters, setFilters] = useState<TaskFilters>({
    status: undefined,
    priority: undefined,
    assignedToId: '',
  });

  // Location suggestions search states
  const [locationSearch, setLocationSearch] = useState('');
  const [locationSuggestions, setLocationSuggestions] = useState<any[]>([]);
  const [isSearchingLocations, setIsSearchingLocations] = useState(false);

  // Local comments mock state for detail view
  const [mockComments, setMockComments] = useState<Record<string, any[]>>({});
  const [newCommentText, setNewCommentText] = useState('');

  // ----------------------------------------
  // QUERIES
  // ----------------------------------------
  
  // 1. Fetch tasks
  const { data: tasks = [], isLoading } = useQuery({
    queryKey: ['tasksList', filters],
    queryFn: () => tasksApi.getTasks(filters),
  });

  // 2. Fetch staff for dropdown selection
  const { data: staff = [] } = useQuery({
    queryKey: ['staffDropdownLookup'],
    queryFn: async () => {
      const res = await employeesApi.getEmployees({ limit: 100 });
      return res.users || [];
    },
  });

  // ----------------------------------------
  // MUTATIONS
  // ----------------------------------------
  
  const createMutation = useMutation({
    mutationFn: tasksApi.createTask,
    onSuccess: () => {
      toast.success('Task created successfully');
      queryClient.invalidateQueries({ queryKey: ['tasksList'] });
      setIsCreateModalOpen(false);
      resetForm();
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to create task');
    },
  });

  const updateMutation = useMutation({
    mutationFn: ({ id, data }: { id: string; data: any }) => tasksApi.updateTask(id, data),
    onSuccess: () => {
      toast.success('Task updated successfully');
      queryClient.invalidateQueries({ queryKey: ['tasksList'] });
      setIsEditModalOpen(false);
      setSelectedTask(null);
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to update task');
    },
  });

  const deleteMutation = useMutation({
    mutationFn: tasksApi.deleteTask,
    onSuccess: () => {
      toast.success('Task deleted successfully');
      queryClient.invalidateQueries({ queryKey: ['tasksList'] });
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to delete task');
    },
  });

  // React Hook Form
  const {
    register,
    handleSubmit,
    setValue,
    reset: resetForm,
    formState: { errors },
  } = useForm<TaskFormValues>({
    resolver: zodResolver(taskFormSchema),
    defaultValues: {
      title: '',
      description: '',
      priority: 'MEDIUM',
      assignedToId: '',
      dueDate: '',
      locationName: '',
      locationLink: '',
    },
  });

  // Location suggestions effect
  useEffect(() => {
    const fetchSuggestions = async () => {
      if (locationSearch.length < 3) {
        setLocationSuggestions([]);
        return;
      }
      setIsSearchingLocations(true);
      try {
        let results: any[] = [];
        try {
          results = await tasksApi.searchLocations(locationSearch);
        } catch (err) {
          console.warn('Backend location lookup failed, trying fallback search:', err);
        }

        // If backend search is empty or failed, fetch from Photon autocomplete API
        if (!results || results.length === 0) {
          const response = await fetch(
            `https://photon.komoot.io/api/?q=${encodeURIComponent(locationSearch)}&limit=5`
          );
          if (response.ok) {
            const data = await response.json();
            results = (data.features || []).map((f: any) => {
              const name = f.properties.name || '';
              const city = f.properties.city || f.properties.state || '';
              const country = f.properties.country || '';
              const address = [name, city, country].filter(Boolean).join(', ');
              return {
                title: name,
                address: address,
                link: `https://maps.google.com/?q=${encodeURIComponent(address)}`
              };
            });
          }
        }

        setLocationSuggestions(results);
      } catch (err) {
        console.error('Failed to load location suggestions', err);
      } finally {
        setIsSearchingLocations(false);
      }
    };

    const delayDebounceFn = setTimeout(() => {
      fetchSuggestions();
    }, 400);

    return () => clearTimeout(delayDebounceFn);
  }, [locationSearch]);

  const handleLocationSelect = (loc: any) => {
    setValue('locationName', loc.title);
    setValue('locationLink', loc.link || `https://maps.google.com/?q=${encodeURIComponent(loc.title)}`);
    setLocationSearch(loc.title);
    setLocationSuggestions([]);
  };

  const handleEditClick = (task: Task) => {
    setSelectedTask(task);
    resetForm({
      title: task.title,
      description: task.description || '',
      priority: task.priority,
      assignedToId: task.assignedToId,
      dueDate: task.dueDate ? task.dueDate.split('T')[0] : '',
      locationName: task.locationName || '',
      locationLink: task.locationLink || '',
    });
    setLocationSearch(task.locationName || '');
    setIsEditModalOpen(true);
  };

  const handleDetailClick = (task: Task) => {
    setSelectedTask(task);
    setIsDetailModalOpen(true);
  };

  const handleDeleteClick = (id: string) => {
    if (window.confirm('Are you sure you want to delete this task?')) {
      deleteMutation.mutate(id);
    }
  };

  const handleCreateSubmit = async (values: TaskFormValues) => {
    const parsed = await resolveLocation(values.locationName || '', values.locationLink || '');
    createMutation.mutate({
      ...values,
      locationName: parsed.locationName,
      locationLink: parsed.locationLink,
      dueDate: values.dueDate ? new Date(values.dueDate).toISOString() : undefined,
    });
  };

  const handleEditSubmit = async (values: TaskFormValues) => {
    if (!selectedTask) return;
    const parsed = await resolveLocation(values.locationName || '', values.locationLink || '');
    updateMutation.mutate({
      id: selectedTask.id,
      data: {
        ...values,
        locationName: parsed.locationName,
        locationLink: parsed.locationLink,
        dueDate: values.dueDate ? new Date(values.dueDate).toISOString() : null,
      },
    });
  };

  const handleStatusChange = (task: Task, newStatus: any) => {
    updateMutation.mutate({
      id: task.id,
      data: { status: newStatus },
    });
  };

  // Add Comment Simulation
  const handleAddComment = (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedTask || !newCommentText.trim()) return;

    const newComment = {
      id: `comment-${Date.now()}`,
      taskId: selectedTask.id,
      userId: 'admin-id',
      content: newCommentText,
      createdAt: new Date().toISOString(),
      user: {
        id: 'admin-id',
        firstName: 'System',
        lastName: 'Admin',
      },
    };

    const taskComments = mockComments[selectedTask.id] || [];
    setMockComments({
      ...mockComments,
      [selectedTask.id]: [...taskComments, newComment],
    });
    setNewCommentText('');
    toast.success('Comment posted successfully (simulated)');
  };

  const getTaskComments = (task: Task) => {
    const dbComments = task.comments || [];
    const simulated = mockComments[task.id] || [];
    return [...dbComments, ...simulated];
  };

  // ----------------------------------------
  // RENDER BLOCKS
  // ----------------------------------------
  
  // Columns for List view
  const columns: Array<Column<Task>> = [
    {
      key: 'title',
      label: 'Task',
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
      key: 'assignedTo',
      label: 'Assigned To',
      render: (row) => (
        <div className="flex items-center gap-2">
          <div className="w-6 h-6 rounded-full bg-slate-900 flex items-center justify-center font-bold text-xs text-brand-400">
            {row.assignedTo?.firstName[0]}
          </div>
          <span className="text-xs font-semibold text-slate-350">
            {row.assignedTo?.firstName} {row.assignedTo?.lastName}
          </span>
        </div>
      ),
    },
    {
      key: 'dueDate',
      label: 'Due Date',
      render: (row) => (
        <span className="text-xs text-slate-400">
          {row.dueDate ? format(parseISO(row.dueDate), 'dd MMM yyyy') : '-'}
        </span>
      ),
    },
    {
      key: 'status',
      label: 'Status',
      render: (row) => (
        <select
          value={row.status}
          onChange={(e) => handleStatusChange(row, e.target.value)}
          className="bg-slate-900 border border-slate-800 rounded px-2.5 py-1 text-xs font-semibold text-slate-300 focus:outline-none focus:ring-1 focus:ring-brand-500"
        >
          <option value="PENDING">Pending</option>
          <option value="IN_PROGRESS">In Progress</option>
          <option value="COMPLETED">Completed</option>
          <option value="REJECTED">Rejected</option>
          <option value="APPROVED">Approved</option>
        </select>
      ),
    },
    {
      key: 'actions',
      label: 'Actions',
      className: 'text-right',
      render: (row) => (
        <div className="flex items-center justify-end gap-2">
          <button
            onClick={() => handleDetailClick(row)}
            className="p-1.5 bg-slate-800 hover:bg-slate-700 text-slate-300 hover:text-slate-100 rounded-lg transition-colors"
          >
            <Eye className="w-3.5 h-3.5" />
          </button>
          <button
            onClick={() => handleEditClick(row)}
            className="p-1.5 bg-slate-850 hover:bg-slate-700 text-brand-400 rounded-lg border border-slate-800"
          >
            <Edit2 className="w-3.5 h-3.5" />
          </button>
          <button
            onClick={() => handleDeleteClick(row.id)}
            className="p-1.5 bg-slate-855 hover:bg-red-950/20 text-slate-500 hover:text-red-400 rounded-lg border border-slate-800"
          >
            <Trash2 className="w-3.5 h-3.5" />
          </button>
        </div>
      ),
    },
  ];

  // Group tasks by status for Kanban Board
  const taskGroups = {
    PENDING: tasks.filter(t => t.status === 'PENDING'),
    IN_PROGRESS: tasks.filter(t => t.status === 'IN_PROGRESS'),
    COMPLETED: tasks.filter(t => t.status === 'COMPLETED' || t.status === 'APPROVED'),
  };

  const getPriorityBorder = (p: string) => {
    switch (p) {
      case 'LOW': return 'border-l-4 border-l-slate-600';
      case 'MEDIUM': return 'border-l-4 border-l-brand-500';
      case 'HIGH': return 'border-l-4 border-l-amber-500';
      case 'CRITICAL': return 'border-l-4 border-l-red-500';
      default: return '';
    }
  };

  return (
    <div className="space-y-6">
      {/* Title Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Task Management</h1>
          <p className="text-xs text-slate-400 font-medium mt-1">
            Dispatch, coordinate, and review tasks for your team.
          </p>
        </div>
        <div className="flex items-center gap-3">
          {/* View Mode Toggle */}
          <div className="bg-slate-900 border border-slate-800 p-0.5 rounded-lg flex items-center">
            <button
              onClick={() => setViewMode('board')}
              className={`p-2 rounded-md ${viewMode === 'board' ? 'bg-slate-800 text-brand-400' : 'text-slate-500 hover:text-slate-350'}`}
              title="Kanban Board"
            >
              <LayoutGrid className="w-4 h-4" />
            </button>
            <button
              onClick={() => setViewMode('list')}
              className={`p-2 rounded-md ${viewMode === 'list' ? 'bg-slate-800 text-brand-400' : 'text-slate-500 hover:text-slate-350'}`}
              title="List View"
            >
              <ListTodo className="w-4 h-4" />
            </button>
          </div>

          <Button
            onClick={() => {
              resetForm();
              setLocationSearch('');
              setIsCreateModalOpen(true);
            }}
            icon={<Plus className="w-4 h-4" />}
          >
            Create Task
          </Button>
        </div>
      </div>

      {/* Filter panel */}
      <div className="glass-panel p-4 rounded-xl border border-slate-800/80 flex flex-col sm:flex-row gap-4 items-end bg-slate-900/10">
        <div className="flex-1 grid grid-cols-1 sm:grid-cols-3 gap-4 w-full">
          {/* Status Filter */}
          <div className="flex flex-col gap-1.5">
            <label className="text-[11px] font-semibold text-slate-400">Status</label>
            <select
              value={filters.status || ''}
              onChange={(e) => setFilters(prev => ({ ...prev, status: e.target.value ? (e.target.value as any) : undefined }))}
              className="input-field"
            >
              <option value="">All Statuses</option>
              <option value="PENDING">Pending</option>
              <option value="IN_PROGRESS">In Progress</option>
              <option value="COMPLETED">Completed</option>
              <option value="APPROVED">Approved</option>
              <option value="REJECTED">Rejected</option>
            </select>
          </div>

          {/* Priority Filter */}
          <div className="flex flex-col gap-1.5">
            <label className="text-[11px] font-semibold text-slate-400">Priority</label>
            <select
              value={filters.priority || ''}
              onChange={(e) => setFilters(prev => ({ ...prev, priority: e.target.value ? (e.target.value as any) : undefined }))}
              className="input-field"
            >
              <option value="">All Priorities</option>
              <option value="LOW">Low</option>
              <option value="MEDIUM">Medium</option>
              <option value="HIGH">High</option>
              <option value="CRITICAL">Critical</option>
            </select>
          </div>

          {/* Assignee Filter */}
          <div className="flex flex-col gap-1.5">
            <label className="text-[11px] font-semibold text-slate-400">Assignee</label>
            <select
              value={filters.assignedToId || ''}
              onChange={(e) => setFilters(prev => ({ ...prev, assignedToId: e.target.value || undefined }))}
              className="input-field"
            >
              <option value="">All Assignees</option>
              {staff.map((emp) => (
                <option key={emp.id} value={emp.id}>{emp.firstName} {emp.lastName}</option>
              ))}
            </select>
          </div>
        </div>

        {/* Clear Filters */}
        <button
          onClick={() => setFilters({ status: undefined, priority: undefined, assignedToId: '' })}
          className="btn-secondary w-full sm:w-auto flex items-center justify-center gap-1.5"
        >
          <RotateCcw className="w-3.5 h-3.5" />
          <span>Reset</span>
        </button>
      </div>

      {/* Render View mode */}
      {isLoading ? (
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          {Array.from({ length: 3 }).map((_, idx) => (
            <div key={idx} className="glass-panel p-4 rounded-xl border border-slate-800/80 min-h-[400px]">
              <LoadingSkeleton className="h-6 w-32 rounded mb-4" />
              <LoadingSkeleton className="h-24 w-full rounded mb-3" />
              <LoadingSkeleton className="h-24 w-full rounded" />
            </div>
          ))}
        </div>
      ) : viewMode === 'list' ? (
        <DataTable
          columns={columns}
          data={tasks}
          isLoading={isLoading}
          emptyMessage="No tasks found matching your filters."
        />
      ) : (
        /* Kanban Board View */
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6 items-start">
          {/* 1. Pending Column */}
          <div className="glass-panel p-4 rounded-xl border border-slate-800/80 flex flex-col gap-4">
            <div className="flex items-center justify-between border-b border-slate-800 pb-2">
              <span className="text-xs font-semibold text-slate-400 uppercase tracking-wider">Pending</span>
              <span className="px-2 py-0.5 text-[10px] font-bold bg-slate-800 border border-slate-700 text-slate-300 rounded-full">
                {taskGroups.PENDING.length}
              </span>
            </div>
            <div className="space-y-3 max-h-[60vh] overflow-y-auto pr-1">
              {taskGroups.PENDING.map((task) => (
                <div
                  key={task.id}
                  onClick={() => handleDetailClick(task)}
                  className={`bg-slate-950/60 hover:bg-slate-900 border border-slate-800/80 hover:border-slate-700 p-4 rounded-xl shadow cursor-pointer transition-all duration-150 ${getPriorityBorder(task.priority)}`}
                >
                  <div className="flex items-start justify-between gap-2">
                    <h4 className="text-sm font-semibold text-slate-200 line-clamp-1 group-hover:text-brand-400">{task.title}</h4>
                    <span className="flex-shrink-0 text-[10px] font-bold font-mono text-brand-500 uppercase">
                      {task.priority}
                    </span>
                  </div>
                  <p className="text-xs text-slate-400 mt-1 line-clamp-2 leading-relaxed">{task.description || 'No description provided'}</p>
                  
                  <div className="flex items-center justify-between mt-4 text-[10px] text-slate-500 border-t border-slate-900/60 pt-2.5 font-medium">
                    <span className="flex items-center gap-1"><User className="w-3.5 h-3.5" /> {task.assignedTo?.firstName}</span>
                    {task.dueDate && <span className="flex items-center gap-1"><Calendar className="w-3.5 h-3.5" /> {format(parseISO(task.dueDate), 'dd MMM')}</span>}
                  </div>
                </div>
              ))}
              {taskGroups.PENDING.length === 0 && (
                <div className="text-center py-6 text-xs text-slate-500 font-semibold italic">No pending tasks</div>
              )}
            </div>
          </div>

          {/* 2. In Progress Column */}
          <div className="glass-panel p-4 rounded-xl border border-slate-800/80 flex flex-col gap-4">
            <div className="flex items-center justify-between border-b border-slate-800 pb-2">
              <span className="text-xs font-semibold text-slate-400 uppercase tracking-wider">In Progress</span>
              <span className="px-2 py-0.5 text-[10px] font-bold bg-brand-500/10 text-brand-400 rounded-full">
                {taskGroups.IN_PROGRESS.length}
              </span>
            </div>
            <div className="space-y-3 max-h-[60vh] overflow-y-auto pr-1">
              {taskGroups.IN_PROGRESS.map((task) => (
                <div
                  key={task.id}
                  onClick={() => handleDetailClick(task)}
                  className={`bg-slate-955/60 hover:bg-slate-900 border border-slate-800/80 hover:border-slate-700 p-4 rounded-xl shadow cursor-pointer transition-all duration-150 ${getPriorityBorder(task.priority)}`}
                >
                  <div className="flex items-start justify-between gap-2">
                    <h4 className="text-sm font-semibold text-slate-200 line-clamp-1">{task.title}</h4>
                    <span className="flex-shrink-0 text-[10px] font-bold font-mono text-brand-500 uppercase">
                      {task.priority}
                    </span>
                  </div>
                  <p className="text-xs text-slate-400 mt-1 line-clamp-2 leading-relaxed">{task.description || 'No description provided'}</p>
                  
                  <div className="flex items-center justify-between mt-4 text-[10px] text-slate-500 border-t border-slate-900/60 pt-2.5 font-medium">
                    <span className="flex items-center gap-1"><User className="w-3.5 h-3.5" /> {task.assignedTo?.firstName}</span>
                    {task.dueDate && <span className="flex items-center gap-1"><Calendar className="w-3.5 h-3.5" /> {format(parseISO(task.dueDate), 'dd MMM')}</span>}
                  </div>
                </div>
              ))}
              {taskGroups.IN_PROGRESS.length === 0 && (
                <div className="text-center py-6 text-xs text-slate-500 font-semibold italic">No active tasks</div>
              )}
            </div>
          </div>

          {/* 3. Completed Column */}
          <div className="glass-panel p-4 rounded-xl border border-slate-800/80 flex flex-col gap-4">
            <div className="flex items-center justify-between border-b border-slate-800 pb-2">
              <span className="text-xs font-semibold text-slate-400 uppercase tracking-wider">Completed / Approved</span>
              <span className="px-2 py-0.5 text-[10px] font-bold bg-emerald-500/10 text-emerald-400 rounded-full">
                {taskGroups.COMPLETED.length}
              </span>
            </div>
            <div className="space-y-3 max-h-[60vh] overflow-y-auto pr-1">
              {taskGroups.COMPLETED.map((task) => (
                <div
                  key={task.id}
                  onClick={() => handleDetailClick(task)}
                  className={`bg-slate-950/40 opacity-75 hover:opacity-100 hover:bg-slate-900 border border-slate-800/60 hover:border-slate-700 p-4 rounded-xl shadow cursor-pointer transition-all duration-150 ${getPriorityBorder(task.priority)}`}
                >
                  <div className="flex items-start justify-between gap-2">
                    <h4 className="text-sm font-semibold text-slate-350 line-clamp-1 line-through">{task.title}</h4>
                    <span className="flex-shrink-0 text-[10px] font-bold font-mono text-slate-500 uppercase">
                      {task.priority}
                    </span>
                  </div>
                  <p className="text-xs text-slate-500 mt-1 line-clamp-2 leading-relaxed">{task.description || 'No description provided'}</p>
                  
                  <div className="flex items-center justify-between mt-4 text-[10px] text-slate-550 border-t border-slate-900/60 pt-2.5 font-medium">
                    <span className="flex items-center gap-1"><User className="w-3.5 h-3.5" /> {task.assignedTo?.firstName}</span>
                    {task.dueDate && <span className="flex items-center gap-1"><Calendar className="w-3.5 h-3.5" /> {format(parseISO(task.dueDate), 'dd MMM')}</span>}
                  </div>
                </div>
              ))}
              {taskGroups.COMPLETED.length === 0 && (
                <div className="text-center py-6 text-xs text-slate-500 font-semibold italic">No completed tasks</div>
              )}
            </div>
          </div>
        </div>
      )}

      {/* CREATE TASK MODAL */}
      <Modal
        isOpen={isCreateModalOpen}
        onClose={() => setIsCreateModalOpen(false)}
        title="Create New Task"
        size="lg"
      >
        <form onSubmit={handleSubmit(handleCreateSubmit)} className="space-y-5">
          <FormField label="Task Title" error={errors.title?.message} required>
            <input type="text" placeholder="e.g. Audit monthly reports" {...register('title')} />
          </FormField>

          <FormField label="Description" error={errors.description?.message}>
            <textarea 
              placeholder="Provide task detailed instructions..." 
              rows={3} 
              className="w-full bg-slate-950/80 border border-slate-800 rounded-lg px-4 py-2.5 text-slate-100 placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-brand-500/50"
              {...register('description')} 
            />
          </FormField>

          {/* Grid: Priority, Assignee */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="Priority" error={errors.priority?.message} required>
              <select {...register('priority')} className="input-field">
                <option value="LOW">Low</option>
                <option value="MEDIUM">Medium</option>
                <option value="HIGH">High</option>
                <option value="CRITICAL">Critical</option>
              </select>
            </FormField>

            <FormField label="Assign To Employee" error={errors.assignedToId?.message} required>
              <select {...register('assignedToId')} className="input-field">
                <option value="">-- Choose Assignee --</option>
                {staff.map((emp) => (
                  <option key={emp.id} value={emp.id}>{emp.firstName} {emp.lastName}</option>
                ))}
              </select>
            </FormField>
          </div>

          {/* Grid: Due Date */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="Due Date" error={errors.dueDate?.message}>
              <input type="date" {...register('dueDate')} />
            </FormField>
          </div>

          {/* Grid: Location Name and Google Location Link */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {/* Box 1: Location suggestions search */}
            <div className="flex flex-col gap-1.5 relative">
              <label className="text-sm font-medium text-slate-350 flex items-center gap-1.5">
                <MapPin className="w-3.5 h-3.5 text-brand-500" />
                <span>Task Location Name</span>
              </label>
              <input
                type="text"
                placeholder="Type location to search..."
                value={locationSearch}
                onChange={(e) => {
                  setLocationSearch(e.target.value);
                  setValue('locationName', e.target.value);
                }}
                className="input-field"
              />
              {isSearchingLocations && (
                <div className="absolute right-3 top-[38px] text-xs text-slate-500">Searching...</div>
              )}

              {/* Suggestions Dropdown */}
              {locationSuggestions.length > 0 && (
                <div className="absolute top-full left-0 right-0 bg-slate-900 border border-slate-800 rounded-lg shadow-2xl z-30 max-h-48 overflow-y-auto mt-1 divide-y divide-slate-850">
                  {locationSuggestions.map((loc, idx) => (
                    <button
                      key={idx}
                      type="button"
                      onClick={() => handleLocationSelect(loc)}
                      className="w-full text-left px-4 py-2.5 text-xs text-slate-200 hover:bg-slate-800 transition-colors flex items-center gap-2"
                    >
                      <Sparkles className="w-3.5 h-3.5 text-brand-400 flex-shrink-0" />
                      <div>
                        <div className="font-semibold text-slate-100">{loc.title}</div>
                        {loc.address && <div className="text-[10px] text-slate-500 line-clamp-1">{loc.address}</div>}
                      </div>
                    </button>
                  ))}
                </div>
              )}
            </div>

            {/* Box 2: Google Location Link */}
            <FormField label="Google Location Link" error={errors.locationLink?.message}>
              <input
                type="text"
                placeholder="Google Maps URL (autofilled or paste here)"
                {...register('locationLink')}
              />
            </FormField>
          </div>

          <div className="flex items-center justify-end gap-3 border-t border-slate-800 pt-5 mt-6">
            <button
              type="button"
              onClick={() => setIsCreateModalOpen(false)}
              className="btn-secondary"
            >
              Cancel
            </button>
            <Button type="submit" isLoading={createMutation.isPending}>
              Create Task
            </Button>
          </div>
        </form>
      </Modal>

      {/* EDIT TASK MODAL */}
      <Modal
        isOpen={isEditModalOpen}
        onClose={() => setIsEditModalOpen(false)}
        title="Edit Task Details"
        size="lg"
      >
        <form onSubmit={handleSubmit(handleEditSubmit)} className="space-y-5">
          <FormField label="Task Title" error={errors.title?.message} required>
            <input type="text" placeholder="Task Title" {...register('title')} />
          </FormField>

          <FormField label="Description" error={errors.description?.message}>
            <textarea 
              placeholder="Task instructions..." 
              rows={3} 
              className="w-full bg-slate-950/80 border border-slate-800 rounded-lg px-4 py-2.5 text-slate-100 placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-brand-500/50"
              {...register('description')} 
            />
          </FormField>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="Priority" error={errors.priority?.message} required>
              <select {...register('priority')} className="input-field">
                <option value="LOW">Low</option>
                <option value="MEDIUM">Medium</option>
                <option value="HIGH">High</option>
                <option value="CRITICAL">Critical</option>
              </select>
            </FormField>

            <FormField label="Assign To Employee" error={errors.assignedToId?.message} required>
              <select {...register('assignedToId')} className="input-field">
                {staff.map((emp) => (
                  <option key={emp.id} value={emp.id}>{emp.firstName} {emp.lastName}</option>
                ))}
              </select>
            </FormField>
          </div>

          {/* Grid: Due Date */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="Due Date" error={errors.dueDate?.message}>
              <input type="date" {...register('dueDate')} />
            </FormField>
          </div>

          {/* Grid: Location Name and Google Location Link */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {/* Box 1: Location suggestions search */}
            <div className="flex flex-col gap-1.5 relative">
              <label className="text-sm font-medium text-slate-350 flex items-center gap-1.5">
                <MapPin className="w-3.5 h-3.5 text-brand-500" />
                <span>Task Location Name</span>
              </label>
              <input
                type="text"
                placeholder="Type location to search..."
                value={locationSearch}
                onChange={(e) => {
                  setLocationSearch(e.target.value);
                  setValue('locationName', e.target.value);
                }}
                className="input-field"
              />
              {isSearchingLocations && (
                <div className="absolute right-3 top-[38px] text-xs text-slate-500">Searching...</div>
              )}

              {/* Suggestions Dropdown */}
              {locationSuggestions.length > 0 && (
                <div className="absolute top-full left-0 right-0 bg-slate-900 border border-slate-800 rounded-lg shadow-2xl z-30 max-h-48 overflow-y-auto mt-1 divide-y divide-slate-850">
                  {locationSuggestions.map((loc, idx) => (
                    <button
                      key={idx}
                      type="button"
                      onClick={() => handleLocationSelect(loc)}
                      className="w-full text-left px-4 py-2.5 text-xs text-slate-200 hover:bg-slate-800 transition-colors flex items-center gap-2"
                    >
                      <Sparkles className="w-3.5 h-3.5 text-brand-400 flex-shrink-0" />
                      <div>
                        <div className="font-semibold text-slate-100">{loc.title}</div>
                        {loc.address && <div className="text-[10px] text-slate-500 line-clamp-1">{loc.address}</div>}
                      </div>
                    </button>
                  ))}
                </div>
              )}
            </div>

            {/* Box 2: Google Location Link */}
            <FormField label="Google Location Link" error={errors.locationLink?.message}>
              <input
                type="text"
                placeholder="Google Maps URL (autofilled or paste here)"
                {...register('locationLink')}
              />
            </FormField>
          </div>

          <div className="flex items-center justify-end gap-3 border-t border-slate-800 pt-5 mt-6">
            <button
              type="button"
              onClick={() => setIsEditModalOpen(false)}
              className="btn-secondary"
            >
              Cancel
            </button>
            <Button type="submit" isLoading={updateMutation.isPending}>
              Save Task Details
            </Button>
          </div>
        </form>
      </Modal>

      {/* VIEW DETAIL MODAL WITH MOCK COMMENTS AND ATTACHMENTS */}
      <Modal
        isOpen={isDetailModalOpen}
        onClose={() => setIsDetailModalOpen(false)}
        title={selectedTask ? `Task Details: ${selectedTask.title}` : 'Task Details'}
        size="lg"
      >
        {selectedTask && (
          <div className="space-y-6">
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-6">
              {/* Task Fields description */}
              <div className="sm:col-span-2 space-y-4">
                <div className="bg-slate-950/40 p-4 border border-slate-800 rounded-xl">
                  <span className="text-[10px] font-bold text-slate-500 uppercase tracking-wider">Description</span>
                  <p className="text-sm text-slate-300 mt-2 whitespace-pre-line leading-relaxed">
                    {selectedTask.description || 'No instruction details provided.'}
                  </p>
                </div>

                {/* Location pin indicator */}
                {selectedTask.locationName && (
                  <div className="flex items-center gap-2 p-3 bg-slate-900 border border-slate-800/80 rounded-xl text-slate-300">
                    <MapPin className="w-4 h-4 text-brand-400" />
                    <span className="text-xs font-semibold">{selectedTask.locationName}</span>
                    {selectedTask.locationLink && (
                      <a 
                        href={selectedTask.locationLink} 
                        target="_blank" 
                        rel="noreferrer"
                        className="text-[10px] text-brand-400 hover:underline flex items-center gap-0.5 ml-auto font-bold"
                      >
                        <span>Open Map</span>
                        <ExternalLink className="w-3 h-3" />
                      </a>
                    )}
                  </div>
                )}
              </div>

              {/* Sidebar meta details */}
              <div className="sm:col-span-1 space-y-4 bg-slate-900/40 p-4 border border-slate-800 rounded-xl flex flex-col justify-between">
                <div className="space-y-3.5">
                  <div className="flex flex-col gap-1">
                    <span className="text-[10px] font-bold text-slate-555 uppercase">Status</span>
                    <div>
                      <StatusBadge type="task" status={selectedTask.status} />
                    </div>
                  </div>
                  <div className="flex flex-col gap-1">
                    <span className="text-[10px] font-bold text-slate-555 uppercase">Priority</span>
                    <div>
                      <StatusBadge type="priority" status={selectedTask.priority} />
                    </div>
                  </div>
                  <div className="flex flex-col gap-1">
                    <span className="text-[10px] font-bold text-slate-555 uppercase">Assignee</span>
                    <span className="text-xs font-semibold text-slate-200">
                      {selectedTask.assignedTo?.firstName} {selectedTask.assignedTo?.lastName}
                    </span>
                  </div>
                  <div className="flex flex-col gap-1">
                    <span className="text-[10px] font-bold text-slate-555 uppercase">Created By</span>
                    <span className="text-xs text-slate-400">
                      {selectedTask.createdBy?.firstName} {selectedTask.createdBy?.lastName}
                    </span>
                  </div>
                  {selectedTask.dueDate && (
                    <div className="flex flex-col gap-1">
                      <span className="text-[10px] font-bold text-slate-555 uppercase">Due Date</span>
                      <span className="text-xs font-semibold text-slate-350">{format(parseISO(selectedTask.dueDate), 'dd MMM yyyy')}</span>
                    </div>
                  )}
                </div>

                <div className="border-t border-slate-800 pt-4 mt-4 flex gap-2">
                  <button
                    onClick={() => {
                      setIsDetailModalOpen(false);
                      handleEditClick(selectedTask);
                    }}
                    className="btn-secondary w-full py-1.5 text-xs flex items-center justify-center gap-1.5"
                  >
                    <Edit2 className="w-3 h-3" />
                    <span>Edit</span>
                  </button>
                  <button
                    onClick={() => {
                      setIsDetailModalOpen(false);
                      handleDeleteClick(selectedTask.id);
                    }}
                    className="btn-danger w-full py-1.5 text-xs bg-red-950/20 text-red-400 border border-red-500/25 flex items-center justify-center gap-1.5"
                  >
                    <Trash2 className="w-3 h-3" />
                    <span>Delete</span>
                  </button>
                </div>
              </div>
            </div>

            {/* Task Attachments */}
            <div className="space-y-2 border-t border-slate-800 pt-4">
              <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider flex items-center gap-1.5">
                <Paperclip className="w-4 h-4 text-slate-500" />
                <span>Task Attachments ({selectedTask.attachments.length})</span>
              </h4>
              {selectedTask.attachments.length === 0 ? (
                <span className="text-xs text-slate-500 font-medium italic">No attachments uploaded</span>
              ) : (
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 mt-2">
                  {selectedTask.attachments.map((file) => (
                    <a
                      key={file.id}
                      href={file.fileUrl}
                      target="_blank"
                      rel="noreferrer"
                      className="p-3 bg-slate-950 border border-slate-850 hover:border-slate-700 rounded-xl flex items-center gap-2.5 transition-colors group"
                    >
                      <Paperclip className="w-4 h-4 text-brand-400" />
                      <div className="text-left truncate flex-1">
                        <div className="text-xs text-slate-200 group-hover:text-white font-semibold truncate">
                          {file.fileName}
                        </div>
                        {file.fileType && <div className="text-[9px] text-slate-500 uppercase">{file.fileType.split('/')[1]}</div>}
                      </div>
                      <ExternalLink className="w-3.5 h-3.5 text-slate-500 group-hover:text-slate-350" />
                    </a>
                  ))}
                </div>
              )}
            </div>

            {/* Simulated Comments Section */}
            <div className="space-y-4 border-t border-slate-800 pt-4">
              <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider flex items-center gap-1.5">
                <MessageSquare className="w-4 h-4 text-slate-500" />
                <span>Task Activity Comments ({getTaskComments(selectedTask).length})</span>
              </h4>
              
              {/* Comments stream list */}
              <div className="space-y-3.5 max-h-48 overflow-y-auto pr-1">
                {getTaskComments(selectedTask).map((comment) => (
                  <div key={comment.id} className="p-3 bg-slate-900/60 border border-slate-800 rounded-xl text-left">
                    <div className="flex items-center justify-between text-[10px] text-slate-500 font-medium mb-1">
                      <span className="font-bold text-slate-350">{comment.user.firstName} {comment.user.lastName}</span>
                      <span>{formatDateTime(comment.createdAt)}</span>
                    </div>
                    <p className="text-xs text-slate-300 leading-normal">{comment.content}</p>
                  </div>
                ))}
                {getTaskComments(selectedTask).length === 0 && (
                  <span className="text-xs text-slate-500 font-medium italic block py-2">No comments posted yet.</span>
                )}
              </div>

              {/* Add Comment input form */}
              <form onSubmit={handleAddComment} className="flex gap-2">
                <input
                  type="text"
                  placeholder="Post an update or comment..."
                  value={newCommentText}
                  onChange={(e) => setNewCommentText(e.target.value)}
                  className="input-field flex-1"
                />
                <Button type="submit">Post</Button>
              </form>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );

  // Helper date formatter
  function formatDateTime(dateStr: string) {
    try {
      return format(parseISO(dateStr), 'dd MMM, hh:mm a');
    } catch {
      return dateStr;
    }
  }
};
