import { createSource, Source } from '../../model/Source';
import { SourceIds } from '../SourceIds';
import { MangaCatalogItem, MangaCatalogPage, createCatalogItem } from '../MangaCatalogItem';
import { MangaSource } from '../MangaSource';
import { SourceChapter, createSourceChapter } from '../SourceChapter';
import { CopyMangaApi } from './CopyMangaApi';
import { CopyMangaChapterDto, CopyMangaDto, CopyMangaListDto, CopyMangaWrapperDto } from './CopyMangaDto';
import { CopyMangaFilterState } from './CopyMangaFilters';

const SOURCE_NAME = '拷贝漫画';
const BASE_URL = 'https://www.mangacopy.com';

/**
 * Built-in 拷贝漫画 source (copymanga-copy20 v1.4.80 API).
 */
export class CopyMangaSource implements MangaSource {
  private readonly api = new CopyMangaApi();

  getDescriptor(): Source {
    return createSource(
      SourceIds.COPYMANGA,
      SOURCE_NAME,
      SourceIds.COPYMANGA_LANG,
      SourceIds.COPYMANGA_VERSION,
      0,
      true,
      true,
      true,
      BASE_URL,
      'eu.kanade.tachiyomi.extension.zh.copymanga',
      false,
      false,
      'chinese'
    );
  }

  isAvailable(): boolean {
    return true;
  }

  async fetchPopular(page: number): Promise<MangaCatalogPage> {
    const list = await this.api.fetchPopular(page);
    return this.mapWrapperPage(list, page);
  }

  async fetchLatest(page: number): Promise<MangaCatalogPage> {
    const list = await this.api.fetchLatest(page);
    return this.mapWrapperPage(list, page);
  }

  async search(query: string, page: number, filters?: CopyMangaFilterState): Promise<MangaCatalogPage> {
    const trimmed = query.trim();
    if (trimmed.length === 0) {
      if (filters !== undefined && filters.shouldUseFilterBrowse('')) {
        return await this.fetchBrowse(page, filters);
      }
      return this.fetchPopular(page);
    }
    const list = await this.api.search(trimmed, page, filters);
    return this.mapDtoPage(list, page);
  }

  async fetchBrowse(page: number, filters: CopyMangaFilterState): Promise<MangaCatalogPage> {
    const list = await this.api.fetchBrowseFiltered(page, filters);
    if (filters.usesRankEndpoint()) {
      return this.mapWrapperPage(list as CopyMangaListDto<CopyMangaWrapperDto>, page);
    }
    return this.mapDtoPage(list as CopyMangaListDto<CopyMangaDto>, page);
  }

  async loadThemeOptions(state: CopyMangaFilterState): Promise<void> {
    if (state.themesLoaded || state.themesLoading) {
      return;
    }
    state.themesLoading = true;
    try {
      state.themeOptions = await this.api.fetchThemeOptions();
      state.themesLoaded = true;
    } finally {
      state.themesLoading = false;
    }
  }

  createDefaultFilters(): CopyMangaFilterState {
    return new CopyMangaFilterState();
  }

  async fetchMangaDetails(comicUrl: string): Promise<MangaCatalogItem> {
    const pathWord = CopyMangaApi.extractPathWord(comicUrl);
    const wrapper = await this.api.fetchMangaDetails(pathWord);
    const descriptor = this.getDescriptor();
    const item = this.dtoToCatalog(wrapper.comic, descriptor.id, descriptor.name);
    if (wrapper.comic.brief !== undefined) {
      item.description = wrapper.comic.brief;
    }
    return item;
  }

  async fetchChapterList(comicUrl: string): Promise<SourceChapter[]> {
    const pathWord = CopyMangaApi.extractPathWord(comicUrl);
    const wrapper = await this.api.fetchMangaDetails(pathWord);
    const groups = wrapper.groups ?? {};
    const dtos = await this.api.fetchAllChapters(pathWord, groups);
    const chapters: SourceChapter[] = [];
    for (let i = 0; i < dtos.length; i++) {
      chapters.push(this.dtoToSourceChapter(dtos[i], i));
    }
    return chapters;
  }

  async fetchPageList(chapterUrl: string): Promise<string[]> {
    return await this.api.fetchChapterPages(chapterUrl);
  }

  getApi(): CopyMangaApi {
    return this.api;
  }

  private mapWrapperPage(list: CopyMangaListDto<CopyMangaWrapperDto>, _page: number): MangaCatalogPage {
    const pageResult = new MangaCatalogPage();
    const descriptor = this.getDescriptor();
    for (let i = 0; i < list.list.length; i++) {
      pageResult.items.push(this.dtoToCatalog(list.list[i].comic, descriptor.id, descriptor.name));
    }
    pageResult.hasNextPage = list.offset + list.limit < list.total;
    return pageResult;
  }

  private mapDtoPage(list: CopyMangaListDto<CopyMangaDto>, _page: number): MangaCatalogPage {
    const pageResult = new MangaCatalogPage();
    const descriptor = this.getDescriptor();
    for (let i = 0; i < list.list.length; i++) {
      pageResult.items.push(this.dtoToCatalog(list.list[i], descriptor.id, descriptor.name));
    }
    pageResult.hasNextPage = list.offset + list.limit < list.total;
    return pageResult;
  }

  private dtoToSourceChapter(dto: CopyMangaChapterDto, sourceOrder: number): SourceChapter {
    const url = `/comic/${dto.comic_path_word}/chapter/${dto.uuid}`;
    const uploaded = Date.parse(dto.datetime_created);
    return createSourceChapter(
      dto.name,
      url,
      isNaN(uploaded) ? Date.now() : uploaded,
      sourceOrder,
      sourceOrder
    );
  }

  private dtoToCatalog(dto: CopyMangaDto, sourceId: number, sourceName: string): MangaCatalogItem {
    const author = dto.author.join(', ');
    const cover = CopyMangaApi.normalizeCover(dto.cover);
    return createCatalogItem(
      dto.name,
      author,
      cover,
      `/comic/${dto.path_word}`,
      sourceId,
      sourceName
    );
  }
}
