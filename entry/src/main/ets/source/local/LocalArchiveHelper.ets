import { zlib } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { LocalFileHelper } from './LocalFileHelper';

const TAG = 'LocalArchiveHelper';

/**
 * Extracts CBZ/ZIP archives into app cache for page reading.
 */
export class LocalArchiveHelper {
  private static instance: LocalArchiveHelper | null = null;
  private cacheRoot: string = '';

  static getInstance(): LocalArchiveHelper {
    if (LocalArchiveHelper.instance === null) {
      LocalArchiveHelper.instance = new LocalArchiveHelper();
    }
    return LocalArchiveHelper.instance;
  }

  init(cacheRoot: string): void {
    this.cacheRoot = cacheRoot;
    LocalFileHelper.ensureDir(this.cacheRoot);
  }

  getExtractedDir(archivePath: string): string {
    const key = encodeURIComponent(archivePath);
    return `${this.cacheRoot}/${key}`;
  }

  async ensureExtracted(archivePath: string): Promise<string> {
    const outDir = this.getExtractedDir(archivePath);
    const marker = `${outDir}/.extracted`;
    if (!LocalArchiveHelper.pathExists(marker)) {
      await this.extractArchive(archivePath, outDir);
      LocalFileHelper.ensureDir(outDir);
      const flag = fileIo.openSync(marker, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
      fileIo.closeSync(flag);
    }
    return outDir;
  }

  async getPagePaths(archivePath: string): Promise<string[]> {
    const outDir = await this.ensureExtracted(archivePath);
    const images = LocalFileHelper.listImagesInDir(outDir);
    return images.map((p: string) => LocalFileHelper.toFileUri(p));
  }

  private async extractArchive(archivePath: string, outDir: string): Promise<void> {
    LocalFileHelper.ensureDir(outDir);
    const ext = LocalFileHelper.extension(archivePath);
    if (ext !== 'zip' && ext !== 'cbz' && ext !== 'cb7' && ext !== 'epub') {
      throw new Error(`不支持的压缩格式: ${ext}`);
    }
    const options: zlib.Options = {
      level: zlib.CompressLevel.COMPRESS_LEVEL_DEFAULT_COMPRESSION
    };
    await zlib.decompressFile(archivePath, outDir, options);
  }

  clearCache(): void {
    if (this.cacheRoot.length === 0) {
      return;
    }
    try {
      const entries = fileIo.listFileSync(this.cacheRoot);
      for (let i = 0; i < entries.length; i++) {
        const path = `${this.cacheRoot}/${entries[i]}`;
        try {
          fileIo.rmdirSync(path);
        } catch (_err) {
          try {
            fileIo.unlinkSync(path);
          } catch (_err2) {
            // Ignore
          }
        }
      }
    } catch (_err) {
      // Cache root may not exist
    }
  }

  private static pathExists(path: string): boolean {
    try {
      fileIo.statSync(path);
      return true;
    } catch (_err) {
      return false;
    }
  }
}
