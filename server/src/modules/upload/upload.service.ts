import { uploadFile } from '../../utils/cloudinary';
import { AppError } from '../../utils/AppError';
import { UploadRepository } from './upload.repository';

export class UploadService {
  private uploadRepository = new UploadRepository();

  async handleSingleUpload(
    file: Express.Multer.File,
    requestHost: string,
    userId?: string,
    folder: string = 'track_me'
  ) {
    if (!file) {
      throw new AppError('No file uploaded or file format is invalid.', 400);
    }

    const result = await uploadFile(
      file.path,
      file.filename,
      requestHost,
      folder
    );

    const uploadData = {
      url: result.url,
      fileName: file.originalname,
      mimetype: file.mimetype,
      size: file.size,
      storage: result.source,
      userId: userId,
    };

    await this.uploadRepository.createUploadRecord(uploadData);

    return uploadData;
  }
}
