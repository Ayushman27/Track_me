import { Router } from 'express';
import { AuthController } from './auth.controller';
import { authenticate } from '../../middleware/auth.middleware';
import { validateRequest } from '../../middleware/validate.middleware';
import { sendOtpSchema, verifyOtpSchema, refreshTokenSchema, logoutSchema, signupSchema, loginPasswordSchema, changePasswordSchema, loginWithOtpSchema, verifyLoginOtpSchema } from './auth.validator';

const router = Router();
const controller = new AuthController();

/**
 * @openapi
 * /auth/signup:
 *   post:
 *     summary: Register a new user
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - phoneNumber
 *               - firstName
 *               - lastName
 *               - password
 *             properties:
 *               phoneNumber:
 *                 type: string
 *                 example: "+3333333333"
 *               firstName:
 *                 type: string
 *                 example: "John"
 *               lastName:
 *                 type: string
 *                 example: "Smith"
 *               email:
 *                 type: string
 *                 example: "john.smith@example.com"
 *               password:
 *                 type: string
 *                 example: "password123"
 *     responses:
 *       201:
 *         description: User registered successfully
 *       400:
 *         description: Validation error or User already registered
 */
router.post('/signup', validateRequest(signupSchema), controller.signup);

/**
 * @openapi
 * /auth/login-password:
 *   post:
 *     summary: Login using password and email or phone number
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - identifier
 *               - password
 *             properties:
 *               identifier:
 *                 type: string
 *                 example: "admin@trackme.com"
 *               password:
 *                 type: string
 *                 example: "password123"
 *               deviceToken:
 *                 type: string
 *               deviceInfo:
 *                 type: string
 *     responses:
 *       200:
 *         description: Logged in successfully
 *       401:
 *         description: Invalid credentials
 */
router.post('/login-password', validateRequest(loginPasswordSchema), controller.loginWithPassword);

/**
 * @openapi
 * /auth/send-otp:
 *   post:
 *     summary: Request login OTP
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - phoneNumber
 *             properties:
 *               phoneNumber:
 *                 type: string
 *                 example: "+1111111111"
 *     responses:
 *       200:
 *         description: OTP sent successfully
 *       404:
 *         description: User not registered
 */
router.post('/send-otp', validateRequest(sendOtpSchema), controller.sendOtp);

/**
 * @openapi
 * /auth/verify-otp:
 *   post:
 *     summary: Verify login OTP and get JWT tokens
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - phoneNumber
 *               - code
 *             properties:
 *               phoneNumber:
 *                 type: string
 *                 example: "+1111111111"
 *               code:
 *                 type: string
 *                 example: "123456"
 *               deviceToken:
 *                 type: string
 *               deviceInfo:
 *                 type: string
 *     responses:
 *       200:
 *         description: OTP verified successfully
 *       400:
 *         description: Invalid or expired OTP
 */
router.post('/verify-otp', validateRequest(verifyOtpSchema), controller.verifyOtp);

/**
 * @openapi
 * /auth/refresh-token:
 *   post:
 *     summary: Refresh Access Token using Refresh Token
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - refreshToken
 *             properties:
 *               refreshToken:
 *                 type: string
 *     responses:
 *       200:
 *         description: Token refreshed successfully
 *       401:
 *         description: Invalid or expired refresh token
 */
router.post('/refresh-token', validateRequest(refreshTokenSchema), controller.refreshToken);

/**
 * @openapi
 * /auth/logout:
 *   post:
 *     summary: Revoke device session / Log out
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - refreshToken
 *             properties:
 *               refreshToken:
 *                 type: string
 *     responses:
 *       200:
 *         description: Logged out successfully
 */
router.post('/logout', validateRequest(logoutSchema), controller.logout);

/**
 * @openapi
 * /auth/profile:
 *   get:
 *     summary: Get profile of authenticated user
 *     tags: [Authentication]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Profile retrieved successfully
 *       401:
 *         description: Unauthorized
 */
router.get('/profile', authenticate, controller.getProfile);

/**
 * @openapi
 * /auth/change-password:
 *   post:
 *     summary: Change user password
 *     tags: [Authentication]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - currentPassword
 *               - newPassword
 *             properties:
 *               currentPassword:
 *                 type: string
 *               newPassword:
 *                 type: string
 *     responses:
 *       200:
 *         description: Password changed successfully
 *       400:
 *         description: Validation error or incorrect current password
 *       401:
 *         description: Unauthorized
 */
router.post('/change-password', authenticate, validateRequest(changePasswordSchema), controller.changePassword);

/**
 * @openapi
 * /auth/login-with-otp:
 *   post:
 *     summary: Request login OTP sent to employee office email
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - mobileNumber
 *             properties:
 *               mobileNumber:
 *                 type: string
 *                 example: "9876543210"
 *     responses:
 *       200:
 *         description: OTP sent to office email successfully
 *       404:
 *         description: Employee not found
 *       429:
 *         description: Rate limit exceeded (wait 60 seconds)
 */
router.post('/login-with-otp', validateRequest(loginWithOtpSchema), controller.loginWithOtp);

/**
 * @openapi
 * /auth/verify-login-otp:
 *   post:
 *     summary: Verify email login OTP and issue JWT tokens
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - mobileNumber
 *               - otp
 *             properties:
 *               mobileNumber:
 *                 type: string
 *                 example: "9876543210"
 *               otp:
 *                 type: string
 *                 example: "123456"
 *               deviceToken:
 *                 type: string
 *               deviceInfo:
 *                 type: string
 *     responses:
 *       200:
 *         description: Logged in successfully
 *       400:
 *         description: Invalid or expired OTP code
 *       404:
 *         description: Employee not found
 */
router.post('/verify-login-otp', validateRequest(verifyLoginOtpSchema), controller.verifyLoginOtp);

export default router;

