import twilio from 'twilio';
import { env } from './env';
import { logger } from '../utils/logger';

let twilioClient: twilio.Twilio | null = null;

if (!env.TWILIO_MOCK && env.TWILIO_ACCOUNT_SID && env.TWILIO_AUTH_TOKEN) {
  try {
    twilioClient = twilio(env.TWILIO_ACCOUNT_SID, env.TWILIO_AUTH_TOKEN);
  } catch (error) {
    logger.error('Failed to initialize Twilio client:', error);
  }
}

export const sendSMS = async (to: string, message: string): Promise<boolean> => {
  if (env.TWILIO_MOCK || !twilioClient) {
    logger.info(`[MOCK SMS] To: ${to} | Message: ${message}`);
    return true;
  }

  try {
    await twilioClient.messages.create({
      body: message,
      from: env.TWILIO_PHONE_NUMBER,
      to,
    });
    return true;
  } catch (error) {
    logger.error(`Failed to send SMS to ${to}:`, error);
    return false;
  }
};
