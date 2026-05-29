import { Source, createSource } from '../../model/Source';
import { SourceIds } from '../SourceIds';
import { MangaCatalogItem, MangaCatalogPage, createCatalogItem } from '../MangaCatalogItem';
import { MangaSource } from '../MangaSource';
import { SourceChapter } from '../SourceChapter';
import { LocalSourceRepository } from '../../repository/LocalSourceRepository';
import { LocalMangaScanner } from './LocalMangaScanner';
import { LocalUrl } from './LocalUrl';
import { LocalFileHelper } from './LocalFileHelper';
import { LocalArchiveHelper } from './LocalArchiveHelper';
import { LocalEpubHelper } from './LocalEpubHelper';

/**
 * Built-in local manga source: folder library + CBZ/ZIP archives.
 */
export class LocalMangaSource implements MangaSource {
  private readonly descriptor: Source = createSource(
    SourceIds.LOCAL,
    SourceIds.LOCAL_NAME,
    SourceIds.LOCAL_LANG,
    SourceIds.LOCAL_VERSION,
    0,
    true,
    true,
    true,
    '',
    'tachiyomi.source.local',
    false,
    false,
    'other'
  );

  getDescriptor(): Source {
    return this.descriptor;
  }

  isAvailable(): boolean {
    return LocalSourceRepository.getInstance().isRootConfigured();
  }

  async fetchPopular(page: number): Promise<MangaCatalogPage> {
    return await this.fetchPage(page, false, '');
  }

  async fetchLatest(page: number): Promise<MangaCatalogPage> {
    return await this.fetchPage(page, true, '');
  }

  async search(query: string, page: number): Promise<MangaCatalogPage> {
    return await this.fetchPage(page, false, query);
  }

  private async fetchPage(page: number, latest: boolean, query: string): Promise<MangaCatalogPage> {
    if (!this.isAvailable()) {
      throw new Error('请先配置本地漫画目录');
    }
    const all = await LocalMangaScanner.scanAll();
    const result = LocalMangaScanner.page(all, page, latest, query);
    const items: MangaCatalogItem[] = [];
    for (let i = 0; i < result.slice.length; i++) {
      const entry = result.slice[i];
      const cover = entry.coverPath.length > 0 ? LocalFileHelper.toFileUri(entry.coverPath) : '';
      items.push(createCatalogItem(
        entry.title,
        '本地',
        cover,
        LocalUrl.manga(entry.title),
        SourceIds.LOCAL,
        SourceIds.LOCAL_NAME,
        entry.type === 'cbz' ? 'CBZ 压缩包' : entry.type === 'epub' ? 'EPUB 电子书' : '文件夹'
      ));
    }
    const pageResult = new MangaCatalogPage();
    pageResult.items = items;
    pageResult.hasNextPage = result.hasNext;
    return pageResult;
  }

  async fetchMangaDetails(comicUrl: string): Promise<MangaCatalogItem> {
    const title = LocalUrl.parseManga(comicUrl);
    if (title === null) {
      throw new Error('无效的本地漫画 URL');
    }
    const entry = LocalMangaScanner.resolveMangaPath(title);
    if (entry === null) {
      throw new Error('本地漫画不存在');
    }
    const cover = entry.coverPath.length > 0 ? LocalFileHelper.toFileUri(entry.coverPath) : '';
    return createCatalogItem(
      entry.title,
      '本地',
      cover,
      LocalUrl.manga(entry.title),
      SourceIds.LOCAL,
      SourceIds.LOCAL_NAME,
      entry.type === 'cbz' ? `压缩包：${LocalFileHelper.fileName(entry.path)}`
        : entry.type === 'epub' ? `EPUB：${LocalFileHelper.fileName(entry.path)}`
        : entry.path
    );
  }

  async fetchChapterList(comicUrl: string): Promise<SourceChapter[]> {
    const title = LocalUrl.parseManga(comicUrl);
    if (title === null) {
      throw new Error('无效的本地漫画 URL');
    }
    const entry = LocalMangaScanner.resolveMangaPath(title);
    if (entry === null) {
      throw new Error('本地漫画不存在');
    }
    const chapters = LocalMangaScanner.listChapters(entry);
    const list: SourceChapter[] = [];
    for (let i = 0; i < chapters.length; i++) {
      const ch = chapters[i];
      const sc = new SourceChapter();
      sc.name = ch.name;
      sc.url = LocalUrl.chapter(title, ch.name);
      sc.scanlator = '本地';
      sc.dateUpload = ch.lastModified;
      sc.chapterNumber = i + 1;
      sc.sourceOrder = i;
      list.push(sc);
    }
    return list;
  }

  async fetchPageList(chapterUrl: string): Promise<string[]> {
    const parsed = LocalUrl.parseChapter(chapterUrl);
    if (parsed === null) {
      throw new Error('无效的本地章节 URL');
    }
    const manga = LocalMangaScanner.resolveMangaPath(parsed.mangaTitle);
    if (manga === null) {
      throw new Error('本地漫画不存在');
    }
    const chapters = LocalMangaScanner.listChapters(manga);
    let target = chapters[0];
    for (let i = 0; i < chapters.length; i++) {
      if (chapters[i].name === parsed.chapterName) {
        target = chapters[i];
        break;
      }
    }
    if (target === undefined) {
      throw new Error('章节不存在');
    }
    if (target.type === 'cbz') {
      return await LocalArchiveHelper.getInstance().getPagePaths(target.path);
    }
    if (target.type === 'epub') {
      return await LocalEpubHelper.getInstance().getPagePaths(target.path);
    }
    const images = LocalFileHelper.listImagesInDir(target.path);
    return images.map((p: string) => LocalFileHelper.toFileUri(p));
  }
}
