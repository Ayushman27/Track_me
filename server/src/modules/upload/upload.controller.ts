import { Response, NextFunction } from 'express';
import { UploadService } from './upload.service';
import { sendResponse } from '../../utils/response';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';

export class UploadController {
  private uploadService = new UploadService();

  uploadSingle = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const requestHost = `${req.protocol}://${req.get('host')}`;
      const userId = req.user?.userId;

      const result = await this.uploadService.handleSingleUpload(
        req.file as Express.Multer.File,
        requestHost,
        userId
      );

      sendResponse(res, 201, true, 'File uploaded successfully', result);
    } catch (error) {
      next(error);
    }
  };
}
