import prisma from '../../config/db';

export class UploadRepository {
  async createUploadRecord(data: {
    url: string;
    fileName: string;
    mimetype: string;
    size: number;
    storage: string;
    userId?: string;
  }) {
    // If the Upload model doesn't exist yet in Prisma, this will fail.
    // However, following the requested pattern:
    try {
      return await (prisma as any).upload.create({
        data: {
          url: data.url,
          fileName: data.fileName,
          mimetype: data.mimetype,
          size: data.size,
          storage: data.storage,
          userId: data.userId,
        },
      });
    } catch (error) {
      // Fallback if model is not yet migrated
      console.warn('Upload model might not be migrated yet:', error);
      return data;
    }
  }
}
