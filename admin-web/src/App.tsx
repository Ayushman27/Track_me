import { useEffect } from 'react';
import { BrowserRouter } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Toaster } from 'react-hot-toast';
import axios from 'axios';
import { useAuthStore } from './store/authStore';
import { AppRoutes } from './routes/AppRoutes';
import { normalizeUser } from './features/auth/api/authApi';

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      refetchOnWindowFocus: false,
      retry: 1,
      staleTime: 5 * 60 * 1000, // 5 minutes
    },
  },
});

function App() {
  const { login, logout, setLoading } = useAuthStore();

  useEffect(() => {
    const restoreSession = async () => {
      const refreshToken = localStorage.getItem('refreshToken');
      const hasSession = localStorage.getItem('hasSession');

      if (!refreshToken || hasSession !== 'true') {
        setLoading(false);
        return;
      }

      const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:3000/api/v1';

      try {
        // 1. Call refresh token endpoint directly
        const refreshResponse = await axios.post(`${BASE_URL}/auth/refresh-token`, {
          refreshToken,
        });

        const refreshData = refreshResponse.data?.data || refreshResponse.data;
        const newAccessToken = refreshData?.accessToken;
        const newRefreshToken = refreshData?.refreshToken || refreshToken;

        if (!newAccessToken) {
          throw new Error('Access token not returned during session restoration');
        }

        // 2. Fetch user profile with the new access token
        const profileResponse = await axios.get(`${BASE_URL}/auth/profile`, {
          headers: {
            Authorization: `Bearer ${newAccessToken}`,
          },
        });

        const userProfile = profileResponse.data?.data || profileResponse.data;

        // 3. Login to Zustand store with normalized user object
        login(normalizeUser(userProfile), newAccessToken, newRefreshToken);
      } catch (err) {
        console.error('Failed to restore session:', err);
        logout();
      } finally {
        setLoading(false);
      }
    };

    restoreSession();
  }, [login, logout, setLoading]);

  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter>
        <AppRoutes />
        <Toaster
          position="top-right"
          toastOptions={{
            duration: 4000,
            style: {
              background: '#0f172a', // slate-900
              color: '#f1f5f9', // slate-100
              border: '1px solid #1e293b', // slate-800
              fontSize: '14px',
              borderRadius: '12px',
            },
          }}
        />
      </BrowserRouter>
    </QueryClientProvider>
  );
}

export default App;
