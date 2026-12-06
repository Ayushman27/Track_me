import React from 'react';

interface LoadingSkeletonProps {
  className?: string;
}

export const LoadingSkeleton: React.FC<LoadingSkeletonProps> = ({ className = '' }) => {
  return (
    <div 
      className={`bg-slate-800 animate-pulse rounded ${className}`} 
      style={{ animationDuration: '1.5s' }}
    />
  );
};
