import { v2 as cloudinary } from 'cloudinary';
import { env } from '../config/env';
import { logger } from './logger';
import fs from 'fs';

// Configure Cloudinary only if credentials are provided
const isCloudinaryConfigured = !!(
  env.CLOUDINARY_CLOUD_NAME &&
  env.CLOUDINARY_API_KEY &&
  env.CLOUDINARY_API_SECRET
);

if (isCloudinaryConfigured) {
  cloudinary.config({
    cloud_name: env.CLOUDINARY_CLOUD_NAME,
    api_key: env.CLOUDINARY_API_KEY,
    api_secret: env.CLOUDINARY_API_SECRET,
  });
  logger.info('Cloudinary configured successfully.');
} else {
  logger.warn('Cloudinary credentials missing. Uploads will fall back to local disk storage.');
}

export interface UploadResult {
  url: string;
  source: 'local' | 'cloudinary';
}

export const uploadFile = async (
  filePath: string,
  fileName: string,
  requestHost: string,
  folder: string = 'track_me'
): Promise<UploadResult> => {
  try {
    if (isCloudinaryConfigured) {
      logger.info(`Uploading ${fileName} to Cloudinary folder ${folder}...`);
      const result = await cloudinary.uploader.upload(filePath, {
        folder: folder,
        resource_type: 'auto',
      });

      // Remove local temp file since it is now in the cloud
      try {
        fs.unlinkSync(filePath);
      } catch (err) {
        logger.error(`Failed to delete local temp file: ${filePath}`, err);
      }

      return {
        url: result.secure_url,
        source: 'cloudinary',
      };
    } else {
      // Fallback: Return local static URL
      const localUrl = `${requestHost}/uploads/${fileName}`;
      logger.info(`Cloudinary not configured. Serving local file: ${localUrl}`);
      return {
        url: localUrl,
        source: 'local',
      };
    }
  } catch (error) {
    logger.error('Error during file upload process:', error);
    // If Cloudinary upload failed, fall back to local URL as a safety mechanism
    const localUrl = `${requestHost}/uploads/${fileName}`;
    logger.warn(`Cloudinary upload failed, falling back to local file: ${localUrl}`);
    return {
      url: localUrl,
      source: 'local',
    };
  }
};
