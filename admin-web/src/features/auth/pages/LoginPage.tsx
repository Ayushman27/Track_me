import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { toast } from 'react-hot-toast';
import { Eye, EyeOff, HelpCircle } from 'lucide-react';
import logo from '../../../assets/logo.png';
import { useAuthStore } from '../../../store/authStore';
import { authApi } from '../api/authApi';
import { FormField } from '../../../components/FormField';
import { Button } from '../../../components/Button';
import { Modal } from '../../../components/Modal';

// Validation schema for login
const loginSchema = z.object({
  identifier: z.string()
    .min(1, 'Email or phone number is required')
    .refine((val) => {
      const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
      const phoneRegex = /^\+?[1-9]\d{1,14}$/; // E.164 phone format or general digits
      return emailRegex.test(val) || phoneRegex.test(val) || val.length >= 8;
    }, 'Please enter a valid email or phone number'),
  password: z.string().min(6, 'Password must be at least 6 characters'),
});

type LoginFormValues = z.infer<typeof loginSchema>;

export const LoginPage: React.FC = () => {
  const [showPassword, setShowPassword] = useState(false);
  const [isForgotModalOpen, setIsForgotModalOpen] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const { login, isAuthenticated } = useAuthStore();
  const navigate = useNavigate();

  // If already authenticated, redirect to dashboard
  useEffect(() => {
    if (isAuthenticated) {
      navigate('/dashboard', { replace: true });
    }
  }, [isAuthenticated, navigate]);

  const {
    register,
    handleSubmit,
    formState: { errors },
  } = useForm<LoginFormValues>({
    resolver: zodResolver(loginSchema),
    defaultValues: {
      identifier: '',
      password: '',
    },
  });

  const onSubmit = async (values: LoginFormValues) => {
    setIsSubmitting(true);
    try {
      const result = await authApi.login({
        identifier: values.identifier,
        password: values.password,
      });

      if (result.user.roleName !== 'ADMIN' && result.user.roleName !== 'MANAGER') {
        toast.error('Access restricted to Admins and Managers only.');
        return;
      }

      login(result.user, result.accessToken, result.refreshToken);
      toast.success(`Welcome back, ${result.user.firstName}!`);
      navigate('/dashboard', { replace: true });
    } catch (err: any) {
      console.error(err);
      const errorMessage = err.response?.data?.message || err.message || 'Invalid email/phone or password';
      toast.error(errorMessage);
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center p-4 relative overflow-hidden bg-slate-950">
      {/* Decorative Blur Orbs */}
      <div className="absolute top-1/4 left-1/4 -translate-x-1/2 -translate-y-1/2 w-96 h-96 rounded-full bg-brand-500/10 blur-[100px] pointer-events-none" />
      <div className="absolute bottom-1/4 right-1/4 translate-x-1/2 translate-y-1/2 w-96 h-96 rounded-full bg-indigo-500/10 blur-[100px] pointer-events-none" />

      {/* Login Card */}
      <div className="w-full max-w-md glass-panel rounded-2xl p-8 border border-slate-800/80 shadow-2xl relative z-10 animate-fade-in">
        
        {/* Header Block */}
        <div className="flex flex-col items-center mb-8">
          <div className="w-16 h-16 rounded-2xl overflow-hidden flex items-center justify-center bg-slate-900 border border-slate-800 shadow-xl mb-4">
            <img src={logo} alt="Track_me Logo" className="w-12 h-12 object-contain" />
          </div>
          <h1 className="text-2xl font-bold text-slate-100 tracking-tight text-center m-0">Track_me Admin</h1>
          <p className="text-xs text-slate-400 font-medium text-center mt-1.5">
            Management Portal & Dashboard
          </p>
        </div>

        {/* Login Form */}
        <form onSubmit={handleSubmit(onSubmit)} className="space-y-5">
          <FormField
            label="Email or Phone Number"
            error={errors.identifier?.message}
            required
          >
            <input
              type="text"
              placeholder="e.g. admin@trackme.com or +919876543210"
              {...register('identifier')}
              disabled={isSubmitting}
              autoComplete="username"
            />
          </FormField>

          <FormField
            label="Password"
            error={errors.password?.message}
            required
          >
            <div className="relative">
              <input
                type={showPassword ? 'text' : 'password'}
                placeholder="Enter password"
                {...register('password')}
                disabled={isSubmitting}
                autoComplete="current-password"
                className="pr-12"
              />
              <button
                type="button"
                onClick={() => setShowPassword(!showPassword)}
                className="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-200 p-1"
                tabIndex={-1}
              >
                {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
              </button>
            </div>
          </FormField>

          {/* Action Row */}
          <div className="flex items-center justify-end">
            <button
              type="button"
              onClick={() => setIsForgotModalOpen(true)}
              className="text-xs font-semibold text-brand-400 hover:text-brand-300 transition-colors"
            >
              Forgot Password?
            </button>
          </div>

          {/* Submit Button */}
          <Button
            type="submit"
            isLoading={isSubmitting}
            className="w-full mt-2 py-3"
          >
            Sign In to Dashboard
          </Button>
        </form>

        {/* Footer info */}
        <div className="mt-8 text-center text-[10px] text-slate-500 border-t border-slate-800/60 pt-4 flex items-center justify-center gap-1.5 font-medium">
          <span>Humantech Solutions India Pvt. Ltd.</span>
        </div>
      </div>

      {/* Forgot Password Modal */}
      <Modal
        isOpen={isForgotModalOpen}
        onClose={() => setIsForgotModalOpen(false)}
        title="Forgot Password?"
        size="sm"
      >
        <div className="flex flex-col items-center text-center p-2">
          <div className="p-3 bg-brand-500/10 border border-brand-500/20 text-brand-400 rounded-full mb-4">
            <HelpCircle className="w-8 h-8" />
          </div>
          <h4 className="text-sm font-semibold text-slate-200 mb-2">Password Reset Assistance</h4>
          <p className="text-xs text-slate-400 leading-relaxed mb-6">
            For security reasons, admin password resets must be initiated by an administrator or manager with database access. 
            Please contact your organization's IT support team to reset your password credentials.
          </p>
          <Button
            onClick={() => setIsForgotModalOpen(false)}
            className="w-full"
          >
            Got It, Close
          </Button>
        </div>
      </Modal>
    </div>
  );
};
