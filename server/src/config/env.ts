import dotenv from 'dotenv';


dotenv.config();

const getDatabaseUrl = () => {
  let url = process.env.DATABASE_URL || '';
  url = url.replace(/^["']|["']$/g, '');
  
  if (url && (url.startsWith('postgresql://') || url.startsWith('postgres://'))) {
    return url;
  }
  if (process.env.RDS_HOSTNAME) {
    return `postgresql://${process.env.RDS_USERNAME}:${process.env.RDS_PASSWORD}@${process.env.RDS_HOSTNAME}:${process.env.RDS_PORT}/${process.env.RDS_DB_NAME}`;
  }
  if (process.env.DB_HOST) {
    return `postgresql://${process.env.DB_USER || 'postgres'}:${process.env.DB_PASSWORD || ''}@${process.env.DB_HOST}:${process.env.DB_PORT || 5432}/${process.env.DB_NAME || 'postgres'}`;
  }
  if (url) {
    return `postgresql://${url}`;
  }
  
  return 'postgresql://postgres:postgres@localhost:5432/track_me?schema=public';
};

const parsedDatabaseUrl = getDatabaseUrl();
process.env.DATABASE_URL = parsedDatabaseUrl;

const clean = (val: string | undefined, defaultVal: string) => {
  if (!val) return defaultVal;
  return val.replace(/^["']|["']$/g, '');
};

export const env = {
  PORT: clean(process.env.PORT, '3000'),
  NODE_ENV: clean(process.env.NODE_ENV, 'development'),
  DATABASE_URL: getDatabaseUrl(),
  JWT_ACCESS_SECRET: clean(process.env.JWT_ACCESS_SECRET, 'track_me_access_token_secret_key_change_me_in_production'),
  JWT_REFRESH_SECRET: clean(process.env.JWT_REFRESH_SECRET, 'track_me_refresh_token_secret_key_change_me_in_production'),
  JWT_ACCESS_EXPIRES_IN: clean(process.env.JWT_ACCESS_EXPIRES_IN, '15m'),
  JWT_REFRESH_EXPIRES_IN: clean(process.env.JWT_REFRESH_EXPIRES_IN, '7d'),
  TWILIO_ACCOUNT_SID: clean(process.env.TWILIO_ACCOUNT_SID, ''),
  TWILIO_AUTH_TOKEN: clean(process.env.TWILIO_AUTH_TOKEN, ''),
  TWILIO_PHONE_NUMBER: clean(process.env.TWILIO_PHONE_NUMBER, ''),
  TWILIO_MOCK: clean(process.env.TWILIO_MOCK, 'false') === 'true',
  CLOUDINARY_CLOUD_NAME: clean(process.env.CLOUDINARY_CLOUD_NAME, ''),
  CLOUDINARY_API_KEY: clean(process.env.CLOUDINARY_API_KEY, ''),
  CLOUDINARY_API_SECRET: clean(process.env.CLOUDINARY_API_SECRET, ''),
};
