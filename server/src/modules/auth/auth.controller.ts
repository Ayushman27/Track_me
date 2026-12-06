import { Request, Response, NextFunction } from 'express';
import { AuthService } from './auth.service';
import { sendResponse } from '../../utils/response';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';

export class AuthController {
  private authService = new AuthService();

  sendOtp = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { phoneNumber } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.sendOtp(phoneNumber, ipAddress, userAgent);
      sendResponse(res, 200, true, result.message);
    } catch (error) {
      next(error);
    }
  };

  verifyOtp = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { phoneNumber, code, deviceToken, deviceInfo } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.verifyOtp({
        phoneNumber,
        code,
        deviceToken,
        deviceInfo,
        ipAddress,
        userAgent,
      });

      sendResponse(res, 200, true, 'OTP verified successfully', result);
    } catch (error) {
      next(error);
    }
  };

  refreshToken = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { refreshToken } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.refreshAccessToken({
        refreshToken,
        ipAddress,
        userAgent,
      });

      sendResponse(res, 200, true, 'Token refreshed successfully', result);
    } catch (error) {
      next(error);
    }
  };

  logout = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { refreshToken } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.logout(refreshToken, ipAddress, userAgent);
      sendResponse(res, 200, true, result.message);
    } catch (error) {
      next(error);
    }
  };

  getProfile = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const userId = req.user!.userId;
      const profile = await this.authService.getProfile(userId);
      sendResponse(res, 200, true, 'Profile retrieved successfully', profile);
    } catch (error) {
      next(error);
    }
  };

  signup = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { phoneNumber, firstName, lastName, email, password } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.signup({
        phoneNumber,
        firstName,
        lastName,
        email,
        password,
        ipAddress,
        userAgent,
      });
      sendResponse(res, 201, true, result.message, result.user);
    } catch (error) {
      next(error);
    }
  };

  loginWithPassword = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { identifier, password, deviceToken, deviceInfo } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.loginWithPassword({
        identifier,
        password,
        deviceToken,
        deviceInfo,
        ipAddress,
        userAgent,
      });

      sendResponse(res, 200, true, 'Logged in successfully', result);
    } catch (error) {
      next(error);
    }
  };

  changePassword = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const userId = req.user!.userId;
      const { currentPassword, newPassword } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.changePassword({
        userId,
        currentPassword,
        newPassword,
        ipAddress,
        userAgent,
      });

      sendResponse(res, 200, true, result.message);
    } catch (error) {
      next(error);
    }
  };

  loginWithOtp = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { mobileNumber } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.requestLoginOtp(mobileNumber, ipAddress, userAgent);
      sendResponse(res, 200, true, result.message);
    } catch (error) {
      next(error);
    }
  };

  verifyLoginOtp = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { mobileNumber, otp, deviceToken, deviceInfo } = req.body;
      const ipAddress = req.ip || req.socket.remoteAddress;
      const userAgent = req.headers['user-agent'];

      const result = await this.authService.verifyLoginOtp({
        mobileNumber,
        otp,
        deviceToken,
        deviceInfo,
        ipAddress,
        userAgent,
      });

      sendResponse(res, 200, true, 'Logged in successfully', result);
    } catch (error) {
      next(error);
    }
  };
}
