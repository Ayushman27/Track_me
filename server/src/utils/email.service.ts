import nodemailer from 'nodemailer';
import { logger } from './logger';

export class EmailService {
  private static getTransporter() {
    const host = process.env.EMAIL_HOST || 'smtp-relay.brevo.com';
    const port = Number(process.env.EMAIL_PORT) || 587;
    const user = process.env.EMAIL_USER || 'b38b94001@smtp-brevo.com';
    const rawPass = process.env.EMAIL_APP_PASSWORD || '';
    const pass = rawPass.replace(/\s+/g, '');

    return nodemailer.createTransport({
      host,
      port,
      secure: port === 465, // true for 465, false for other ports
      auth: {
        user,
        pass,
      },
    });
  }

  /**
   * Sends Login OTP to employee office email
   */
  static async sendLoginOtp(toEmail: string, otp: string): Promise<void> {
    const subject = 'HTrack Login OTP';
    const textBody = `Hello,

Your HTrack login OTP is:

${otp}

This OTP is valid for 5 minutes.

If you did not request this login, please ignore this email.

Regards,
HTrack Team`;

    const htmlBody = `
      <div style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
        <h2 style="color: #2563EB;">HTrack Login OTP</h2>
        <p>Hello,</p>
        <p>Your HTrack login OTP is:</p>
        <div style="background: #F3F4F6; padding: 16px; border-radius: 8px; font-size: 24px; font-weight: bold; letter-spacing: 4px; display: inline-block; color: #111827;">
          ${otp}
        </div>
        <p>This OTP is valid for 5 minutes.</p>
        <p style="color: #6B7280; font-size: 13px;">If you did not request this login, please ignore this email.</p>
        <br/>
        <p>Regards,<br/><strong>HTrack Team</strong></p>
      </div>
    `;

    try {
      const transporter = this.getTransporter();
      const senderEmail = process.env.EMAIL_USER || 'noreply@htrack.com';
      const info = await transporter.sendMail({
        from: `"HTrack Security" <${senderEmail}>`,
        to: toEmail,
        subject,
        text: textBody,
        html: htmlBody,
      });

      logger.info(`Login OTP email sent successfully to ${toEmail} (messageId: ${info.messageId})`);
    } catch (error) {
      logger.error(`Failed to send Login OTP email to ${toEmail}: ${error}`);
      throw new Error('Failed to send OTP email. Please try again later.');
    }
  }
}
