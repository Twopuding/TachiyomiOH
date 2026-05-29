import { createSource, Source } from '../../model/Source';
import { SourceIds } from '../SourceIds';
import { MangaCatalogItem, MangaCatalogPage, createCatalogItem } from '../MangaCatalogItem';
import { MangaSource } from '../MangaSource';
import { SourceChapter, createSourceChapter } from '../SourceChapter';
import { BaoziApi, BaoziMangaSummary } from './BaoziApi';

const SOURCE_NAME = '包子漫画+';
const PKG = 'eu.kanade.tachiyomi.extension.zh.baozimanhuaplus';

/**
 * Built-in 包子漫画+ (baozimh mirrors).
 * @see keiyoushi/extensions-source src/zh/baozimanhua/.../Baozi.kt
 */
export class BaoziSource implements MangaSource {
  private readonly api = new BaoziApi();

  getDescriptor(): Source {
    return createSource(
      SourceIds.BAOZI,
      SOURCE_NAME,
      'zh',
      1,
      0,
      true,
      true,
      true,
      this.api.getBaseUrl(),
      PKG,
      false,
      false,
      'chinese'
    );
  }

  isAvailable(): boolean {
    return true;
  }

  async fetchPopular(page: number): Promise<MangaCatalogPage> {
    const result = await this.api.fetchPopular(page);
    return this.mapPage(result.items, result.hasNext);
  }

  async fetchLatest(page: number): Promise<MangaCatalogPage> {
    const result = await this.api.fetchLatest(page);
    return this.mapPage(result.items, result.hasNext);
  }

  async search(query: string, page: number): Promise<MangaCatalogPage> {
    const result = await this.api.search(query, page);
    return this.mapPage(result.items, result.hasNext);
  }

  async fetchMangaDetails(comicUrl: string): Promise<MangaCatalogItem> {
    const details = await this.api.fetchMangaDetails(comicUrl);
    const descriptor = this.getDescriptor();
    const path = comicUrl.startsWith('/') ? comicUrl : details.url;
    const item = createCatalogItem(
      details.title,
      details.author,
      details.thumbnailUrl,
      path,
      descriptor.id,
      descriptor.name
    );
    item.description = details.description;
    return item;
  }

  async fetchChapterList(comicUrl: string): Promise<SourceChapter[]> {
    const rows = await this.api.fetchChapters(comicUrl);
    const chapters: SourceChapter[] = [];
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i];
      chapters.push(createSourceChapter(
        row.name,
        row.url,
        row.dateUpload > 0 ? row.dateUpload : Date.now(),
        i + 1,
        i
      ));
    }
    return chapters;
  }

  async fetchPageList(chapterUrl: string): Promise<string[]> {
    return await this.api.fetchPageUrls(chapterUrl, true);
  }

  private mapPage(items: BaoziMangaSummary[], hasNext: boolean): MangaCatalogPage {
    const pageResult = new MangaCatalogPage();
    const descriptor = this.getDescriptor();
    for (let i = 0; i < items.length; i++) {
      pageResult.items.push(this.summaryToCatalog(items[i], descriptor.id, descriptor.name, items[i].url));
    }
    pageResult.hasNextPage = hasNext;
    return pageResult;
  }

  private summaryToCatalog(
    item: BaoziMangaSummary,
    sourceId: number,
    sourceName: string,
    comicUrl: string
  ): MangaCatalogItem {
    const path = comicUrl.startsWith('/') ? comicUrl : item.url;
    return createCatalogItem(
      item.title,
      '',
      item.thumbnailUrl,
      path,
      sourceId,
      sourceName
    );
  }
}
