import { Injectable } from '@nestjs/common';
import { Request } from 'express';
import { validateImageUpload } from '../../common/utils/file-upload.util';
import { shrinkImage } from '../../common/utils/shrink-image';
import { StorageFolder, StorageService } from '../storage/storage.service';

@Injectable()
export class UploadService {
  constructor(private storage: StorageService) {}

  /** Infer storage folder from admin page Referer without changing the upload API. */
  private inferFolder(req?: Request): StorageFolder {
    const referer = req?.headers?.referer ?? '';
    if (referer.includes('/admin/banners')) return 'banners';
    if (referer.includes('/admin/restaurants')) return 'restaurants';
    return 'products';
  }

  async saveFile(
    file: Express.Multer.File,
    req?: Request,
  ): Promise<{ url: string; key: string; filename: string }> {
    validateImageUpload(file);
    const folder = this.inferFolder(req);
    const shrunk = await shrinkImage(file.buffer, 1280);
    const thumb = await shrinkImage(file.buffer, 640);
    const result = await this.storage.upload(shrunk, 'image/webp', folder);
    const thumbKey = result.key.replace(/\.webp$/, '-w640.webp');
    await this.storage.uploadWithKey(thumb, 'image/webp', thumbKey);
    return { url: result.url, key: result.key, filename: result.key };
  }
}
