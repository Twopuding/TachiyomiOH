import { HttpClient } from '../../network/HttpClient';
import {
  CopyMangaChapterDto,
  CopyMangaChapterPageListWrapperDto,
  CopyMangaDto,
  CopyMangaKeywordDto,
  CopyMangaListDto,
  CopyMangaResult,
  CopyMangaWrapperDto
} from './CopyMangaDto';
import { CopyMangaFilterOption, CopyMangaFilterState } from './CopyMangaFilters';

const API_DOMAINS: string[] = [
  'api.mangacopy.com',
  'api.copymanga.tv',
  'api.copymanga.org',
  'api.copymanga.info',
  'api.copymanga.net',
  'api.xsskc.com',
  'api.copymanga.site'
];

const DEFAULT_APP_VERSION = '2.3.0';
const UMSTRING = 'b4c89ca4104ea9a97750314d791520ac';
const USER_AGENT =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/113.0.0.0 Safari/537.36';

const PAGE_SIZE = 30;

/**
 * HTTP client for 拷贝漫画 API (ported from copymanga-copy20 / stevenyomi copymanga).
 * @see https://github.com/LittleSurvival/copymanga-copy20
 */
export class CopyMangaApi {
  private apiBaseUrl: string = `https://${API_DOMAINS[0]}`;
  private readonly http = HttpClient.getInstance();

  getApiBaseUrl(): string {
    return this.apiBaseUrl;
  }

  private buildHeaders(): Record<string, string> {
    return {
      'User-Agent': USER_AGENT,
      'umstring': UMSTRING,
      'region': '1',
      'source': '',
      'version': DEFAULT_APP_VERSION
    };
  }

  private async request(path: string, query?: Map<string, string>): Promise<string> {
    let lastError: Error | null = null;
    for (const domain of API_DOMAINS) {
      const base = `https://${domain}`;
      const url = this.buildUrl(base, path, query);
      try {
        const body = await this.http.get(url, { headers: this.buildHeaders() });
        this.apiBaseUrl = base;
        return body;
      } catch (err) {
        lastError = err instanceof Error ? err : new Error(String(err));
      }
    }
    throw lastError ?? new Error('All CopyManga API domains failed');
  }

  private buildUrl(base: string, path: string, query?: Map<string, string>): string {
    let url = `${base}${path.startsWith('/') ? path : `/${path}`}`;
    if (query === undefined) {
      return url;
    }
    const parts: string[] = [];
    query.forEach((value: string, key: string) => {
      parts.push(`${encodeURIComponent(key)}=${encodeURIComponent(value)}`);
    });
    if (parts.length > 0) {
      url = `${url}?${parts.join('&')}`;
    }
    return url;
  }

  private parseJson<T>(body: string): T {
    return JSON.parse(body) as T;
  }

  private pageOffset(page: number): number {
    return Math.max(0, page - 1) * PAGE_SIZE;
  }

  private buildPageQuery(page: number): Map<string, string> {
    const query = new Map<string, string>();
    query.set('limit', String(PAGE_SIZE));
    query.set('offset', String(this.pageOffset(page)));
    return query;
  }

  private copyQuery(source: Map<string, string>): Map<string, string> {
    const copy = new Map<string, string>();
    source.forEach((value: string, key: string) => {
      copy.set(key, value);
    });
    return copy;
  }

  async fetchPopular(page: number): Promise<CopyMangaListDto<CopyMangaWrapperDto>> {
    const path = `/api/v3/recs?pos=3200102&limit=${PAGE_SIZE}&offset=${this.pageOffset(page)}`;
    const body = await this.request(path);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaListDto<CopyMangaWrapperDto>>>(body);
    return wrapped.results;
  }

  async fetchLatest(page: number): Promise<CopyMangaListDto<CopyMangaWrapperDto>> {
    const path = `/api/v3/update/newest?limit=${PAGE_SIZE}&offset=${this.pageOffset(page)}`;
    const body = await this.request(path);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaListDto<CopyMangaWrapperDto>>>(body);
    return wrapped.results;
  }

  async search(query: string, page: number, filters?: CopyMangaFilterState): Promise<CopyMangaListDto<CopyMangaDto>> {
    const queryParams = this.buildPageQuery(page);
    queryParams.set('q', query);
    queryParams.set('platform', '2');
    if (filters !== undefined) {
      const scope = CopyMangaFilterState.searchScopeOptions()[filters.searchScopeIndex];
      if (scope.value.length > 0) {
        queryParams.set('q_type', scope.value);
      }
    }
    const body = await this.request('/api/v3/search/comic', queryParams);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaListDto<CopyMangaDto>>>(body);
    return wrapped.results;
  }

