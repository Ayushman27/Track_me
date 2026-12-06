import React, { useEffect, useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { ArrowLeft, Loader2, Save } from 'lucide-react';
import { toast } from 'react-hot-toast';
import { employeesApi } from '../api/employeesApi';
import { FormField } from '../../../components/FormField';
import { Button } from '../../../components/Button';

// Base schema for validation
const employeeFormSchema = z.object({
  firstName: z.string().min(1, 'First name is required'),
  lastName: z.string().min(1, 'Last name is required'),
  phoneNumber: z.string()
    .min(10, 'Phone number must be at least 10 digits')
    .max(15, 'Phone number cannot exceed 15 digits')
    .regex(/^\+?[1-9]\d{1,14}$/, 'Invalid phone number format (use international e.g. +919876543210)'),
  email: z.string().email('Invalid email address').or(z.literal('')),
  roleName: z.enum(['ADMIN', 'MANAGER', 'EMPLOYEE']),
  managerId: z.string().uuid('Manager must be a valid selection').or(z.literal('')),
  department: z.string().optional(),
  designation: z.string().optional(),
  primaryLocation: z.string().optional(),
  isActive: z.boolean().optional(),
  password: z.string().optional(), // We'll add conditional checks below
});

type EmployeeFormValues = z.infer<typeof employeeFormSchema>;

export const EmployeeFormPage: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const isEditMode = !!id;
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const [isSubmitting, setIsSubmitting] = useState(false);

  // 1. Fetch managers list for the supervisor dropdown selection
  const { data: managers = [], isLoading: isManagersLoading } = useQuery({
    queryKey: ['managersLookup'],
    queryFn: employeesApi.getManagers,
  });

  // 2. Fetch employee details (if in EDIT mode)
  const { data: employeeData, isLoading: isEmployeeLoading } = useQuery({
    queryKey: ['employeeEditData', id],
    queryFn: () => employeesApi.getEmployee(id!),
    enabled: isEditMode,
  });

  const {
    register,
    handleSubmit,
    reset,
    watch,
    formState: { errors },
  } = useForm<EmployeeFormValues>({
    resolver: zodResolver(employeeFormSchema),
    defaultValues: {
      firstName: '',
      lastName: '',
      phoneNumber: '',
      email: '',
      roleName: 'EMPLOYEE',
      managerId: '',
      department: '',
      designation: '',
      primaryLocation: '',
      isActive: true,
      password: '',
    },
  });

  // Watch role to conditionally show/hide manager selection (only relevant for employees)
  const selectedRole = watch('roleName');

  // Populate form fields once employee details are loaded in edit mode
  useEffect(() => {
    if (isEditMode && employeeData) {
      reset({
        firstName: employeeData.firstName || '',
        lastName: employeeData.lastName || '',
        phoneNumber: employeeData.phoneNumber || '',
        email: employeeData.email || '',
        roleName: employeeData.role?.name || 'EMPLOYEE',
        managerId: employeeData.managerId || '',
        department: employeeData.department || '',
        designation: employeeData.designation || '',
        primaryLocation: employeeData.primaryLocation || '',
        isActive: employeeData.isActive,
        password: '', // Password is never loaded on edits
      });
    }
  }, [isEditMode, employeeData, reset]);

  // Mutations
  const createMutation = useMutation({
    mutationFn: employeesApi.createEmployee,
    onSuccess: (newEmp) => {
      toast.success(`Employee ${newEmp.firstName} created successfully`);
      queryClient.invalidateQueries({ queryKey: ['employees'] });
      navigate('/employees');
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to create employee');
      setIsSubmitting(false);
    },
  });

  const updateMutation = useMutation({
    mutationFn: ({ userId, data }: { userId: string; data: any }) => 
      employeesApi.updateEmployee(userId, data),
    onSuccess: (updatedEmp) => {
      toast.success(`Employee ${updatedEmp.firstName} updated successfully`);
      queryClient.invalidateQueries({ queryKey: ['employees'] });
      queryClient.invalidateQueries({ queryKey: ['employeeDetails', id] });
      navigate('/employees');
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to update employee');
      setIsSubmitting(false);
    },
  });

  const onSubmit = async (values: EmployeeFormValues) => {
    // Basic password validation for creation
    if (!isEditMode && (!values.password || values.password.length < 6)) {
      toast.error('Password is required and must be at least 6 characters for new employees');
      return;
    }

    setIsSubmitting(true);
    
    // Prepare Payload
    const payload: any = {
      firstName: values.firstName,
      lastName: values.lastName,
      phoneNumber: values.phoneNumber,
      email: values.email || undefined,
      roleName: values.roleName,
      managerId: values.managerId || null,
      department: values.department || undefined,
      designation: values.designation || undefined,
      primaryLocation: values.primaryLocation || undefined,
    };

    if (isEditMode) {
      payload.isActive = values.isActive;
      updateMutation.mutate({ userId: id!, data: payload });
    } else {
      payload.password = values.password;
      createMutation.mutate(payload);
    }
  };

  if (isEditMode && isEmployeeLoading) {
    return (
      <div className="flex flex-col items-center justify-center py-20 gap-3">
        <Loader2 className="w-8 h-8 animate-spin text-brand-500" />
        <span className="text-xs text-slate-400 font-semibold">Loading profile information...</span>
      </div>
    );
  }

  return (
    <div className="space-y-6 max-w-3xl mx-auto">
      {/* Back button */}
      <div className="border-b border-slate-800/80 pb-4">
        <button
          onClick={() => navigate('/employees')}
          className="flex items-center gap-2 text-xs font-semibold text-slate-400 hover:text-slate-200 transition-colors"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>Back to Employee Management</span>
        </button>
      </div>

      <div className="glass-panel p-8 rounded-2xl border border-slate-800 shadow-2xl relative overflow-hidden">
        {/* Glow accent */}
        <div className="absolute -top-12 -right-12 w-32 h-32 bg-brand-500/5 blur-3xl rounded-full" />

        <div className="mb-6">
          <h2 className="text-xl font-bold text-slate-100">{isEditMode ? 'Edit Employee Details' : 'Add New Employee'}</h2>
          <p className="text-xs text-slate-500 mt-1">
            {isEditMode 
              ? 'Update supervisor mappings, contact details, or profile flags.' 
              : 'Register a new account credentials and assign a role designation.'
            }
          </p>
        </div>

        <form onSubmit={handleSubmit(onSubmit)} className="space-y-6">
          {/* Grid: First and Last Name */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="First Name" error={errors.firstName?.message} required>
              <input
                type="text"
                placeholder="Enter first name"
                {...register('firstName')}
                disabled={isSubmitting}
              />
            </FormField>

            <FormField label="Last Name" error={errors.lastName?.message} required>
              <input
                type="text"
                placeholder="Enter last name"
                {...register('lastName')}
                disabled={isSubmitting}
              />
            </FormField>
          </div>

          {/* Grid: Phone and Email */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField 
              label="Phone Number" 
              error={errors.phoneNumber?.message} 
              required
              helperText="Must include country code (e.g. +919876543210)"
            >
              <input
                type="tel"
                placeholder="+919876543210"
                {...register('phoneNumber')}
                disabled={isSubmitting}
              />
            </FormField>

            <FormField label="Email Address" error={errors.email?.message}>
              <input
                type="email"
                placeholder="e.g. employee@company.com"
                {...register('email')}
                disabled={isSubmitting}
              />
            </FormField>
          </div>

          {/* Conditional password input on ADD mode */}
          {!isEditMode && (
            <FormField 
              label="Account Password" 
              error={errors.password?.message} 
              required
              helperText="Min. 6 characters. Used by the employee for mobile or web login."
            >
              <input
                type="password"
                placeholder="Create password"
                {...register('password')}
                disabled={isSubmitting}
              />
            </FormField>
          )}

          {/* Grid: Role, Manager selection */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="Role Designation" error={errors.roleName?.message} required>
              <select
                {...register('roleName')}
                disabled={isSubmitting}
                className="input-field"
              >
                <option value="EMPLOYEE">Employee</option>
                <option value="MANAGER">Manager</option>
                <option value="ADMIN">Admin</option>
              </select>
            </FormField>

            {selectedRole === 'EMPLOYEE' && (
              <FormField 
                label="Assigned Manager" 
                error={errors.managerId?.message}
                helperText={isManagersLoading ? "Loading supervisor roles..." : ""}
              >
                <select
                  {...register('managerId')}
                  disabled={isSubmitting || isManagersLoading}
                  className="input-field"
                >
                  <option value="">No Manager / Direct Report</option>
                  {managers.map((mgr) => (
                    <option key={mgr.id} value={mgr.id}>
                      {mgr.firstName} {mgr.lastName} ({mgr.phoneNumber})
                    </option>
                  ))}
                </select>
              </FormField>
            )}
          </div>

          {/* Grid: Department, Designation */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="Department" error={errors.department?.message}>
              <input
                type="text"
                placeholder="e.g. Sales, Engineering"
                {...register('department')}
                disabled={isSubmitting}
              />
            </FormField>

            <FormField label="Designation" error={errors.designation?.message}>
              <input
                type="text"
                placeholder="e.g. Sales Agent, Senior Dev"
                {...register('designation')}
                disabled={isSubmitting}
              />
            </FormField>
          </div>

          {/* Primary Office Location */}
          <FormField label="Primary Office Location" error={errors.primaryLocation?.message}>
            <input
              type="text"
              placeholder="e.g. Mumbai HQ, Bangalore Tech Hub"
              {...register('primaryLocation')}
              disabled={isSubmitting}
            />
          </FormField>

          {/* Edit-mode exclusive Status Toggle */}
          {isEditMode && (
            <div className="flex items-center gap-3 p-4 bg-slate-900/60 border border-slate-800 rounded-xl">
              <input
                type="checkbox"
                id="isActive"
                {...register('isActive')}
                disabled={isSubmitting}
                className="w-4 h-4 text-brand-650 bg-slate-950 border-slate-800 rounded focus:ring-brand-500/50"
              />
              <label htmlFor="isActive" className="text-sm font-medium text-slate-200 select-none cursor-pointer">
                Account Status is Active
              </label>
            </div>
          )}

          {/* Submission button */}
          <div className="flex items-center justify-end gap-3 border-t border-slate-800 pt-6">
            <button
              type="button"
              onClick={() => navigate('/employees')}
              disabled={isSubmitting}
              className="btn-secondary"
            >
              Cancel
            </button>
            <Button
              type="submit"
              isLoading={isSubmitting}
              icon={<Save className="w-4 h-4" />}
            >
              {isEditMode ? 'Save Profile Changes' : 'Register Employee'}
            </Button>
          </div>
        </form>
      </div>
    </div>
  );
};
