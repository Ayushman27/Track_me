import React from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { 
  ArrowLeft, 
  Calendar, 
  Clock, 
  Paperclip, 
  ExternalLink,
  CheckCircle,
  XCircle,
  AlertCircle,
  Loader2
} from 'lucide-react';
import { format, parseISO } from 'date-fns';
import { toast } from 'react-hot-toast';
import { reportsApi } from '../api/reportsApi';
import { StatusBadge } from '../../../components/StatusBadge';
import { Button } from '../../../components/Button';

export const ReportDetailPage: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const queryClient = useQueryClient();

  if (!id) return <div className="text-slate-400">Invalid Report ID</div>;

  // 1. Fetch Report Details
  const { data: report, isLoading, isError } = useQuery({
    queryKey: ['reportDetails', id],
    queryFn: () => reportsApi.getReport(id),
  });

  // 2. Approve Mutation
  const approveMutation = useMutation({
    mutationFn: () => reportsApi.approveReport(id),
    onSuccess: () => {
      toast.success('Report approved successfully');
      queryClient.invalidateQueries({ queryKey: ['reportDetails', id] });
      queryClient.invalidateQueries({ queryKey: ['reportsList'] });
      queryClient.invalidateQueries({ queryKey: ['reportStats'] });
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to approve report');
    },
  });

  // 3. Reject Mutation
  const rejectMutation = useMutation({
    mutationFn: () => reportsApi.rejectReport(id),
    onSuccess: () => {
      toast.success('Report rejected successfully');
      queryClient.invalidateQueries({ queryKey: ['reportDetails', id] });
      queryClient.invalidateQueries({ queryKey: ['reportsList'] });
      queryClient.invalidateQueries({ queryKey: ['reportStats'] });
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to reject report');
    },
  });

  const handleApprove = () => {
    if (window.confirm('Are you sure you want to approve this daily report?')) {
      approveMutation.mutate();
    }
  };

  const handleReject = () => {
    if (window.confirm('Are you sure you want to reject this daily report?')) {
      rejectMutation.mutate();
    }
  };

  if (isLoading) {
    return (
      <div className="flex flex-col items-center justify-center py-20 gap-3">
        <Loader2 className="w-8 h-8 animate-spin text-brand-500" />
        <span className="text-xs text-slate-400 font-semibold">Loading report details...</span>
      </div>
    );
  }

  if (isError || !report) {
    return (
      <div className="glass-panel p-8 rounded-2xl border border-slate-800 text-center max-w-md mx-auto my-12">
        <AlertCircle className="w-12 h-12 text-red-500 mx-auto mb-4" />
        <h3 className="text-lg font-semibold text-slate-200 mb-2">Report not found</h3>
        <p className="text-xs text-slate-400 mb-6">
          The daily report details could not be loaded. It may have been deleted or there was a server error.
        </p>
        <button onClick={() => navigate('/reports')} className="btn-primary">
          Return to Reports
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

  const isPending = report.status === 'SUBMITTED';

  return (
    <div className="space-y-6 max-w-4xl mx-auto">
      {/* Back button */}
      <div className="border-b border-slate-800/80 pb-4">
        <button
          onClick={() => navigate('/reports')}
          className="flex items-center gap-2 text-xs font-semibold text-slate-400 hover:text-slate-250 transition-colors"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>Back to Daily Reports List</span>
        </button>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 items-start">
        {/* Main report content panel (Left col) */}
        <div className="lg:col-span-2 space-y-6">
          <div className="glass-panel p-6 rounded-2xl border border-slate-800 shadow-xl relative overflow-hidden">
            {/* Title */}
            <div className="border-b border-slate-800/80 pb-4 mb-6">
              <span className="text-[10px] font-bold text-slate-500 uppercase tracking-wider">Title</span>
              <h2 className="text-xl font-bold text-slate-100 mt-1 m-0">
                {report.title || 'Daily Work Log Report'}
              </h2>
            </div>

            {/* Content summary */}
            <div className="space-y-6">
              <div>
                <span className="text-[10px] font-bold text-slate-500 uppercase tracking-wider">Work Summary</span>
                <p className="text-sm text-slate-300 mt-2 whitespace-pre-line leading-relaxed">
                  {report.workSummary || report.content || 'No summary details provided.'}
                </p>
              </div>

              {report.description && (
                <div>
                  <span className="text-[10px] font-bold text-slate-500 uppercase tracking-wider">Additional Description</span>
                  <p className="text-sm text-slate-400 mt-2 whitespace-pre-line leading-relaxed">
                    {report.description}
                  </p>
                </div>
              )}
            </div>
          </div>

          {/* Attachments panel */}
          <div className="glass-panel p-6 rounded-2xl border border-slate-800 shadow-xl">
            <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider flex items-center gap-1.5 border-b border-slate-800 pb-3 mb-4">
              <Paperclip className="w-4 h-4 text-slate-500" />
              <span>Report Attachments ({report.attachments.length})</span>
            </h4>
            {report.attachments.length === 0 ? (
              <span className="text-xs text-slate-500 font-medium italic">No files attached to this report</span>
            ) : (
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                {report.attachments.map((file) => (
                  <a
                    key={file.id}
                    href={file.fileUrl}
                    target="_blank"
                    rel="noreferrer"
                    className="p-3.5 bg-slate-950 border border-slate-850 hover:border-slate-700 rounded-xl flex items-center gap-2.5 transition-colors group"
                  >
                    <Paperclip className="w-4 h-4 text-brand-400" />
                    <div className="text-left truncate flex-1">
                      <div className="text-xs text-slate-200 group-hover:text-white font-semibold truncate">
                        {file.fileName}
                      </div>
                      {file.fileType && <div className="text-[9px] text-slate-500 uppercase">{file.fileType.split('/')[1] || file.fileType}</div>}
                    </div>
                    <ExternalLink className="w-4 h-4 text-slate-500 group-hover:text-slate-300" />
                  </a>
                ))}
              </div>
            )}
          </div>
        </div>

        {/* Side panel (Right col) for stats, approvals, and actions */}
        <div className="lg:col-span-1 space-y-6">
          {/* Metadata Card */}
          <div className="glass-panel p-6 rounded-2xl border border-slate-800 shadow-xl space-y-4">
            <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider border-b border-slate-800 pb-3">
              Submission Metadata
            </h4>
            
            <div className="space-y-4">
              <div className="flex flex-col gap-1.5">
                <span className="text-[10px] font-bold text-slate-500 uppercase">Status</span>
                <div>
                  <StatusBadge type="report" status={report.status} />
                </div>
              </div>

              <div className="flex flex-col gap-1">
                <span className="text-[10px] font-bold text-slate-500 uppercase font-medium">Submitted By</span>
                <span className="text-xs font-semibold text-slate-250">
                  {report.employee?.firstName} {report.employee?.lastName}
                </span>
                <span className="text-[10px] text-slate-500 font-mono">{report.employee?.phoneNumber}</span>
              </div>

              <div className="flex items-center gap-3.5 text-xs font-medium text-slate-350">
                <Calendar className="w-4.5 h-4.5 text-slate-500" />
                <span>For: {format(parseISO(report.reportDate), 'dd MMM yyyy')}</span>
              </div>

              <div className="flex items-center gap-3.5 text-xs font-medium text-slate-350">
                <Clock className="w-4.5 h-4.5 text-slate-500" />
                <span>Hours Logged: <strong>{report.hoursWorked} hrs</strong></span>
              </div>

              <div className="text-[10px] text-slate-500 border-t border-slate-800/80 pt-3 flex flex-col gap-0.5">
                <span>Created: {formatDateTime(report.createdAt)}</span>
                {report.submissionDate && <span>Submitted: {formatDateTime(report.submissionDate)}</span>}
              </div>
            </div>
          </div>

          {/* Actions / Decision Box */}
          <div className="glass-panel p-6 rounded-2xl border border-slate-800 shadow-xl">
            {isPending ? (
              <div className="space-y-4">
                <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider">
                  Review Actions
                </h4>
                <p className="text-[10px] text-slate-500 leading-relaxed font-medium">
                  Review this employee's logged hours and work summary. You can either approve or reject this report.
                </p>
                <div className="flex flex-col gap-2">
                  <Button
                    onClick={handleApprove}
                    variant="primary"
                    className="w-full flex items-center justify-center gap-2"
                    isLoading={approveMutation.isPending}
                    icon={<CheckCircle className="w-4 h-4" />}
                  >
                    Approve Report
                  </Button>
                  <Button
                    onClick={handleReject}
                    variant="danger"
                    className="w-full flex items-center justify-center gap-2"
                    isLoading={rejectMutation.isPending}
                    icon={<XCircle className="w-4 h-4" />}
                  >
                    Reject Report
                  </Button>
                </div>
              </div>
            ) : (
              <div className="space-y-3.5">
                <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider">
                  Approval Audit Log
                </h4>
                {report.status === 'APPROVED' ? (
                  <div className="flex gap-2.5 items-start bg-emerald-500/5 border border-emerald-500/10 p-3 rounded-xl text-emerald-400 text-xs font-medium">
                    <CheckCircle className="w-4 h-4 flex-shrink-0 mt-0.5" />
                    <div>
                      <div>Approved by Supervisor</div>
                      {report.approvedBy && (
                        <div className="text-[10px] text-slate-400 mt-1">
                          Name: {report.approvedBy.firstName} {report.approvedBy.lastName}
                        </div>
                      )}
                      {report.approvedAt && (
                        <div className="text-[10px] text-slate-400">
                          On: {formatDateTime(report.approvedAt)}
                        </div>
                      )}
                    </div>
                  </div>
                ) : (
                  <div className="flex gap-2.5 items-start bg-red-500/5 border border-red-500/10 p-3 rounded-xl text-red-400 text-xs font-medium">
                    <XCircle className="w-4 h-4 flex-shrink-0 mt-0.5" />
                    <div>
                      <div>Rejected by Supervisor</div>
                      {report.approvedBy && (
                        <div className="text-[10px] text-slate-400 mt-1">
                          Name: {report.approvedBy.firstName} {report.approvedBy.lastName}
                        </div>
                      )}
                      {report.approvedAt && (
                        <div className="text-[10px] text-slate-400">
                          On: {formatDateTime(report.approvedAt)}
                        </div>
                      )}
                    </div>
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};
