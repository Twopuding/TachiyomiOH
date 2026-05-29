import { createSource, Source } from '../../model/Source';
import { MangaStatus } from '../../common/MangaStatus';
import { SourceIds } from '../SourceIds';
import { MangaCatalogItem, MangaCatalogPage, createCatalogItem } from '../MangaCatalogItem';
import { MangaSource } from '../MangaSource';
import { SourceChapter, createSourceChapter } from '../SourceChapter';
import { CopyMangaApi } from './CopyMangaApi';
import {
  CopyMangaChapterDto,
  CopyMangaDto,
  CopyMangaListDto,
  CopyMangaValueDto,
  CopyMangaWrapperDto
} from './CopyMangaDto';
import { CopyMangaFilterState } from './CopyMangaFilters';
import { CopyMangaConstants } from './CopyMangaConstants';

const SOURCE_NAME = '拷贝漫画';
/** index.json baseUrl; default WebView host for 热辣漫画. */
const BASE_URL = CopyMangaConstants.DEFAULT_WEB_BASE_URL;

/**
 * Built-in 拷贝漫画 source (copymanga-copy20 v1.4.80).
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
      true,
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
    return this.dtoToCatalog(this.resolveComic(wrapper), this.getDescriptor());
  }

  async fetchChapterList(comicUrl: string): Promise<SourceChapter[]> {
    const pathWord = CopyMangaApi.extractPathWord(comicUrl);
    const wrapper = await this.api.fetchMangaDetails(pathWord);
    const mangaTitle = this.api.formatMangaText(this.resolveComic(wrapper).name);
    const groups = wrapper.groups ?? {};
    const dtos = await this.api.fetchAllChapters(pathWord, mangaTitle, groups);
    const chapters: SourceChapter[] = [];
    for (let i = 0; i < dtos.length; i++) {
      chapters.push(this.dtoToSourceChapter(dtos[i], i));
    }
    return chapters;
  }

  async fetchPageList(chapterUrl: string): Promise<string[]> {
    return await this.api.fetchChapterPages(chapterUrl);
  }

  async fetchChapterComments(chapterId: string): Promise<string[]> {
    return await this.api.fetchChapterComments(chapterId);
  }

  getApi(): CopyMangaApi {
    return this.api;
  }

  private mapWrapperPage(list: CopyMangaListDto<CopyMangaWrapperDto>, _page: number): MangaCatalogPage {
    const pageResult = new MangaCatalogPage();
    const descriptor = this.getDescriptor();
    for (let i = 0; i < list.list.length; i++) {
      const comic = list.list[i].comic;
      if (comic !== undefined) {
        pageResult.items.push(this.dtoToCatalog(comic, descriptor));
      }
    }
    pageResult.hasNextPage = list.offset + list.limit < list.total;
    return pageResult;
  }

  private mapDtoPage(list: CopyMangaListDto<CopyMangaDto>, _page: number): MangaCatalogPage {
    const pageResult = new MangaCatalogPage();
    const descriptor = this.getDescriptor();
    for (let i = 0; i < list.list.length; i++) {
      pageResult.items.push(this.dtoToCatalog(list.list[i], descriptor));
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

  private resolveComic(wrapper: CopyMangaWrapperDto): CopyMangaDto {
    if (wrapper.comic === undefined) {
      throw new Error('拷贝漫画：无法解析漫画详情');
    }
    return wrapper.comic;
  }

  private dtoToCatalog(dto: CopyMangaDto, descriptor: Source): MangaCatalogItem {
    const authors: string[] = [];
    const authorList = dto.author ?? [];
    for (let i = 0; i < authorList.length; i++) {
      authors.push(authorList[i].name);
    }
    const cover = CopyMangaApi.normalizeCover(dto.cover);
    const item = createCatalogItem(
      this.api.formatMangaText(dto.name),
      authors.join(', '),
      cover,
      `/comic/${dto.path_word}`,
      descriptor.id,
      descriptor.name,
      dto.brief !== undefined ? this.api.formatMangaText(dto.brief) : '',
      CopyMangaSource.buildGenre(dto)
    );
    item.status = CopyMangaSource.mapStatus(dto.status);
    return item;
  }

  private static buildGenre(dto: CopyMangaDto): string {
    const parts: string[] = [];
    if (dto.region !== undefined && dto.region.display.length > 0) {
      parts.push(dto.region.display);
    }
    if (dto.theme !== undefined) {
      for (let i = 0; i < dto.theme.length; i++) {
        parts.push(dto.theme[i].name);
      }
    }
    return parts.join(', ');
  }

  private static mapStatus(status?: CopyMangaValueDto): number {
    if (status === undefined) {
      return MangaStatus.UNKNOWN;
    }
    if (status.value === 0) {
      return MangaStatus.ONGOING;
    }
    if (status.value === 1 || status.value === 2) {
      return MangaStatus.COMPLETED;
    }
    return MangaStatus.UNKNOWN;
  }
}
