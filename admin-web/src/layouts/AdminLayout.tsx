import React, { useState, useEffect } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import { useAuthStore } from '../store/authStore';
import { 
  LayoutDashboard, 
  Users, 
  Calendar, 
  CheckSquare, 
  FileText, 
  BarChart3, 
  MapPin, 
  Bell, 
  Settings, 
  History, 
  User, 
  LogOut, 
  Menu, 
  X,
  ChevronLeft
} from 'lucide-react';
import { apiClient } from '../lib/apiClient';
import { API_ENDPOINTS } from '../config/endpoints';
import logo from '../assets/logo.png';

export const AdminLayout: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [isSidebarCollapsed, setIsSidebarCollapsed] = useState(false);
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState(false);
  const [unreadNotificationsCount, setUnreadNotificationsCount] = useState(0);
  const { user, logout } = useAuthStore();
  const location = useLocation();
  const navigate = useNavigate();

  // Navigation Items setup
  const navItems = [
    { name: 'Dashboard', path: '/dashboard', icon: <LayoutDashboard className="w-5 h-5" /> },
    { name: 'Employees', path: '/employees', icon: <Users className="w-5 h-5" /> },
    { name: 'Attendance', path: '/attendance', icon: <Calendar className="w-5 h-5" /> },
    { name: 'Tasks', path: '/tasks', icon: <CheckSquare className="w-5 h-5" /> },
    { name: 'Daily Reports', path: '/reports', icon: <FileText className="w-5 h-5" /> },
    { name: 'Analytics', path: '/analytics', icon: <BarChart3 className="w-5 h-5" /> },
    { name: 'Live Tracking', path: '/location-tracking', icon: <MapPin className="w-5 h-5" /> },
    { name: 'Notifications', path: '/notifications', icon: <Bell className="w-5 h-5" /> },
    { name: 'Audit Logs', path: '/audit-logs', icon: <History className="w-5 h-5" /> },
    { name: 'Settings', path: '/settings', icon: <Settings className="w-5 h-5" /> },
  ];

  // Fetch unread notifications count
  const fetchUnreadCount = async () => {
    try {
      const response = await apiClient.get(API_ENDPOINTS.NOTIFICATIONS);
      const notifications = response.data?.data || response.data || [];
      const unread = notifications.filter((n: any) => !n.isRead).length;
      setUnreadNotificationsCount(unread);
    } catch (err) {
      console.error('Failed to fetch unread notification counts', err);
    }
  };

  useEffect(() => {
    fetchUnreadCount();

    // Listen to custom notification update events
    window.addEventListener('notifications-updated', fetchUnreadCount);

    // Poll unread notifications count every 60 seconds
    const interval = setInterval(fetchUnreadCount, 60000);
    return () => {
      window.removeEventListener('notifications-updated', fetchUnreadCount);
      clearInterval(interval);
    };
  }, []);

  const handleLogoutClick = async () => {
    try {
      const refreshToken = localStorage.getItem('refreshToken');
      if (refreshToken) {
        await apiClient.post(API_ENDPOINTS.LOGOUT, { refreshToken });
      }
    } catch (err) {
      console.error('Logout error', err);
    } finally {
      logout();
      navigate('/login');
    }
  };

  // Close mobile sidebar on page navigation
  useEffect(() => {
    setIsMobileMenuOpen(false);
  }, [location.pathname]);

  const sidebarWidth = isSidebarCollapsed ? 'w-20' : 'w-64';

  return (
    <div className="min-h-screen bg-slate-950 flex">
      {/* 1. Desktop Sidebar */}
      <aside 
        className={`hidden md:flex flex-col border-r border-slate-800/80 bg-slate-900/40 backdrop-blur-md transition-all duration-300 ${sidebarWidth} z-20`}
      >
        {/* Logo */}
        <div className={`h-16 flex items-center border-b border-slate-800 bg-slate-900/60 transition-all duration-300 ${
          isSidebarCollapsed ? 'justify-center px-4' : 'justify-between px-6'
        }`}>
          <div 
            onClick={() => isSidebarCollapsed && setIsSidebarCollapsed(false)}
            className={`flex items-center gap-2 overflow-hidden ${
              isSidebarCollapsed ? 'cursor-pointer hover:scale-105 transition-transform' : ''
            }`}
            title={isSidebarCollapsed ? "Expand Sidebar" : undefined}
          >
            <div className="w-9 h-9 rounded-xl overflow-hidden flex items-center justify-center bg-slate-900 border border-slate-800 shadow-md flex-shrink-0">
              <img src={logo} alt="Track_me Logo" className="w-8 h-8 object-contain flex-shrink-0" />
            </div>
            {!isSidebarCollapsed && (
              <span className="font-bold text-lg tracking-tight text-white truncate animate-fade-in">
                Admin
              </span>
            )}
          </div>
          {!isSidebarCollapsed && (
            <button
              onClick={() => setIsSidebarCollapsed(true)}
              className="p-1 hover:bg-slate-800 rounded-lg text-slate-400 hover:text-slate-200 transition-colors"
              title="Collapse Sidebar"
            >
              <ChevronLeft className="w-4 h-4" />
            </button>
          )}
        </div>

        {/* Navigation links */}
        <nav className="flex-1 px-3 py-4 space-y-1 overflow-y-auto">
          {navItems.map((item) => {
            const isActive = location.pathname.startsWith(item.path);
            const isNotifications = item.path === '/notifications';
            return (
              <Link
                key={item.name}
                to={item.path}
                className={`flex items-center gap-3.5 px-3 py-2.5 rounded-lg text-sm font-medium transition-all group relative ${
                  isActive
                    ? 'bg-gradient-to-r from-brand-500/15 to-indigo-500/5 text-brand-400 border-l-2 border-brand-500'
                    : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/50'
                }`}
              >
                <div className={`${isActive ? 'text-brand-400' : 'text-slate-400 group-hover:text-slate-200'} transition-colors`}>
                  {item.icon}
                </div>
                {!isSidebarCollapsed && <span className="truncate">{item.name}</span>}

                {/* Unread notifications badge */}
                {isNotifications && unreadNotificationsCount > 0 && (
                  <span className={`absolute ${isSidebarCollapsed ? 'top-1.5 right-1.5' : 'right-3'} px-1.5 py-0.5 text-[10px] font-bold bg-brand-500 text-white rounded-full`}>
                    {unreadNotificationsCount}
                  </span>
                )}

                {/* Tooltip for collapsed sidebar */}
                {isSidebarCollapsed && (
                  <div className="absolute left-full ml-2 px-2 py-1 bg-slate-900 border border-slate-800 text-xs font-semibold rounded opacity-0 group-hover:opacity-100 pointer-events-none transition-opacity duration-150 z-30 whitespace-nowrap shadow-xl">
                    {item.name}
                  </div>
                )}
              </Link>
            );
          })}
        </nav>

        {/* Footer actions */}
        <div className="p-3 border-t border-slate-800 bg-slate-900/20">
          <button
            onClick={handleLogoutClick}
            className="flex items-center gap-3.5 w-full px-3 py-2.5 rounded-lg text-sm font-medium text-red-400 hover:text-red-300 hover:bg-red-500/5 transition-all group relative"
          >
            <LogOut className="w-5 h-5" />
            {!isSidebarCollapsed && <span>Logout</span>}
            {isSidebarCollapsed && (
              <div className="absolute left-full ml-2 px-2 py-1 bg-slate-900 border border-slate-800 text-xs font-semibold rounded opacity-0 group-hover:opacity-100 pointer-events-none transition-opacity duration-150 z-30 whitespace-nowrap shadow-xl">
                Logout
              </div>
            )}
          </button>
        </div>
      </aside>

      {/* 2. Mobile Sidebar Drawer */}
      <div className={`fixed inset-0 z-40 md:hidden ${isMobileMenuOpen ? 'block' : 'hidden'}`}>
        {/* Overlay backdrop */}
        <div 
          className="fixed inset-0 bg-slate-950/80 backdrop-blur-sm"
          onClick={() => setIsMobileMenuOpen(false)}
        />
        
        {/* Drawer content */}
        <aside className="fixed top-0 bottom-0 left-0 w-64 bg-slate-900 border-r border-slate-800 flex flex-col z-10 animate-fade-in">
          <div className="h-16 flex items-center justify-between px-6 border-b border-slate-800 bg-slate-900/80">
            <div className="flex items-center gap-2 overflow-hidden">
              <div className="w-9 h-9 rounded-xl overflow-hidden flex items-center justify-center bg-slate-900 border border-slate-800 shadow-md">
                <img src={logo} alt="Track_me Logo" className="w-8 h-8 object-contain flex-shrink-0" />
              </div>
              <span className="font-bold text-lg tracking-tight text-white">
                Admin
              </span>
            </div>
            <button
              onClick={() => setIsMobileMenuOpen(false)}
              className="p-1 hover:bg-slate-800 rounded-lg text-slate-400"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          <nav className="flex-1 px-3 py-4 space-y-1 overflow-y-auto">
            {navItems.map((item) => {
              const isActive = location.pathname.startsWith(item.path);
              const isNotifications = item.path === '/notifications';
              return (
                <Link
                  key={item.name}
                  to={item.path}
                  className={`flex items-center gap-3.5 px-3 py-2.5 rounded-lg text-sm font-medium transition-all ${
                    isActive
                      ? 'bg-gradient-to-r from-brand-500/15 to-indigo-500/5 text-brand-400 border-l-2 border-brand-500'
                      : 'text-slate-400 hover:text-slate-200 hover:bg-slate-850'
                  }`}
                >
                  {item.icon}
                  <span className="flex-1">{item.name}</span>
                  {isNotifications && unreadNotificationsCount > 0 && (
                    <span className="px-1.5 py-0.5 text-[10px] font-bold bg-brand-500 text-white rounded-full">
                      {unreadNotificationsCount}
                    </span>
                  )}
                </Link>
              );
            })}
          </nav>

          <div className="p-3 border-t border-slate-800">
            <button
              onClick={handleLogoutClick}
              className="flex items-center gap-3.5 w-full px-3 py-2.5 rounded-lg text-sm font-medium text-red-400 hover:text-red-300 hover:bg-red-500/5 transition-all"
            >
              <LogOut className="w-5 h-5" />
              <span>Logout</span>
            </button>
          </div>
        </aside>
      </div>

      {/* 3. Main content viewport */}
      <div className="flex-1 flex flex-col min-w-0 overflow-hidden">
        {/* Top Navbar */}
        <header className="h-16 flex items-center justify-between px-6 border-b border-slate-800 bg-slate-900/30 backdrop-blur-md z-10">
          {/* Left panel options */}
          <div className="flex items-center gap-4">
            <button
              onClick={() => setIsMobileMenuOpen(true)}
              className="p-1 hover:bg-slate-850 rounded-lg text-slate-400 hover:text-slate-200 md:hidden transition-colors"
            >
              <Menu className="w-6 h-6" />
            </button>
            <div className="text-xs text-slate-400 font-medium hidden sm:block">
              Role: <span className="text-indigo-400 font-semibold uppercase">{user?.roleName || 'ADMIN'}</span>
            </div>
          </div>

          {/* Right panel profile details */}
          <div className="flex items-center gap-4">
            {/* Notification bell quick toggle */}
            <Link 
              to="/notifications" 
              className="relative p-1.5 hover:bg-slate-800 rounded-lg text-slate-450 hover:text-slate-200 transition-colors group shadow-inner border border-slate-800"
            >
              <Bell className="w-5 h-5" />
              {unreadNotificationsCount > 0 && (
                <span className="absolute top-1.5 right-1.5 w-2 h-2 bg-brand-500 rounded-full ring-2 ring-slate-900 animate-pulse" />
              )}
            </Link>

            {/* Profile trigger */}
            <Link 
              to="/profile" 
              className="flex items-center gap-3 hover:bg-slate-800/40 p-1.5 rounded-xl border border-transparent hover:border-slate-800 transition-all group"
            >
              <div className="w-8 h-8 rounded-lg bg-gradient-to-br from-brand-500 to-indigo-650 flex items-center justify-center font-semibold text-white shadow shadow-brand-500/20 group-hover:scale-95 transition-transform text-sm uppercase">
                {user?.firstName ? user.firstName[0] : <User className="w-4 h-4" />}
              </div>
              <div className="text-left hidden sm:block">
                <div className="text-xs font-semibold text-slate-200 group-hover:text-white transition-colors">
                  {user?.firstName} {user?.lastName}
                </div>
                <div className="text-[10px] text-slate-500 font-medium">
                  {user?.email || user?.phoneNumber}
                </div>
              </div>
            </Link>
          </div>
        </header>

        {/* Dynamic page container */}
        <main className="flex-1 overflow-y-auto p-6 bg-slate-950/20">
          <div className="max-w-7xl mx-auto space-y-6">
            {children}
          </div>
        </main>
      </div>
    </div>
  );
};
