import React from 'react';
import { Inbox } from 'lucide-react';

interface EmptyStateProps {
  title?: string;
  description?: string;
  icon?: React.ReactNode;
}

export const EmptyState: React.FC<EmptyStateProps> = ({
  title = 'No records found',
  description = 'Try adjusting your filters or search terms to find what you are looking for.',
  icon,
}) => {
  return (
    <div className="flex flex-col items-center justify-center py-10 px-4 text-center">
      <div className="p-3 bg-slate-900/80 border border-slate-800 rounded-2xl text-slate-500 mb-4 shadow-inner">
        {icon || <Inbox className="w-8 h-8 opacity-60" />}
      </div>
      <h3 className="text-sm font-semibold text-slate-200 mb-1">{title}</h3>
      <p className="text-xs text-slate-400 max-w-[280px] leading-normal">{description}</p>
    </div>
  );
};
