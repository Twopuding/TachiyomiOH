import { common } from '@kit.AbilityKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { fileIo as fs, fileUri } from '@kit.CoreFileKit';
import { systemShare } from '@kit.ShareKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { HttpClient } from '../network/HttpClient';

/**
 * Shares manga cover via HarmonyOS Share Kit (system share sheet).
 * @see TachiyomiSY MangaCoverScreenModel.shareCover
 */
export class CoverShareHelper {
  static async shareCoverUrl(context: common.UIAbilityContext, coverUrl: string, title: string): Promise<void> {
    if (coverUrl.length === 0) {
      throw new Error('无封面可分享');
    }
    const buffer = await HttpClient.getInstance().downloadArrayBuffer(coverUrl);
    const cacheDir = `${context.cacheDir}/share`;
    try {
      await fs.mkdir(cacheDir, true);
    } catch (_err) {
      // Directory may already exist
    }
    const safeName = title.replace(/[\\/:*?"<>|]/g, '_').substring(0, 48);
    const filePath = `${cacheDir}/${safeName || 'cover'}_${Date.now()}.jpg`;
    const file: fs.File = await fs.open(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
    try {
      await fs.write(file.fd, buffer);
    } finally {
      await fs.close(file);
    }

    const utdType = utd.getUniformDataTypeByFilenameExtension('.jpg', utd.UniformDataType.IMAGE);
    const shareData: systemShare.SharedData = new systemShare.SharedData({
      utd: utdType,
      uri: fileUri.getUriFromPath(filePath),
      title: title.length > 0 ? title : 'cover'
    });
    const controller: systemShare.ShareController = new systemShare.ShareController(shareData);
    await controller.show(context, {
      selectionMode: systemShare.SelectionMode.SINGLE,
      previewMode: systemShare.SharePreviewMode.DETAIL
    });
  }

  static formatShareError(err: Error | BusinessError | object): string {
    if (err instanceof Error) {
      return err.message;
    }
    const be = err as BusinessError;
    if (be.message !== undefined && be.message.length > 0) {
      return be.message;
    }
    return String(err);
  }
}
