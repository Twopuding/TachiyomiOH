import { createSource, Source } from '../../model/Source';
import { SourceIds } from '../SourceIds';
import { MangaCatalogItem, MangaCatalogPage, createCatalogItem } from '../MangaCatalogItem';
import { MangaSource } from '../MangaSource';
import { SourceChapter, createSourceChapter } from '../SourceChapter';
import { VomicApi } from './VomicApi';
import { VomicChapterDto, VomicMangaDto } from './VomicDto';

const SOURCE_NAME = 'vomic+';
const PKG = 'eu.kanade.tachiyomi.extension.zh.vomicmh';

/**
 * Built-in vomic / vomicmh source.
 * @see keiyoushi/extensions-source src/zh/vomic/.../Vomic.kt
 */
export class VomicSource implements MangaSource {
  private readonly api = new VomicApi();

  getDescriptor(): Source {
    return createSource(
      SourceIds.VOMIC,
      SOURCE_NAME,
      'zh',
      1,
      0,
      false,
      false,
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
    return this.mapMangaPage(result.items, result.hasNext);
  }

  async fetchLatest(_page: number): Promise<MangaCatalogPage> {
    const pageResult = new MangaCatalogPage();
    pageResult.items = [];
    pageResult.hasNextPage = false;
    return pageResult;
  }

  async search(query: string, page: number): Promise<MangaCatalogPage> {
    const trimmed = query.trim();
    if (trimmed.length === 0) {
      throw new Error('请输入搜索词或分类');
    }
    const result = await this.api.search(trimmed, '', page);
    return this.mapMangaPage(result.items, result.hasNext);
  }

  async fetchMangaDetails(comicUrl: string): Promise<MangaCatalogItem> {
    const mangaId = VomicApi.extractMangaId(comicUrl);
    const dto = await this.api.fetchMangaDetails(mangaId);
    const descriptor = this.getDescriptor();
    const item = this.dtoToCatalog(dto, descriptor.id, descriptor.name);
    const site = dto.site_cn.length > 0 ? dto.site_cn : dto.site_en;
    item.description = `站点：${site}\n\n${dto.description}`;
    return item;
  }

  async fetchChapterList(comicUrl: string): Promise<SourceChapter[]> {
    const mangaId = VomicApi.extractMangaId(comicUrl);
    const dtos = await this.api.fetchChapters(mangaId);
    const chapters: SourceChapter[] = [];
    for (let i = 0; i < dtos.length; i++) {
      chapters.push(this.dtoToChapter(dtos[i], mangaId, i));
    }
    return chapters;
  }

  async fetchPageList(chapterUrl: string): Promise<string[]> {
    const ids = VomicApi.extractChapterIds(chapterUrl);
    if (ids === null) {
      throw new Error('无效的 vomic 章节 URL');
    }
    return await this.api.fetchPageUrls(ids.mangaId, ids.chapterId);
  }

  private mapMangaPage(items: VomicMangaDto[], hasNext: boolean): MangaCatalogPage {
    const pageResult = new MangaCatalogPage();
    const descriptor = this.getDescriptor();
    for (let i = 0; i < items.length; i++) {
      pageResult.items.push(this.dtoToCatalog(items[i], descriptor.id, descriptor.name));
    }
    pageResult.hasNextPage = hasNext;
    return pageResult;
  }

  private dtoToCatalog(dto: VomicMangaDto, sourceId: number, sourceName: string): MangaCatalogItem {
    return createCatalogItem(
      dto.title,
      (dto.authors_name ?? []).join(', '),
      dto.cover_img_url ?? '',
      `/${dto.mid}_c/`,
      sourceId,
      sourceName
    );
  }

  private dtoToChapter(dto: VomicChapterDto, mangaId: string, order: number): SourceChapter {
    const uploaded = Date.parse(dto.update_time.replace(/-/g, '/'));
    return createSourceChapter(
      dto.title,
      `/m_${dto.cid}/chapterimage.ashx?mid=${mangaId}`,
      isNaN(uploaded) ? Date.now() : uploaded,
      order + 1,
      order
    );
  }
}
