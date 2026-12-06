import React, { useEffect, useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { useForm, useFieldArray } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { 
  Save, 
  MapPin, 
  Plus, 
  Trash2, 
  Bell, 
  Clock, 
  Building,
  Loader2
} from 'lucide-react';
import { toast } from 'react-hot-toast';
import { settingsApi } from '../api/settingsApi';
import { FormField } from '../../../components/FormField';
import { Button } from '../../../components/Button';

const settingsFormSchema = z.object({
  workingHours: z.string().regex(/^\d{2}:\d{2}-\d{2}:\d{2}$/, 'Format must be HH:MM-HH:MM (e.g. 09:00-18:00)'),
  organizationProfile: z.object({
    companyName: z.string().min(1, 'Company Name is required'),
    contactEmail: z.string().email('Invalid email address').or(z.literal('')),
    timezone: z.string().min(1, 'Timezone is required'),
  }),
  notificationPreferences: z.object({
    emailOnLateClockIn: z.boolean(),
    emailOnReportSubmission: z.boolean(),
    trackingFrequencyMinutes: z.coerce.number().min(1).max(120),
  }),
  officeLocations: z.array(z.object({
    name: z.string().min(1, 'Location name is required'),
    latitude: z.coerce.number().min(-90).max(90),
    longitude: z.coerce.number().min(-180).max(180),
    radiusMeters: z.coerce.number().min(10).max(10000),
  })),
});

type SettingsFormValues = z.infer<typeof settingsFormSchema>;

export const SettingsPage: React.FC = () => {
  const queryClient = useQueryClient();
  const [isSubmitting, setIsSubmitting] = useState(false);

  // Fetch settings
  const { data: settings, isLoading } = useQuery({
    queryKey: ['orgSettings'],
    queryFn: settingsApi.getSettings,
  });

  const {
    register,
    control,
    handleSubmit,
    reset,
    formState: { errors },
  } = useForm<SettingsFormValues>({
    resolver: zodResolver(settingsFormSchema),
    defaultValues: {
      workingHours: '09:00-18:00',
      organizationProfile: {
        companyName: '',
        contactEmail: '',
        timezone: 'UTC',
      },
      notificationPreferences: {
        emailOnLateClockIn: true,
        emailOnReportSubmission: true,
        trackingFrequencyMinutes: 10,
      },
      officeLocations: [],
    },
  });

  const { fields: locationFields, append: appendLocation, remove: removeLocation } = useFieldArray({
    control,
    name: 'officeLocations',
  });

  // Populate form
  useEffect(() => {
    if (settings) {
      reset({
        workingHours: settings.workingHours || '09:00-18:00',
        organizationProfile: {
          companyName: settings.organizationProfile?.companyName || '',
          contactEmail: settings.organizationProfile?.contactEmail || '',
          timezone: settings.organizationProfile?.timezone || 'UTC',
        },
        notificationPreferences: {
          emailOnLateClockIn: !!settings.notificationPreferences?.emailOnLateClockIn,
          emailOnReportSubmission: !!settings.notificationPreferences?.emailOnReportSubmission,
          trackingFrequencyMinutes: settings.notificationPreferences?.trackingFrequencyMinutes || 10,
        },
        officeLocations: settings.officeLocations || [],
      });
    }
  }, [settings, reset]);

  // Mutation
  const updateMutation = useMutation({
    mutationFn: settingsApi.updateSettings,
    onSuccess: () => {
      toast.success('Configuration settings saved successfully');
      queryClient.invalidateQueries({ queryKey: ['orgSettings'] });
      setIsSubmitting(false);
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.message || err.message || 'Failed to update settings');
      setIsSubmitting(false);
    },
  });

  const onSubmit = (values: SettingsFormValues) => {
    setIsSubmitting(true);
    updateMutation.mutate(values);
  };

  if (isLoading) {
    return (
      <div className="flex flex-col items-center justify-center py-20 gap-3">
        <Loader2 className="w-8 h-8 animate-spin text-brand-500" />
        <span className="text-xs text-slate-400 font-semibold">Loading system settings...</span>
      </div>
    );
  }

  return (
    <div className="space-y-6 max-w-4xl mx-auto">
      {/* Title */}
      <div>
        <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Settings Console</h1>
        <p className="text-xs text-slate-400 font-medium mt-1">
          Configure tracking frequency, geofencing parameters, and organizational shifts.
        </p>
      </div>

      <form onSubmit={handleSubmit(onSubmit)} className="space-y-6">
        {/* Profile Card */}
        <div className="glass-panel p-6 rounded-xl border border-slate-800/80 bg-slate-900/10 space-y-4">
          <h3 className="text-sm font-semibold text-slate-200 flex items-center gap-2 border-b border-slate-800/80 pb-3 mb-4">
            <Building className="w-4.5 h-4.5 text-brand-400" />
            <span>Organization Profile</span>
          </h3>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField label="Company Name" error={errors.organizationProfile?.companyName?.message} required>
              <input type="text" placeholder="e.g. Humantech solutions" {...register('organizationProfile.companyName')} disabled={isSubmitting} />
            </FormField>
            <FormField label="Billing/Admin Email" error={errors.organizationProfile?.contactEmail?.message}>
              <input type="email" placeholder="admin@company.com" {...register('organizationProfile.contactEmail')} disabled={isSubmitting} />
            </FormField>
          </div>
          <FormField label="Standard Timezone" error={errors.organizationProfile?.timezone?.message} required>
            <select {...register('organizationProfile.timezone')} className="input-field" disabled={isSubmitting}>
              <option value="UTC">Coordinated Universal Time (UTC)</option>
              <option value="Asia/Kolkata">India Standard Time (IST - Asia/Kolkata)</option>
              <option value="America/New_York">Eastern Time (EST - America/New_York)</option>
              <option value="Europe/London">Greenwich Mean Time (GMT - Europe/London)</option>
            </select>
          </FormField>
        </div>

        {/* Operating Hours & Tracking settings */}
        <div className="glass-panel p-6 rounded-xl border border-slate-800/80 bg-slate-900/10 space-y-4">
          <h3 className="text-sm font-semibold text-slate-200 flex items-center gap-2 border-b border-slate-800/80 pb-3 mb-4">
            <Clock className="w-4.5 h-4.5 text-emerald-400" />
            <span>Shift & Tracking Frequencies</span>
          </h3>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <FormField 
              label="Standard Shift Hours" 
              error={errors.workingHours?.message} 
              required
              helperText="Format: HH:MM-HH:MM (24-hour style)"
            >
              <input type="text" placeholder="09:00-18:00" {...register('workingHours')} disabled={isSubmitting} />
            </FormField>

            <FormField 
              label="GPS Tracking Interval (Minutes)" 
              error={errors.notificationPreferences?.trackingFrequencyMinutes?.message}
              required
              helperText="How often the mobile app reports coordinates"
            >
              <select {...register('notificationPreferences.trackingFrequencyMinutes')} className="input-field" disabled={isSubmitting}>
                <option value="5">Every 5 minutes</option>
                <option value="10">Every 10 minutes</option>
                <option value="15">Every 15 minutes</option>
                <option value="30">Every 30 minutes</option>
                <option value="60">Every 60 minutes</option>
              </select>
            </FormField>
          </div>
        </div>

        {/* Geofenced Office Locations */}
        <div className="glass-panel p-6 rounded-xl border border-slate-800/80 bg-slate-900/10 space-y-4">
          <div className="flex justify-between items-center border-b border-slate-800/80 pb-3 mb-4">
            <h3 className="text-sm font-semibold text-slate-200 flex items-center gap-2 m-0">
              <MapPin className="w-4.5 h-4.5 text-indigo-400" />
              <span>Office Geofences (Office Locations)</span>
            </h3>
            <button
              type="button"
              onClick={() => appendLocation({ name: '', latitude: 28.57, longitude: 77.32, radiusMeters: 100 })}
              className="btn-secondary py-1 px-2.5 text-xs flex items-center gap-1"
              disabled={isSubmitting}
            >
              <Plus className="w-3.5 h-3.5" />
              <span>Add Location</span>
            </button>
          </div>

          <div className="space-y-4">
            {locationFields.map((field, index) => (
              <div 
                key={field.id}
                className="p-4 bg-slate-950/60 border border-slate-850 rounded-xl relative flex flex-col sm:flex-row gap-4 items-end"
              >
                <div className="flex-1 grid grid-cols-1 sm:grid-cols-4 gap-3 w-full">
                  <FormField label="Location Name" error={errors.officeLocations?.[index]?.name?.message} required>
                    <input type="text" placeholder="e.g. HQ Office" {...register(`officeLocations.${index}.name`)} disabled={isSubmitting} />
                  </FormField>
                  <FormField label="Latitude" error={errors.officeLocations?.[index]?.latitude?.message} required>
                    <input type="number" step="any" placeholder="28.57" {...register(`officeLocations.${index}.latitude`)} disabled={isSubmitting} />
                  </FormField>
                  <FormField label="Longitude" error={errors.officeLocations?.[index]?.longitude?.message} required>
                    <input type="number" step="any" placeholder="77.32" {...register(`officeLocations.${index}.longitude`)} disabled={isSubmitting} />
                  </FormField>
                  <FormField label="Radius (Meters)" error={errors.officeLocations?.[index]?.radiusMeters?.message} required>
                    <input type="number" placeholder="100" {...register(`officeLocations.${index}.radiusMeters`)} disabled={isSubmitting} />
                  </FormField>
                </div>

                <button
                  type="button"
                  onClick={() => removeLocation(index)}
                  className="p-2 text-slate-500 hover:text-red-400 bg-slate-900 border border-slate-800 rounded-lg hover:bg-slate-850 transition-colors self-end sm:mb-1.5"
                  disabled={isSubmitting}
                  title="Remove Location"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            ))}

            {locationFields.length === 0 && (
              <div className="text-center py-6 text-xs text-slate-500 font-semibold italic">
                No office geofence locations defined. Employees can clock-in from anywhere.
              </div>
            )}
          </div>
        </div>

        {/* Alert preferences */}
        <div className="glass-panel p-6 rounded-xl border border-slate-800/80 bg-slate-900/10 space-y-4">
          <h3 className="text-sm font-semibold text-slate-200 flex items-center gap-2 border-b border-slate-800/80 pb-3 mb-4">
            <Bell className="w-4.5 h-4.5 text-amber-400" />
            <span>Notification Preferences</span>
          </h3>
          <div className="space-y-3 font-medium">
            <div className="flex items-center gap-3">
              <input
                type="checkbox"
                id="emailOnLateClockIn"
                {...register('notificationPreferences.emailOnLateClockIn')}
                disabled={isSubmitting}
                className="w-4 h-4 text-brand-650 bg-slate-950 border-slate-800 rounded focus:ring-brand-500/50"
              />
              <label htmlFor="emailOnLateClockIn" className="text-xs text-slate-300 select-none cursor-pointer">
                Send supervisor alerts when an employee clocks in late (after 09:30 AM).
              </label>
            </div>

            <div className="flex items-center gap-3">
              <input
                type="checkbox"
                id="emailOnReportSubmission"
                {...register('notificationPreferences.emailOnReportSubmission')}
                disabled={isSubmitting}
                className="w-4 h-4 text-brand-650 bg-slate-950 border-slate-800 rounded focus:ring-brand-500/50"
              />
              <label htmlFor="emailOnReportSubmission" className="text-xs text-slate-300 select-none cursor-pointer">
                Send email summaries immediately upon daily work report submissions.
              </label>
            </div>
          </div>
        </div>

        {/* Submit */}
        <div className="flex justify-end gap-3 pt-4 border-t border-slate-800/80">
          <Button
            type="submit"
            isLoading={isSubmitting}
            icon={<Save className="w-4 h-4" />}
          >
            Save Configurations
          </Button>
        </div>
      </form>
    </div>
  );
};
