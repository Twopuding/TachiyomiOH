import {
  LocalFileHelper,
  LocalChapterEntry,
  LocalMangaEntry,
  createLocalChapterEntry,
  createLocalMangaEntry
} from './LocalFileHelper';
import { LocalSourceRepository } from '../../repository/LocalSourceRepository';

const PAGE_SIZE = 24;

export class LocalMangaPageResult {
  slice: LocalMangaEntry[] = [];
  hasNext: boolean = false;

  constructor(slice: LocalMangaEntry[], hasNext: boolean) {
    this.slice = slice;
    this.hasNext = hasNext;
  }
}

export class LocalMangaScanner {
  private static cache: LocalMangaEntry[] | null = null;
  private static cacheRoot: string = '';

  static invalidate(): void {
    LocalMangaScanner.cache = null;
    LocalMangaScanner.cacheRoot = '';
  }

  static async scanAll(): Promise<LocalMangaEntry[]> {
    const root = LocalSourceRepository.getInstance().getRootPath();
    if (LocalMangaScanner.cache !== null && LocalMangaScanner.cacheRoot === root) {
      return LocalMangaScanner.cache;
    }
    const entries: LocalMangaEntry[] = [];
    const names = LocalFileHelper.sortNames(LocalFileHelper.listDir(root));
    for (let i = 0; i < names.length; i++) {
      const name = names[i];
      if (name.startsWith('.')) {
        continue;
      }
      const fullPath = `${root}/${name}`;
      if (LocalFileHelper.isDirectory(fullPath)) {
        const cover = LocalFileHelper.findCoverInDir(fullPath);
        entries.push(createLocalMangaEntry(
          name,
          'folder',
          fullPath,
          cover,
          LocalFileHelper.lastModified(fullPath)
        ));
      } else if (LocalFileHelper.isArchiveFile(name)) {
        entries.push(createLocalMangaEntry(
          name.replace(/\.[^.]+$/, ''),
          'cbz',
          fullPath,
          '',
          LocalFileHelper.lastModified(fullPath)
        ));
      } else if (LocalFileHelper.isEpubFile(name)) {
        entries.push(createLocalMangaEntry(
          name.replace(/\.[^.]+$/, ''),
          'epub',
          fullPath,
          '',
          LocalFileHelper.lastModified(fullPath)
        ));
      }
    }
    LocalMangaScanner.cache = entries;
    LocalMangaScanner.cacheRoot = root;
    return entries;
  }

  static page(
    entries: LocalMangaEntry[],
    page: number,
    sortLatest: boolean = false,
    query: string = ''
  ): LocalMangaPageResult {
    let filtered = entries;
    if (query.trim().length > 0) {
      const q = query.toLowerCase();
      filtered = entries.filter((e: LocalMangaEntry) => e.title.toLowerCase().includes(q));
    }
    if (sortLatest) {
      filtered = filtered.slice().sort((a: LocalMangaEntry, b: LocalMangaEntry) => b.lastModified - a.lastModified);
    } else {
      filtered = filtered.slice().sort((a: LocalMangaEntry, b: LocalMangaEntry) =>
        a.title.localeCompare(b.title, undefined, { numeric: true, sensitivity: 'base' })
      );
    }
    const start = (page - 1) * PAGE_SIZE;
    const slice = filtered.slice(start, start + PAGE_SIZE);
    return new LocalMangaPageResult(slice, start + PAGE_SIZE < filtered.length);
  }

  static resolveMangaPath(title: string): LocalMangaEntry | null {
    const root = LocalSourceRepository.getInstance().getRootPath();
    const folderPath = `${root}/${title}`;
    if (LocalFileHelper.isDirectory(folderPath)) {
      return createLocalMangaEntry(
        title,
        'folder',
        folderPath,
        LocalFileHelper.findCoverInDir(folderPath),
        LocalFileHelper.lastModified(folderPath)
      );
    }
    const names = LocalFileHelper.listDir(root);
    for (let i = 0; i < names.length; i++) {
      const name = names[i];
      const base = name.replace(/\.[^.]+$/, '');
      if (base !== title) {
        continue;
      }
      const fullPath = `${root}/${name}`;
      if (LocalFileHelper.isArchiveFile(name)) {
        return createLocalMangaEntry(
          title,
          'cbz',
          fullPath,
          '',
          LocalFileHelper.lastModified(fullPath)
        );
      }
      if (LocalFileHelper.isEpubFile(name)) {
        return createLocalMangaEntry(
          title,
          'epub',
          fullPath,
          '',
          LocalFileHelper.lastModified(fullPath)
        );
      }
    }
    return null;
  }

  static listChapters(manga: LocalMangaEntry): LocalChapterEntry[] {
    if (manga.type === 'cbz') {
      return [createLocalChapterEntry('单卷', manga.path, 'cbz', manga.lastModified)];
    }
    if (manga.type === 'epub') {
      return [createLocalChapterEntry('单卷', manga.path, 'epub', manga.lastModified)];
    }
    const chapters: LocalChapterEntry[] = [];
    const names = LocalFileHelper.sortNames(LocalFileHelper.listDir(manga.path));
    const rootImages = LocalFileHelper.listImagesInDir(manga.path);
    if (rootImages.length > 0) {
      chapters.push(createLocalChapterEntry('单章节', manga.path, 'folder', manga.lastModified));
    }
    for (let i = 0; i < names.length; i++) {
      const name = names[i];
      if (name.startsWith('.')) {
        continue;
      }
      const sub = `${manga.path}/${name}`;
      if (LocalFileHelper.isEpubFile(name)) {
        chapters.push(createLocalChapterEntry(
          name.replace(/\.[^.]+$/, ''),
          sub,
          'epub',
          LocalFileHelper.lastModified(sub)
        ));
        continue;
      }
      if (!LocalFileHelper.isDirectory(sub)) {
        continue;
      }
      const imgs = LocalFileHelper.listImagesInDir(sub);
      if (imgs.length > 0) {
        chapters.push(createLocalChapterEntry(
          name,
          sub,
          'folder',
          LocalFileHelper.lastModified(sub)
        ));
      }
    }
    return chapters.sort((a: LocalChapterEntry, b: LocalChapterEntry) =>
      a.name.localeCompare(b.name, undefined, { numeric: true, sensitivity: 'base' })
    );
  }
}
