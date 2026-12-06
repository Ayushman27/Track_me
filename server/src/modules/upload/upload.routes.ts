import { Router } from 'express';
import { UploadController } from './upload.controller';
import { authenticate } from '../../middleware/auth.middleware';
import { upload } from '../../middleware/upload.middleware';

const router = Router();
const controller = new UploadController();

/**
 * @openapi
 * /upload:
 *   post:
 *     summary: Upload a single image, video, or document file
 *     description: Uploads a file (image, video, PDF, DOC, or DOCX) to Cloudinary or falls back to local storage.
 *     tags: [Files / Uploads]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         multipart/form-data:
 *           schema:
 *             type: object
 *             required:
 *               - file
 *             properties:
 *               file:
 *                 type: string
 *                 format: binary
 *                 description: The file to upload (Max 50MB)
 *     responses:
 *       201:
 *         description: File uploaded successfully
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                   example: true
 *                 message:
 *                   type: string
 *                   example: "File uploaded successfully"
 *                 data:
 *                   type: object
 *                   properties:
 *                     url:
 *                       type: string
 *                       example: "http://localhost:3000/uploads/file-1718872089456.jpg"
 *                     fileName:
 *                       type: string
 *                       example: "selfie.jpg"
 *                     mimetype:
 *                       type: string
 *                       example: "image/jpeg"
 *                     size:
 *                       type: integer
 *                       example: 24567
 *                     storage:
 *                       type: string
 *                       example: "local"
 *       400:
 *         description: Bad Request (Invalid file type or no file uploaded)
 *       401:
 *         description: Unauthorized
 */
router.post('/', authenticate, upload.single('file'), controller.uploadSingle);

export default router;
