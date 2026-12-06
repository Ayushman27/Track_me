import React from 'react';
import { ArrowUpRight, ArrowDownRight } from 'lucide-react';
import { LoadingSkeleton } from './LoadingSkeleton';

interface StatCardProps {
  title: string;
  value: string | number;
  icon: React.ReactNode;
  trend?: {
    value: string | number;
    isPositive: boolean;
    label?: string;
  };
  isLoading?: boolean;
}

export const StatCard: React.FC<StatCardProps> = ({
  title,
  value,
  icon,
  trend,
  isLoading = false,
}) => {
  if (isLoading) {
    return (
      <div className="glass-card flex flex-col gap-4">
        <div className="flex items-center justify-between">
          <LoadingSkeleton className="h-4 w-24" />
          <LoadingSkeleton className="h-10 w-10 rounded-xl" />
        </div>
        <LoadingSkeleton className="h-8 w-16" />
        <LoadingSkeleton className="h-3.5 w-32" />
      </div>
    );
  }

  return (
    <div className="glass-card flex flex-col justify-between relative overflow-hidden group">
      {/* Background Accent glow */}
      <div className="absolute -top-10 -right-10 w-24 h-24 bg-brand-500/5 blur-2xl rounded-full group-hover:bg-brand-500/10 transition-all duration-500" />
      
      <div className="flex items-start justify-between">
        <span className="text-xs font-semibold uppercase tracking-wider text-slate-400">{title}</span>
        <div className="p-2.5 bg-slate-950 border border-slate-800 rounded-xl text-brand-400 group-hover:text-indigo-400 group-hover:border-slate-700 transition-colors shadow-inner">
          {icon}
        </div>
      </div>

      <div className="mt-4 flex flex-col gap-1">
        <span className="text-3xl font-bold tracking-tight text-white">{value}</span>
        
        {trend && (
          <div className="flex items-center gap-1 mt-1 text-xs">
            <span
              className={`inline-flex items-center gap-0.5 font-semibold rounded px-1.5 py-0.5 ${
                trend.isPositive 
                  ? 'text-emerald-400 bg-emerald-500/10' 
                  : 'text-red-400 bg-red-500/10'
              }`}
            >
              {trend.isPositive ? <ArrowUpRight className="w-3 h-3" /> : <ArrowDownRight className="w-3 h-3" />}
              {trend.value}
            </span>
            <span className="text-slate-400 font-medium">{trend.label || 'vs last week'}</span>
          </div>
        )}
      </div>
    </div>
  );
};
