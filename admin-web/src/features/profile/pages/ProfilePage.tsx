import React, { useState } from 'react';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation } from '@tanstack/react-query';
import { User, Lock, Save, ShieldCheck } from 'lucide-react';
import { toast } from 'react-hot-toast';
import { useAuthStore } from '../../../store/authStore';
import { apiClient } from '../../../lib/apiClient';
import { FormField } from '../../../components/FormField';
import { Button } from '../../../components/Button';

const profileSchema = z.object({
  firstName: z.string().min(1, 'First name is required'),
  lastName: z.string().min(1, 'Last name is required'),
  email: z.string().email('Invalid email address').or(z.literal('')),
  password: z.string().optional().or(z.literal('')),
  confirmPassword: z.string().optional().or(z.literal('')),
}).refine((data) => {
  if (data.password && data.password.length > 0) {
    return data.password.length >= 6 && data.password === data.confirmPassword;
  }
  return true;
}, {
  message: "Passwords must match and be at least 6 characters",
  path: ["confirmPassword"],
});

type ProfileFormValues = z.infer<typeof profileSchema>;

export const ProfilePage: React.FC = () => {
  const { user, updateUser } = useAuthStore();
  const [isSubmitting, setIsSubmitting] = useState(false);

  const {
    register,
    handleSubmit,
    reset,
    formState: { errors },
  } = useForm<ProfileFormValues>({
    resolver: zodResolver(profileSchema),
    defaultValues: {
      firstName: user?.firstName || '',
      lastName: user?.lastName || '',
      email: user?.email || '',
      password: '',
      confirmPassword: '',
    },
  });

  // Mutation
  const profileMutation = useMutation({
    mutationFn: async (data: any) => {
      // Exclude confirmPassword and empty password
      const payload: any = {
        firstName: data.firstName,
        lastName: data.lastName,
        email: data.email || undefined,
      };
      if (data.password) {
        payload.password = data.password;
      }
      
      const res = await apiClient.patch('/admin/profile', payload);
      return res.data?.data || res.data;
    },
    onSuccess: (updatedUser) => {
      toast.success('Profile updated successfully');
      // Update global Zustand store user details
      if (user) {
        updateUser({
          firstName: updatedUser.firstName || user.firstName,
          lastName: updatedUser.lastName || user.lastName,
          email: updatedUser.email || user.email,
        });
      }
      reset({
        firstName: updatedUser.firstName || '',
        lastName: updatedUser.lastName || '',
        email: updatedUser.email || '',
        password: '',
        confirmPassword: '',
      });
      setIsSubmitting(false);
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to update profile');
      setIsSubmitting(false);
    },
  });

  const onSubmit = (values: ProfileFormValues) => {
    setIsSubmitting(true);
    profileMutation.mutate(values);
  };

  return (
    <div className="space-y-6 max-w-2xl mx-auto">
      {/* Title */}
      <div>
        <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Admin Self-Management</h1>
        <p className="text-xs text-slate-400 font-medium mt-1">
          Update your credential details, configure passwords, and audit your security privileges.
        </p>
      </div>

      <div className="glass-panel p-8 rounded-2xl border border-slate-800 shadow-2xl relative overflow-hidden">
        {/* Glow decoration */}
        <div className="absolute -top-12 -right-12 w-32 h-32 bg-indigo-500/5 blur-3xl rounded-full" />

        <div className="flex items-center gap-4 mb-6 border-b border-slate-800 pb-5">
          <div className="w-16 h-16 rounded-2xl bg-gradient-to-br from-indigo-500 to-brand-650 flex items-center justify-center text-white font-bold text-2xl shadow-xl shadow-indigo-550/10">
            {user?.firstName ? user.firstName[0].toUpperCase() : <User />}
          </div>
          <div className="text-left">
            <h3 className="text-lg font-bold text-slate-100">{user?.firstName} {user?.lastName}</h3>
            <span className="inline-flex items-center gap-1 mt-1 px-2.5 py-0.5 rounded bg-brand-500/10 text-brand-400 text-[10px] font-bold tracking-wider font-mono uppercase">
              <ShieldCheck className="w-3.5 h-3.5" />
              <span>{user?.roleName} Privileges</span>
            </span>
          </div>
        </div>

        <form onSubmit={handleSubmit(onSubmit)} className="space-y-5">
          {/* Names */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="First Name" error={errors.firstName?.message} required>
              <input type="text" {...register('firstName')} disabled={isSubmitting} />
            </FormField>
            <FormField label="Last Name" error={errors.lastName?.message} required>
              <input type="text" {...register('lastName')} disabled={isSubmitting} />
            </FormField>
          </div>

          {/* Email and Phone */}
          <FormField label="Email Address" error={errors.email?.message}>
            <input type="email" {...register('email')} disabled={isSubmitting} />
          </FormField>

          <FormField label="Primary Contact Number" helperText="Contact number is locked. Contact server support to alter register number.">
            <input
              type="text"
              value={user?.phoneNumber || ''}
              disabled
              className="bg-slate-900 border border-slate-850 text-slate-500 cursor-not-allowed"
            />
          </FormField>

          {/* Passwords */}
          <div className="border-t border-slate-800/80 pt-5 mt-6 space-y-4">
            <h4 className="text-xs font-semibold text-slate-400 uppercase tracking-wider flex items-center gap-1.5 mb-2">
              <Lock className="w-4 h-4 text-slate-500" />
              <span>Security Passcode Update</span>
            </h4>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <FormField 
                label="New Password" 
                error={errors.password?.message}
                helperText="Leave empty to retain active password"
              >
                <input type="password" placeholder="Min. 6 characters" {...register('password')} disabled={isSubmitting} />
              </FormField>
              <FormField label="Confirm Password" error={errors.confirmPassword?.message}>
                <input type="password" placeholder="Confirm password" {...register('confirmPassword')} disabled={isSubmitting} />
              </FormField>
            </div>
          </div>

          {/* Submit */}
          <div className="flex justify-end gap-3 pt-6 border-t border-slate-800/80 mt-6">
            <Button
              type="submit"
              isLoading={isSubmitting}
              icon={<Save className="w-4 h-4" />}
            >
              Update Credentials
            </Button>
          </div>
        </form>
      </div>
    </div>
  );
};
