import React from 'react';

type BadgeType = 'attendance' | 'task' | 'priority' | 'report' | 'role';

interface StatusBadgeProps {
  type: BadgeType;
  status: string;
  className?: string;
}

export const StatusBadge: React.FC<StatusBadgeProps> = ({
  type,
  status,
  className = '',
}) => {
  const normalized = status.toUpperCase();

  // Define color styles based on type and status
  let colors = 'bg-slate-800 text-slate-300 border-slate-700';
  let dotColor = 'bg-slate-400';

  if (type === 'attendance') {
    switch (normalized) {
      case 'PRESENT':
        colors = 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20';
        dotColor = 'bg-emerald-400';
        break;
      case 'ABSENT':
        colors = 'bg-red-500/10 text-red-400 border-red-500/20';
        dotColor = 'bg-red-400';
        break;
      case 'LATE':
        colors = 'bg-amber-500/10 text-amber-400 border-amber-500/20';
        dotColor = 'bg-amber-400';
        break;
      case 'HALF_DAY':
        colors = 'bg-blue-500/10 text-blue-400 border-blue-500/20';
        dotColor = 'bg-blue-400';
        break;
    }
  } else if (type === 'task' || type === 'report') {
    switch (normalized) {
      case 'PENDING':
      case 'DRAFT':
        colors = 'bg-slate-500/10 text-slate-400 border-slate-500/20';
        dotColor = 'bg-slate-400';
        break;
      case 'IN_PROGRESS':
      case 'SUBMITTED':
        colors = 'bg-brand-500/10 text-brand-400 border-brand-500/20';
        dotColor = 'bg-brand-400';
        break;
      case 'COMPLETED':
      case 'APPROVED':
        colors = 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20';
        dotColor = 'bg-emerald-400';
        break;
      case 'REJECTED':
        colors = 'bg-red-500/10 text-red-400 border-red-500/20';
        dotColor = 'bg-red-400';
        break;
    }
  } else if (type === 'priority') {
    switch (normalized) {
      case 'LOW':
        colors = 'bg-slate-500/10 text-slate-400 border-slate-500/20';
        dotColor = 'bg-slate-400';
        break;
      case 'MEDIUM':
        colors = 'bg-brand-500/10 text-brand-400 border-brand-500/20';
        dotColor = 'bg-brand-400';
        break;
      case 'HIGH':
        colors = 'bg-amber-500/10 text-amber-400 border-amber-500/20';
        dotColor = 'bg-amber-400';
        break;
      case 'CRITICAL':
        colors = 'bg-red-500/10 text-red-400 border-red-500/20 animate-pulse-slow';
        dotColor = 'bg-red-400';
        break;
    }
  } else if (type === 'role') {
    switch (normalized) {
      case 'ADMIN':
        colors = 'bg-indigo-500/10 text-indigo-400 border-indigo-500/20';
        dotColor = 'bg-indigo-400';
        break;
      case 'MANAGER':
        colors = 'bg-violet-500/10 text-violet-400 border-violet-500/20';
        dotColor = 'bg-violet-400';
        break;
      case 'EMPLOYEE':
        colors = 'bg-brand-500/10 text-brand-400 border-brand-500/20';
        dotColor = 'bg-brand-400';
        break;
    }
  }

  const formatText = (text: string) => {
    return text.replace(/_/g, ' ').toLowerCase();
  };

  return (
    <span
      className={`inline-flex items-center gap-1.5 px-2 py-1 text-xs font-semibold rounded-md border capitalize ${colors} ${className}`}
    >
      <span className={`w-1.5 h-1.5 rounded-full ${dotColor} flex-shrink-0`} aria-hidden="true" />
      <span>{formatText(status)}</span>
    </span>
  );
};
