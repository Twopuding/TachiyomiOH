import { fileIo } from '@kit.CoreFileKit';

const IMAGE_EXTENSIONS: string[] = ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'];
const ARCHIVE_EXTENSIONS: string[] = ['zip', 'cbz', 'cb7'];
const EPUB_EXTENSIONS: string[] = ['epub'];

export class LocalMangaEntry {
  title: string = '';
  type: string = 'folder';
  path: string = '';
  coverPath: string = '';
  lastModified: number = 0;
}

export class LocalChapterEntry {
  name: string = '';
  path: string = '';
  type: string = 'folder';
  lastModified: number = 0;
}

export function createLocalMangaEntry(
  title: string,
  type: string,
  path: string,
  coverPath: string,
  lastModified: number
): LocalMangaEntry {
  const entry = new LocalMangaEntry();
  entry.title = title;
  entry.type = type;
  entry.path = path;
  entry.coverPath = coverPath;
  entry.lastModified = lastModified;
  return entry;
}

export function createLocalChapterEntry(
  name: string,
  path: string,
  type: string,
  lastModified: number
): LocalChapterEntry {
  const entry = new LocalChapterEntry();
  entry.name = name;
  entry.path = path;
  entry.type = type;
  entry.lastModified = lastModified;
  return entry;
}

export class LocalFileHelper {
  static isImageFile(name: string): boolean {
    const ext = LocalFileHelper.extension(name);
    return IMAGE_EXTENSIONS.indexOf(ext) >= 0;
  }

  static isArchiveFile(name: string): boolean {
    const ext = LocalFileHelper.extension(name);
    return ARCHIVE_EXTENSIONS.indexOf(ext) >= 0;
  }

  static isEpubFile(name: string): boolean {
    return EPUB_EXTENSIONS.indexOf(LocalFileHelper.extension(name)) >= 0;
  }

  static extension(name: string): string {
    const base = name.split('?')[0];
    const dot = base.lastIndexOf('.');
    if (dot < 0) {
      return '';
    }
    return base.substring(dot + 1).toLowerCase();
  }

  static toFileUri(path: string): string {
    if (path.startsWith('file://')) {
      return path;
    }
    return `file://${path}`;
  }

  static listDir(path: string): string[] {
    try {
      return fileIo.listFileSync(path);
    } catch (_err) {
      return [];
    }
  }

  static isDirectory(path: string): boolean {
    try {
      return fileIo.statSync(path).isDirectory();
    } catch (_err) {
      return false;
    }
  }

  static lastModified(path: string): number {
    try {
      return fileIo.statSync(path).mtime;
    } catch (_err) {
      return 0;
    }
  }

  static listImagesInDir(dir: string): string[] {
    const names = LocalFileHelper.listDir(dir);
    const images: string[] = [];
    for (let i = 0; i < names.length; i++) {
      const name = names[i];
      if (LocalFileHelper.isImageFile(name)) {
        images.push(`${dir}/${name}`);
      }
    }
    return LocalFileHelper.sortPaths(images);
  }

  static findCoverInDir(dir: string): string {
    const images = LocalFileHelper.listImagesInDir(dir);
    return images.length > 0 ? images[0] : '';
  }

  static sortPaths(paths: string[]): string[] {
    return paths.slice().sort((a: string, b: string) => {
      return LocalFileHelper.fileName(a).localeCompare(
        LocalFileHelper.fileName(b),
        undefined,
        { numeric: true, sensitivity: 'base' }
      );
    });
  }

  static sortNames(names: string[]): string[] {
    return names.slice().sort((a: string, b: string) =>
      a.localeCompare(b, undefined, { numeric: true, sensitivity: 'base' })
    );
  }

  static fileName(path: string): string {
    const slash = path.lastIndexOf('/');
    return slash >= 0 ? path.substring(slash + 1) : path;
  }

  static ensureDir(path: string): void {
    try {
      fileIo.mkdirSync(path, true);
    } catch (_err) {
      // May already exist
    }
  }

  static copyFile(src: string, dest: string): void {
    const parent = dest.substring(0, dest.lastIndexOf('/'));
    LocalFileHelper.ensureDir(parent);
    fileIo.copyFileSync(src, dest);
  }
}
