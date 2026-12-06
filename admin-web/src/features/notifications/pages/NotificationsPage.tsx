import React, { useState, useEffect } from 'react';
import { 
  Bell, 
  CheckCheck, 
  Trash2, 
  MailOpen, 
  Mail,
  Clock,
  AlertCircle,
  FileSpreadsheet,
  Loader2
} from 'lucide-react';
import { toast } from 'react-hot-toast';
import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

interface NotificationItem {
  id: string;
  title: string;
  body: string;
  type: 'ATTENDANCE' | 'TASK' | 'REPORT' | 'SYSTEM' | 'EMPLOYEE' | 'ADMIN';
  isRead: boolean;
  createdAt: string;
}

export const NotificationsPage: React.FC = () => {
  const [notifications, setNotifications] = useState<NotificationItem[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [filter, setFilter] = useState<'all' | 'unread'>('all');

  const fetchNotifications = async () => {
    try {
      setIsLoading(true);
      const response = await apiClient.get(API_ENDPOINTS.NOTIFICATIONS);
      const fetchedNotifications = response.data?.data || response.data || [];
      setNotifications(fetchedNotifications);
    } catch (err) {
      console.error('Failed to fetch notifications', err);
      toast.error('Failed to load notifications');
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    fetchNotifications();
  }, []);

  const handleMarkRead = async (id: string) => {
    try {
      await apiClient.patch(API_ENDPOINTS.NOTIFICATION_READ(id));
      setNotifications(prev => prev.map(n => n.id === id ? { ...n, isRead: true } : n));
      window.dispatchEvent(new CustomEvent('notifications-updated'));
      toast.success('Marked as read');
    } catch (err) {
      console.error('Failed to mark notification as read', err);
      toast.error('Failed to mark as read');
    }
  };

  const handleMarkUnread = async (id: string) => {
    try {
      await apiClient.patch(API_ENDPOINTS.NOTIFICATION_UNREAD(id));
      setNotifications(prev => prev.map(n => n.id === id ? { ...n, isRead: false } : n));
      window.dispatchEvent(new CustomEvent('notifications-updated'));
      toast.success('Marked as unread');
    } catch (err) {
      console.error('Failed to mark notification as unread', err);
      toast.error('Failed to mark as unread');
    }
  };

  const handleDelete = async (id: string) => {
    try {
      await apiClient.delete(API_ENDPOINTS.NOTIFICATION_DELETE(id));
      setNotifications(prev => prev.filter(n => n.id !== id));
      window.dispatchEvent(new CustomEvent('notifications-updated'));
      toast.success('Alert deleted');
    } catch (err) {
      console.error('Failed to delete notification', err);
      toast.error('Failed to delete notification');
    }
  };

  const handleMarkAllRead = async () => {
    try {
      await apiClient.patch(API_ENDPOINTS.NOTIFICATIONS_READ_ALL);
      setNotifications(prev => prev.map(n => ({ ...n, isRead: true })));
      window.dispatchEvent(new CustomEvent('notifications-updated'));
      toast.success('All notifications marked as read');
    } catch (err) {
      console.error('Failed to mark all read', err);
      toast.error('Failed to mark all as read');
    }
  };

  const handleClearAll = async () => {
    if (window.confirm('Clear all notifications?')) {
      try {
        await Promise.all(notifications.map(n => apiClient.delete(API_ENDPOINTS.NOTIFICATION_DELETE(n.id))));
        setNotifications([]);
        window.dispatchEvent(new CustomEvent('notifications-updated'));
        toast.success('Inbox cleared');
      } catch (err) {
        console.error('Failed to clear inbox', err);
        toast.error('Failed to clear inbox completely');
        fetchNotifications();
        window.dispatchEvent(new CustomEvent('notifications-updated'));
      }
    }
  };

  const filtered = notifications.filter(n => filter === 'unread' ? !n.isRead : true);

  const getIcon = (type: string) => {
    switch (type) {
      case 'ATTENDANCE': return <Clock className="w-5 h-5 text-amber-400" />;
      case 'REPORT': return <FileSpreadsheet className="w-5 h-5 text-emerald-400" />;
      case 'TASK': return <AlertCircle className="w-5 h-5 text-red-400" />;
      default: return <Bell className="w-5 h-5 text-brand-400" />;
    }
  };

  const getRelativeTime = (dateStr: string) => {
    const diffMs = Date.now() - new Date(dateStr).getTime();
    const diffMins = Math.round(diffMs / 60000);
    const diffHours = Math.round(diffMs / 3600000);

    if (diffMins < 60) return `${diffMins}m ago`;
    if (diffHours < 24) return `${diffHours}h ago`;
    return new Date(dateStr).toLocaleDateString();
  };

  return (
    <div className="space-y-6 max-w-4xl mx-auto">
      {/* Title */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Admin Alerts</h1>
          <p className="text-xs text-slate-400 font-medium mt-1">
            Stay up to date with real-time shift anomalies and task updates.
          </p>
        </div>
        
        {notifications.length > 0 && (
          <div className="flex gap-2">
            <button
              onClick={handleMarkAllRead}
              className="btn-secondary py-1.5 px-3 text-xs flex items-center gap-1"
            >
              <CheckCheck className="w-3.5 h-3.5" />
              <span>Mark all read</span>
            </button>
            <button
              onClick={handleClearAll}
              className="btn-secondary py-1.5 px-3 text-xs flex items-center gap-1 border-red-500/20 hover:bg-red-950/10 hover:text-red-400"
            >
              <Trash2 className="w-3.5 h-3.5" />
              <span>Clear inbox</span>
            </button>
          </div>
        )}
      </div>

      {/* Filter switches */}
      <div className="flex gap-2 border-b border-slate-800 pb-3">
        <button
          onClick={() => setFilter('all')}
          className={`px-4 py-1.5 text-xs font-semibold rounded-lg transition-all ${
            filter === 'all' 
              ? 'bg-slate-800 text-slate-100' 
              : 'text-slate-500 hover:text-slate-350'
          }`}
        >
          All Notifications ({notifications.length})
        </button>
        <button
          onClick={() => setFilter('unread')}
          className={`px-4 py-1.5 text-xs font-semibold rounded-lg transition-all ${
            filter === 'unread' 
              ? 'bg-slate-800 text-slate-100' 
              : 'text-slate-500 hover:text-slate-350'
          }`}
        >
          Unread ({notifications.filter(n => !n.isRead).length})
        </button>
      </div>

      {/* List */}
      <div className="space-y-3">
        {isLoading ? (
          <div className="flex justify-center items-center py-12">
            <Loader2 className="w-8 h-8 animate-spin text-brand-500" />
          </div>
        ) : (
          filtered.map((item) => (
            <div 
              key={item.id}
              className={`p-4 rounded-xl border transition-all flex items-start gap-4 ${
                item.isRead 
                  ? 'bg-slate-900/10 border-slate-900/40 opacity-70' 
                  : 'bg-slate-900/40 border-slate-800 ring-1 ring-brand-500/10'
              }`}
            >
              {/* Type Icon */}
              <div className="p-2.5 bg-slate-950 border border-slate-850 rounded-xl">
                {getIcon(item.type)}
              </div>

              {/* Content text */}
              <div className="flex-1 text-left min-w-0">
                <div className="flex items-center gap-2">
                  <h4 className="text-sm font-bold text-slate-200 truncate">{item.title}</h4>
                  {!item.isRead && (
                    <span className="w-1.5 h-1.5 rounded-full bg-brand-500 flex-shrink-0" />
                  )}
                </div>
                <p className="text-xs text-slate-400 mt-1 leading-relaxed">{item.body}</p>
                <span className="text-[10px] text-slate-550 font-medium mt-2 block">{getRelativeTime(item.createdAt)}</span>
              </div>

              {/* Quick action buttons */}
              <div className="flex items-center gap-1">
                {item.isRead ? (
                  <button
                    onClick={() => handleMarkUnread(item.id)}
                    className="p-1.5 text-slate-500 hover:text-slate-300 rounded hover:bg-slate-850"
                    title="Mark as Unread"
                  >
                    <Mail className="w-4 h-4" />
                  </button>
                ) : (
                  <button
                    onClick={() => handleMarkRead(item.id)}
                    className="p-1.5 text-slate-500 hover:text-slate-300 rounded hover:bg-slate-850"
                    title="Mark as Read"
                  >
                    <MailOpen className="w-4 h-4" />
                  </button>
                )}
                <button
                  onClick={() => handleDelete(item.id)}
                  className="p-1.5 text-slate-500 hover:text-red-400 rounded hover:bg-slate-850"
                  title="Delete alert"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            </div>
          ))
        )}

        {!isLoading && filtered.length === 0 && (
          <div className="glass-panel py-12 text-center border border-slate-800 rounded-xl">
            <Bell className="w-8 h-8 text-slate-600 mx-auto mb-3" />
            <p className="text-xs text-slate-500 font-semibold italic">Your alert inbox is completely clear.</p>
          </div>
        )}
      </div>
    </div>
  );
};
