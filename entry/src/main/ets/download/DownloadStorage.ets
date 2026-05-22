import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';

const DOWNLOAD_ROOT = 'downloads';

/**
 * Manages on-disk layout for downloaded chapter pages under app filesDir.
 */
export class DownloadStorage {
  private static instance: DownloadStorage | null = null;
  private rootDir: string = '';

  static getInstance(): DownloadStorage {
    if (DownloadStorage.instance === null) {
      DownloadStorage.instance = new DownloadStorage();
    }
    return DownloadStorage.instance;
  }

  init(context: common.Context): void {
    this.rootDir = `${context.filesDir}/${DOWNLOAD_ROOT}`;
    this.ensureDir(this.rootDir);
  }

  getRootDir(): string {
    return this.rootDir;
  }

  getChapterDir(mangaId: number, chapterId: number): string {
    return `${this.rootDir}/manga_${mangaId}/chapter_${chapterId}`;
  }

  getPagePath(mangaId: number, chapterId: number, pageIndex: number, extension: string): string {
    const ext = extension.startsWith('.') ? extension.substring(1) : extension;
    const padded = pageIndex.toString().padStart(4, '0');
    return `${this.getChapterDir(mangaId, chapterId)}/${padded}.${ext}`;
  }

  toFileUri(path: string): string {
    if (path.startsWith('file://')) {
      return path;
    }
    return `file://${path}`;
  }

  guessExtension(url: string): string {
    const base = url.split('?')[0];
    const dot = base.lastIndexOf('.');
    if (dot >= 0) {
      const ext = base.substring(dot + 1).toLowerCase();
      if (ext === 'jpeg' || ext === 'jpg' || ext === 'png' || ext === 'webp' || ext === 'gif') {
        return ext === 'jpeg' ? 'jpg' : ext;
      }
    }
    return 'jpg';
  }

  ensureDir(path: string): void {
    try {
      fileIo.mkdirSync(path, true);
    } catch (_err) {
      // Directory may already exist
    }
  }

  writeFile(path: string, data: ArrayBuffer): void {
    const parent = path.substring(0, path.lastIndexOf('/'));
    this.ensureDir(parent);
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    fileIo.writeSync(file.fd, data);
    fileIo.closeSync(file);
  }

  listPageFiles(chapterDir: string): string[] {
    try {
      const names = fileIo.listFileSync(chapterDir);
      return names
        .filter((name: string) => /\.(jpg|jpeg|png|webp|gif)$/i.test(name))
        .sort()
        .map((name: string) => `${chapterDir}/${name}`);
    } catch (_err) {
      return [];
    }
  }

  deleteChapterDir(mangaId: number, chapterId: number): void {
    const dir = this.getChapterDir(mangaId, chapterId);
    const files = this.listPageFiles(dir);
    for (let i = 0; i < files.length; i++) {
      try {
        fileIo.unlinkSync(files[i]);
      } catch (_err) {
        // Ignore
      }
    }
    try {
      fileIo.rmdirSync(dir);
    } catch (_err) {
      // Ignore missing directory
    }
    const mangaDir = `${this.rootDir}/manga_${mangaId}`;
    try {
      const remaining = fileIo.listFileSync(mangaDir);
      if (remaining.length === 0) {
        fileIo.rmdirSync(mangaDir);
      }
    } catch (_err) {
      // Ignore
    }
  }

  getChapterSizeBytes(mangaId: number, chapterId: number): number {
    const dir = this.getChapterDir(mangaId, chapterId);
    const files = this.listPageFiles(dir);
    let total = 0;
    for (let i = 0; i < files.length; i++) {
      try {
        const stat = fileIo.statSync(files[i]);
        total += stat.size;
      } catch (_err) {
        // Skip unreadable file
      }
    }
    return total;
  }
}
