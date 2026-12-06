import React from 'react';
import { Navigate, Outlet } from 'react-router-dom';
import { useAuthStore } from '../store/authStore';
import { Loader2 } from 'lucide-react';

export const ProtectedRoute: React.FC = () => {
  const { isAuthenticated, isLoading, user } = useAuthStore();

  if (isLoading) {
    return (
      <div className="min-h-screen bg-slate-950 flex flex-col items-center justify-center gap-3">
        <Loader2 className="w-10 h-10 animate-spin text-brand-500" />
        <span className="text-sm font-semibold text-slate-400">Verifying session...</span>
      </div>
    );
  }

  // Redirect to login if not authenticated
  if (!isAuthenticated) {
    return <Navigate to="/login" replace />;
  }

  // Double check role is ADMIN or MANAGER
  if (user && user.roleName !== 'ADMIN' && user.roleName !== 'MANAGER') {
    return (
      <div className="min-h-screen bg-slate-950 flex flex-col items-center justify-center p-6 text-center">
        <div className="glass-panel max-w-md rounded-2xl p-8 border border-slate-800 shadow-2xl flex flex-col items-center">
          <div className="w-16 h-16 bg-red-500/10 border border-red-500/20 text-red-500 rounded-full flex items-center justify-center mb-4 text-3xl font-bold font-mono">
            !
          </div>
          <h2 className="text-xl font-bold text-slate-200 mb-2">Access Denied</h2>
          <p className="text-sm text-slate-400 mb-6">
            This dashboard is restricted to Admin or Manager roles only. Your account does not have sufficient permissions.
          </p>
          <button
            onClick={() => useAuthStore.getState().logout()}
            className="btn-primary w-full"
          >
            Logout & Return to Login
          </button>
        </div>
      </div>
    );
  }

  // Authorized, render nested routes
  return <Outlet />;
};