  async fetchThemeOptions(): Promise<CopyMangaFilterOption[]> {
    const themeQuery = new Map<string, string>();
    themeQuery.set('limit', '500');
    const body = await this.request('/api/v3/theme/comic/count', themeQuery);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaListDto<CopyMangaKeywordDto>>>(body);
    const options: CopyMangaFilterOption[] = [new CopyMangaFilterOption('全部', '')];
    for (let i = 0; i < wrapped.results.list.length; i++) {
      const item = wrapped.results.list[i];
      options.push(new CopyMangaFilterOption(item.name, item.path_word));
    }
    return options;
  }

  async fetchBrowseFiltered(
    page: number,
    filters: CopyMangaFilterState
  ): Promise<CopyMangaListDto<CopyMangaDto> | CopyMangaListDto<CopyMangaWrapperDto>> {
    const baseQuery = this.buildPageQuery(page);
    if (filters.usesRankEndpoint()) {
      const rank = CopyMangaFilterState.rankOptions()[filters.rankIndex];
      const query = this.copyQuery(baseQuery);
      query.set('type', '1');
      query.set('date_type', rank.value);
      const body = await this.request('/api/v3/ranks', query);
      const wrapped = this.parseJson<CopyMangaResult<CopyMangaListDto<CopyMangaWrapperDto>>>(body);
      return wrapped.results;
    }
    const query = this.copyQuery(baseQuery);
    this.applyCategoryQueryParams(query, filters);
    const body = await this.request('/api/v3/comics', query);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaListDto<CopyMangaDto>>>(body);
    return wrapped.results;
  }

  private applyCategoryQueryParams(query: Map<string, string>, filters: CopyMangaFilterState): void {
    const sort = CopyMangaFilterState.sortOptions()[filters.sortIndex];
    let ordering = sort.value;
    if (!filters.sortAscending) {
      ordering = `-${ordering}`;
    }
    query.set('ordering', ordering);

    const top = CopyMangaFilterState.topOptions()[filters.topIndex];
    if (top.value.length > 0) {
      query.set('top', top.value);
    }

    if (filters.themeIndex > 0 && filters.themeIndex < filters.themeOptions.length) {
      const theme = filters.themeOptions[filters.themeIndex];
      if (theme.value.length > 0) {
        query.set('theme', theme.value);
      }
    }
  }

  async fetchMangaDetails(pathWord: string): Promise<CopyMangaWrapperDto> {
    const path = `/api/v3/comic2/${pathWord}`;
    const body = await this.request(path);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaWrapperDto>>(body);
    return wrapped.results;
  }

  async fetchChapters(
    comicPathWord: string,
    groupPathWord: string,
    groupLabel: string,
    offset: number
  ): Promise<CopyMangaListDto<CopyMangaChapterDto>> {
    const path =
      `/api/v3/comic/${comicPathWord}/group/${groupPathWord}/chapters?limit=500&offset=${offset}`;
    const body = await this.request(path);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaListDto<CopyMangaChapterDto>>>(body);
    return wrapped.results;
  }

  async fetchAllChapters(
    comicPathWord: string,
    groups: Record<string, CopyMangaKeywordDto>
  ): Promise<CopyMangaChapterDto[]> {
    const all: CopyMangaChapterDto[] = [];
    const keys = Object.keys(groups);
    for (let g = 0; g < keys.length; g++) {
      const key = keys[g];
      const group = groups[key];
      let offset = 0;
      let hasMore = true;
      while (hasMore) {
        const page = await this.fetchChapters(comicPathWord, group.path_word, group.name, offset);
        for (let i = 0; i < page.list.length; i++) {
          all.push(page.list[i]);
        }
        offset += 500;
        hasMore = offset < page.total;
      }
    }
    return all.reverse();
  }

  async fetchChapterPages(chapterUrl: string): Promise<string[]> {
    const apiPath = chapterUrl.replace('/chapter/', '/chapter2/');
    const path = `/api/v3${apiPath}`;
    const body = await this.request(path);
    const wrapped = this.parseJson<CopyMangaResult<CopyMangaChapterPageListWrapperDto>>(body);
    if (wrapped.results.show_app) {
      throw new Error('加载失败，请尝试更换 User-Agent 或图源设置');
    }
    const chapter = wrapped.results.chapter;
    const urls: string[] = [];
    for (let i = 0; i < chapter.contents.length; i++) {
      const url = chapter.contents[i].url;
      if (url !== null && url.length > 0 && !url.includes('tachiyomi')) {
        urls.push(url);
      }
    }
    return urls;
  }

  static normalizeCover(cover: string): string {
    const suffix = '.328x422.jpg';
    if (cover.endsWith(suffix)) {
      return cover.substring(0, cover.length - suffix.length);
    }
    return cover;
  }

  static extractPathWord(comicUrl: string): string {
    const prefix = '/comic/';
    if (comicUrl.startsWith(prefix)) {
      return comicUrl.substring(prefix.length);
    }
    return comicUrl;
  }
}
