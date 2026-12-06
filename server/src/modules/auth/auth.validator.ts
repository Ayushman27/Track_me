import { z } from 'zod';

export const sendOtpSchema = z.object({
  body: z.object({
    phoneNumber: z.string().min(10).max(15).regex(/^\+?[1-9]\d{1,14}$/, 'Invalid phone number format'),
  }),
});

export const verifyOtpSchema = z.object({
  body: z.object({
    phoneNumber: z.string().min(10).max(15).regex(/^\+?[1-9]\d{1,14}$/, 'Invalid phone number format'),
    code: z.string().length(6, 'OTP code must be 6 digits'),
    deviceToken: z.string().optional(),
    deviceInfo: z.string().optional(),
  }),
});

export const refreshTokenSchema = z.object({
  body: z.object({
    refreshToken: z.string().min(1, 'Refresh token is required'),
  }),
});

export const logoutSchema = z.object({
  body: z.object({
    refreshToken: z.string().min(1, 'Refresh token is required'),
  }),
});

export const signupSchema = z.object({
  body: z.object({
    phoneNumber: z.string().min(10).max(15).regex(/^\+?[1-9]\d{1,14}$/, 'Invalid phone number format'),
    firstName: z.string().min(1, 'First name is required'),
    lastName: z.string().min(1, 'Last name is required'),
    email: z.string().email('Invalid email format').optional(),
    password: z.string().min(6, 'Password must be at least 6 characters long'),
  }),
});

export const loginPasswordSchema = z.object({
  body: z.object({
    identifier: z.string().min(1, 'Identifier (phone or email) is required'),
    password: z.string().min(1, 'Password is required'),
    deviceToken: z.string().optional(),
    deviceInfo: z.string().optional(),
  }),
});

export const changePasswordSchema = z.object({
  body: z.object({
    currentPassword: z.string().min(1, 'Current password is required'),
    newPassword: z.string().min(6, 'New password must be at least 6 characters long'),
  }),
});

export const loginWithOtpSchema = z.object({
  body: z.object({
    mobileNumber: z.string().min(10, 'Mobile number is required'),
  }),
});

export const verifyLoginOtpSchema = z.object({
  body: z.object({
    mobileNumber: z.string().min(10, 'Mobile number is required'),
    otp: z.string().length(6, 'OTP must be a 6-digit numeric code'),
    deviceToken: z.string().optional(),
    deviceInfo: z.string().optional(),
  }),
});
