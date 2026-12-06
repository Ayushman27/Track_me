import { AuthRepository } from './auth.repository';
import { AppError } from '../../utils/AppError';
import { generateAccessToken, generateRefreshToken, verifyRefreshToken } from '../../utils/jwt';
import { AuditService } from '../audit/audit.service';
import { EmailService } from '../../utils/email.service';
import bcrypt from 'bcryptjs';
import { logger } from '../../utils/logger';

export class AuthService {
  private authRepository = new AuthRepository();

  async sendOtp(phoneNumber: string, ipAddress?: string, userAgent?: string) {
    const user = await this.authRepository.findUserByPhone(phoneNumber);
    if (!user) {
      throw new AppError('User not registered. Please contact your manager or admin.', 404);
    }

    if (!user.isActive) {
      throw new AppError('This user account is inactive.', 403);
    }

    if (!user.email) {
      throw new AppError('No registered email found for this account. Please contact your admin.', 400);
    }

    const code = Math.floor(100000 + Math.random() * 900000).toString();
    const expiresAt = new Date(Date.now() + 5 * 60 * 1000);

    await this.authRepository.saveOtp(phoneNumber, code, expiresAt);

    try {
      await EmailService.sendLoginOtp(user.email, code);
      logger.info(`OTP sent to email: ${user.email}`);
    } catch (err) {
      logger.error(`Failed to send OTP email to ${user.email}:`, err);
      throw new AppError('Failed to send OTP email. Please try again later.', 500);
    }

    await AuditService.logEvent({
      userId: user.id,
      action: 'SEND_OTP',
      details: `OTP sent via email to ${user.email}`,
      ipAddress,
      userAgent,
    });

    return { message: `OTP sent to your registered email (${user.email})` };
  }

  async verifyOtp(data: {
    phoneNumber: string;
    code: string;
    deviceToken?: string;
    deviceInfo?: string;
    ipAddress?: string;
    userAgent?: string;
  }) {
    const user = await this.authRepository.findUserByPhone(data.phoneNumber);
    if (!user) {
      throw new AppError('User not registered.', 404);
    }

    if (!user.isActive) {
      throw new AppError('This user account is inactive.', 403);
    }

    const latestOtp = await this.authRepository.findLatestOtp(data.phoneNumber);
    if (!latestOtp) {
      throw new AppError('No active OTP request found.', 400);
    }

    if (new Date() > latestOtp.expiresAt) {
      throw new AppError('OTP has expired.', 400);
    }

    if (latestOtp.code !== data.code) {
      throw new AppError('Invalid OTP code.', 400);
    }

    await this.authRepository.markOtpVerified(latestOtp.id);

    const tokenPayload = {
      userId: user.id,
      phoneNumber: user.phoneNumber,
      role: user.role.name,
      businessId: '',
    };

    const accessToken = generateAccessToken(tokenPayload);
    const refreshToken = generateRefreshToken(tokenPayload);

    await this.authRepository.createDeviceSession({
      userId: user.id,
      refreshToken,
      deviceToken: data.deviceToken,
      deviceInfo: data.deviceInfo,
    });

    await AuditService.logEvent({
      userId: user.id,
      action: 'LOGIN',
      details: `Logged in via phone ${data.phoneNumber}`,
      ipAddress: data.ipAddress,
      userAgent: data.userAgent,
    });

    return {
      user: {
        id: user.id,
        phoneNumber: user.phoneNumber,
        firstName: user.firstName,
        lastName: user.lastName,
        email: user.email,
        role: user.role.name,
        department: user.department,
        designation: user.designation,
        employeeId: user.employeeId,
      },
      accessToken,
      refreshToken,
    };
  }

  async requestLoginOtp(mobileNumber: string, ipAddress?: string, userAgent?: string) {
    return this.sendOtp(mobileNumber, ipAddress, userAgent);
  }

  async verifyLoginOtp(data: {
    mobileNumber: string;
    otp: string;
    deviceToken?: string;
    deviceInfo?: string;
    ipAddress?: string;
    userAgent?: string;
  }) {
    return this.verifyOtp({
      phoneNumber: data.mobileNumber,
      code: data.otp,
      deviceToken: data.deviceToken,
      deviceInfo: data.deviceInfo,
      ipAddress: data.ipAddress,
      userAgent: data.userAgent,
    });
  }

  async refreshAccessToken(data: { refreshToken: string; ipAddress?: string; userAgent?: string }) {
    try {
      const decoded = verifyRefreshToken(data.refreshToken);
      const session = await this.authRepository.findSessionByRefreshToken(data.refreshToken);

      if (!session || !session.isActive || session.userId !== decoded.userId) {
        throw new AppError('Invalid or inactive device session.', 401);
      }

      const tokenPayload = {
        userId: session.user.id,
        phoneNumber: session.user.phoneNumber,
        role: session.user.role.name,
        businessId: '',
      };

      const accessToken = generateAccessToken(tokenPayload);

      return { accessToken };
    } catch (error) {
      throw new AppError('Invalid or expired refresh token.', 401);
    }
  }

  async logout(refreshToken: string, ipAddress?: string, userAgent?: string) {
    const session = await this.authRepository.findSessionByRefreshToken(refreshToken);
    if (!session) {
      throw new AppError('Session not found.', 404);
    }

    await this.authRepository.revokeSession(refreshToken);

    await AuditService.logEvent({
      userId: session.userId,
      action: 'LOGOUT',
      details: 'Device session revoked',
      ipAddress,
      userAgent,
    });

    return { message: 'Logged out successfully' };
  }

