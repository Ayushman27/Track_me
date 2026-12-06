import { create } from 'zustand';

export interface UserProfile {
  id: string;
  phoneNumber: string;
  firstName: string;
  lastName: string;
  email: string | null;
  roleName: 'ADMIN' | 'MANAGER' | 'EMPLOYEE';
  department: string | null;
  designation: string | null;
  isActive: boolean;
}

interface AuthState {
  user: UserProfile | null;
  accessToken: string | null;
  isAuthenticated: boolean;
  isLoading: boolean;
  login: (user: UserProfile, accessToken: string, refreshToken: string) => void;
  logout: () => void;
  updateUser: (user: Partial<UserProfile>) => void;
  setAccessToken: (token: string) => void;
  setLoading: (isLoading: boolean) => void;
}

export const useAuthStore = create<AuthState>((set) => ({
  user: null,
  accessToken: null,
  isAuthenticated: false,
  isLoading: true, // Start as true to prevent flash of login screen during refresh check

  login: (user, accessToken, refreshToken) => {
    // SECURITY NOTE:
    // Storing refresh tokens in localStorage makes them susceptible to XSS attacks.
    // However, since the API endpoint POST /auth/refresh-token expects the refreshToken
    // in the request body rather than using HttpOnly cookies, storing it in localStorage 
    // is necessary for session persistence.
    localStorage.setItem('refreshToken', refreshToken);
    localStorage.setItem('hasSession', 'true');
    set({
      user,
      accessToken,
      isAuthenticated: true,
      isLoading: false,
    });
  },

  logout: () => {
    localStorage.removeItem('refreshToken');
    localStorage.removeItem('hasSession');
    set({
      user: null,
      accessToken: null,
      isAuthenticated: false,
      isLoading: false,
    });
  },

  updateUser: (updatedFields) => {
    set((state) => ({
      user: state.user ? { ...state.user, ...updatedFields } : null,
    }));
  },

  setAccessToken: (accessToken) => {
    set({ accessToken });
  },

  setLoading: (isLoading) => {
    set({ isLoading });
  },
}));