  async getProfile(userId: string) {
    const prisma = require('../../config/db').default;
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: { role: true, manager: true },
    });

    if (!user) {
      throw new AppError('User profile not found.', 404);
    }

    return {
      id: user.id,
      phoneNumber: user.phoneNumber,
      firstName: user.firstName,
      lastName: user.lastName,
      email: user.email,
      role: user.role.name,
      department: user.department,
      designation: user.designation,
      primaryLocation: user.primaryLocation,
      employeeId: user.employeeId,
      isActive: user.isActive,
      manager: user.manager
        ? {
            id: user.manager.id,
            firstName: user.manager.firstName,
            lastName: user.manager.lastName,
          }
        : null,
      createdAt: user.createdAt,
    };
  }

  async signup(data: {
    phoneNumber: string;
    firstName: string;
    lastName: string;
    email?: string;
    password?: string;
    ipAddress?: string;
    userAgent?: string;
  }) {
    let cleanPhone = data.phoneNumber.trim().replace(/[^\d+]/g, '');
    if (!cleanPhone.startsWith('+')) {
      cleanPhone = `+91${cleanPhone.replace(/^0+/, '')}`;
    }
    let cleanEmail = data.email ? data.email.trim().toLowerCase() : undefined;
    if (cleanEmail === '') cleanEmail = undefined;

    const existingUser = await this.authRepository.findUserByIdentifier(cleanPhone);
    if (existingUser) {
      throw new AppError('Phone number already registered.', 400);
    }
    if (cleanEmail) {
      const existingEmail = await this.authRepository.findUserByIdentifier(cleanEmail);
      if (existingEmail) {
        throw new AppError('Email address already registered.', 400);
      }
    }

    const adminRole = await this.authRepository.findRoleByName('ADMIN');
    if (!adminRole) {
      throw new AppError('Admin role not found.', 500);
    }

    let hashedPassword = undefined;
    if (data.password) {
      hashedPassword = await bcrypt.hash(data.password, 10);
    }

    const newUser = await this.authRepository.createUser({
      phoneNumber: cleanPhone,
      firstName: data.firstName.trim(),
      lastName: data.lastName.trim(),
      email: cleanEmail,
      password: hashedPassword,
      roleId: adminRole.id,
    });

    await AuditService.logEvent({
      userId: newUser.id,
      action: 'SIGNUP_ADMIN',
      details: `New admin signed up with phone ${cleanPhone}`,
      ipAddress: data.ipAddress,
      userAgent: data.userAgent,
    });

    return {
      message: 'Registration successful',
      user: {
        id: newUser.id,
        phoneNumber: newUser.phoneNumber,
        firstName: newUser.firstName,
        lastName: newUser.lastName,
        email: newUser.email,
        role: newUser.role.name,
      },
    };
  }

  async loginWithPassword(data: {
    identifier: string;
    password?: string;
    deviceToken?: string;
    deviceInfo?: string;
    ipAddress?: string;
    userAgent?: string;
  }) {
    const user = await this.authRepository.findUserByIdentifier(data.identifier);
    if (!user) {
      throw new AppError('User not registered.', 404);
    }

    if (!user.isActive) {
      throw new AppError('This user account is inactive.', 403);
    }

    if (!user.password) {
      throw new AppError('Password has not been set for this user. Please use OTP login.', 400);
    }

    const isMatch = await bcrypt.compare(data.password || '', user.password);
    if (!isMatch) {
      throw new AppError('Invalid credentials.', 401);
    }

    const tokenPayload = {
      userId: user.id,
      phoneNumber: user.phoneNumber,
      role: user.role.name,
      businessId: '',
    };

    const accessToken = generateAccessToken(tokenPayload);
    const refreshToken = generateRefreshToken(tokenPayload);

    await this.authRepository.createDeviceSession({
      userId: user.id,
      refreshToken,
      deviceToken: data.deviceToken,
      deviceInfo: data.deviceInfo,
    });

    await AuditService.logEvent({
      userId: user.id,
      action: 'LOGIN_PASSWORD',
      details: `Logged in via password identifier: ${data.identifier}`,
      ipAddress: data.ipAddress,
      userAgent: data.userAgent,
    });

    return {
      user: {
        id: user.id,
        phoneNumber: user.phoneNumber,
        firstName: user.firstName,
        lastName: user.lastName,
        email: user.email,
        role: user.role.name,
        department: user.department,
        designation: user.designation,
        employeeId: user.employeeId,
      },
      accessToken,
      refreshToken,
    };
  }

  async changePassword(data: {
    userId: string;
    currentPassword?: string;
    newPassword?: string;
    ipAddress?: string;
    userAgent?: string;
  }) {
    const prisma = require('../../config/db').default;
    const user = await prisma.user.findUnique({
      where: { id: data.userId },
    });

    if (!user) {
      throw new AppError('User not found.', 404);
    }

    if (user.password && data.currentPassword) {
      const isMatch = await bcrypt.compare(data.currentPassword, user.password);
      if (!isMatch) {
        throw new AppError('Current password does not match.', 400);
      }
    }

    if (!data.newPassword) {
      throw new AppError('New password is required.', 400);
    }

    const hashedPassword = await bcrypt.hash(data.newPassword, 10);

    await prisma.user.update({
      where: { id: data.userId },
      data: { password: hashedPassword },
    });

    await AuditService.logEvent({
      userId: user.id,
      action: 'CHANGE_PASSWORD',
      details: 'Password updated successfully',
      ipAddress: data.ipAddress,
      userAgent: data.userAgent,
    });

    return { message: 'Password updated successfully' };
  }
}
