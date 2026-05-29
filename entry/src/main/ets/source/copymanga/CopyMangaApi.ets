import { HttpClient } from '../../network/HttpClient';
import { CopyMangaPreferencesRepository } from '../../repository/CopyMangaPreferencesRepository';
import { CopyMangaChineseConverter } from './CopyMangaChineseConverter';
import { CopyMangaComments } from './CopyMangaComments';
import {
  CopyMangaChapterDto,
  CopyMangaChapterCommentDto,
  CopyMangaChapterPageListWrapperDto,
  CopyMangaDto,
  CopyMangaKeywordDto,
  CopyMangaListDto,
  CopyMangaEnvelope,
  CopyMangaWrapperDto
} from './CopyMangaDto';
import { CopyMangaConstants } from './CopyMangaConstants';
import { CopyMangaFilterOption, CopyMangaFilterState } from './CopyMangaFilters';

const UMSTRING = 'b4c89ca4104ea9a97750314d791520ac';
const USER_AGENT =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/113.0.0.0 Safari/537.36';

const PAGE_SIZE = 30;
const DEFAULT_GROUP = 'default';

interface PageEntry {
  order: number;
  url: string | null;
}

/**
 * HTTP client for 拷贝漫画 API (copymanga-copy20 v1.4.80).
 */
export class CopyMangaApi {
  private apiBaseUrl: string =
    `https://${CopyMangaConstants.DOMAINS[CopyMangaConstants.DEFAULT_DOMAIN_INDEX].apiHost}`;
  private readonly http = HttpClient.getInstance();
  private readonly prefs = CopyMangaPreferencesRepository.getInstance();
  private readonly chinese = CopyMangaChineseConverter.getInstance();

  getApiBaseUrl(): string {
    return this.apiBaseUrl;
  }

  private buildHeaders(): Record<string, string> {
    const headers: Record<string, string> = {
      'User-Agent': USER_AGENT,
      'umstring': UMSTRING,
      'region': '1',
      'source': '',
      'version': this.prefs.getAppVersion()
    };
    const token = this.prefs.getAuthToken();
    if (token.length > 0) {
      headers['authorization'] = `Token ${token}`;
    }
    return headers;
  }

  /** Use only the API domain chosen in settings (aligned with copymanga-copy20). */
  private domainOrder(): string[] {
    const selected = this.prefs.getDomainIndex();
    if (!CopyMangaConstants.isValidDomainIndex(selected)) {
      return CopyMangaConstants.API_DOMAINS.slice();
    }
    return [CopyMangaConstants.DOMAINS[selected].apiHost];
  }

  private isJsonApiBody(body: string): boolean {
    const trimmed = body.trim();
    return trimmed.length > 0 && (trimmed.startsWith('{') || trimmed.startsWith('['));
  }

  async request(path: string, query?: Map<string, string>, apiBaseOverride?: string): Promise<string> {
    if (apiBaseOverride !== undefined && apiBaseOverride.length > 0) {
      const url = this.buildUrl(apiBaseOverride, path, query);
      const body = await this.http.get(url, { headers: this.buildHeaders() });
      if (!this.isJsonApiBody(body)) {
        throw new Error(CopyMangaConstants.BLOCKED_MESSAGE);
      }
      return body;
    }
    let lastError: Error | null = null;
    for (const domain of this.domainOrder()) {
      const base = `https://${domain}`;
      const url = this.buildUrl(base, path, query);
      try {
        const body = await this.http.get(url, { headers: this.buildHeaders() });
        if (!this.isJsonApiBody(body)) {
          lastError = new Error(CopyMangaConstants.BLOCKED_MESSAGE);
          continue;
        }
        this.apiBaseUrl = base;
        return body;
      } catch (err) {
        lastError = err instanceof Error ? err : new Error(String(err));
      }
    }
    throw lastError ?? new Error('CopyManga API request failed');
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
    const trimmed = body.trim();
    if (!this.isJsonApiBody(trimmed)) {
      throw new Error(CopyMangaConstants.BLOCKED_MESSAGE);
    }
    try {
      return JSON.parse(trimmed) as T;
    } catch (_err) {
      throw new Error(CopyMangaConstants.BLOCKED_MESSAGE);
    }
  }

  /** Unwrap `results` and surface API `code` / `message` errors (aligned with copymanga-copy20). */
  private unwrapResults<T>(body: string): T {
    const envelope = this.parseJson<CopyMangaEnvelope<T>>(body);
    if (envelope.code !== undefined && envelope.code !== 200) {
      const msg = envelope.message !== undefined && envelope.message.trim().length > 0 ?
        envelope.message.trim() : CopyMangaConstants.BLOCKED_MESSAGE;
      throw new Error(msg);
    }
    if (envelope.results === undefined) {
      throw new Error(CopyMangaConstants.BLOCKED_MESSAGE);
    }
    return envelope.results;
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

  private maybeSimplify(text: string): string {
    if (!this.prefs.isShowScTitleEnabled()) {
      return text;
    }
    return this.chinese.toSimplified(text);
  }

  async validateAuthToken(token: string): Promise<boolean> {
    const saved = this.prefs.getAuthToken();
    if (token.length > 0) {
      await this.prefs.setAuthToken(token);
    }
    try {
      await this.request('/api/v3/member/info?platform=4');
      return true;
    } catch (_err) {
      if (token.length > 0 && saved !== token) {
        await this.prefs.setAuthToken(saved);
      }
      return false;
    }
  }

  /** Parse token from WebView localStorage user JSON fragment. */
  static parseTokenFromLocalStorageUser(raw: string): string | null {
    if (raw.length === 0 || raw === 'null') {
      return null;
    }
    const parts = raw.split('"');
    if (parts.length > 3) {
      return parts[3];
    }
    return null;
  }

  async fetchPopular(page: number): Promise<CopyMangaListDto<CopyMangaWrapperDto>> {
    const path = `/api/v3/recs?pos=3200102&limit=${PAGE_SIZE}&offset=${this.pageOffset(page)}`;
    const body = await this.request(path);
    return this.unwrapResults<CopyMangaListDto<CopyMangaWrapperDto>>(body);
  }

  async fetchLatest(page: number): Promise<CopyMangaListDto<CopyMangaWrapperDto>> {
    const path = `/api/v3/update/newest?limit=${PAGE_SIZE}&offset=${this.pageOffset(page)}`;
    const body = await this.request(path);
    return this.unwrapResults<CopyMangaListDto<CopyMangaWrapperDto>>(body);
  }

  async search(query: string, page: number, filters?: CopyMangaFilterState): Promise<CopyMangaListDto<CopyMangaDto>> {
    if (this.prefs.isLoginSearchEnabled() && query.trim().length > 0) {
      const token = this.prefs.getAuthToken();
      if (token.length === 0) {
        throw new Error('请先在拷贝漫画设置中登录账号');
      }
      const ok = await this.validateAuthToken(token);
      if (!ok) {
        throw new Error('拷贝漫画：登录已失效，请重新登录');
      }
    }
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
    return this.unwrapResults<CopyMangaListDto<CopyMangaDto>>(body);
  }

  async fetchThemeOptions(): Promise<CopyMangaFilterOption[]> {
    const themeQuery = new Map<string, string>();
    themeQuery.set('limit', '500');
    const body = await this.request('/api/v3/theme/comic/count', themeQuery);
    const themeList = this.unwrapResults<CopyMangaListDto<CopyMangaKeywordDto>>(body);
    const options: CopyMangaFilterOption[] = [new CopyMangaFilterOption('全部', '')];
    for (let i = 0; i < themeList.list.length; i++) {
      const item = themeList.list[i];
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
      return this.unwrapResults<CopyMangaListDto<CopyMangaWrapperDto>>(body);
    }
    const query = this.copyQuery(baseQuery);
    this.applyCategoryQueryParams(query, filters);
    const body = await this.request('/api/v3/comics', query);
    return this.unwrapResults<CopyMangaListDto<CopyMangaDto>>(body);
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
    return this.unwrapResults<CopyMangaWrapperDto>(body);
  }

  async fetchChapters(
    comicPathWord: string,
    groupPathWord: string,
    offset: number
  ): Promise<CopyMangaListDto<CopyMangaChapterDto>> {
    const path =
      `/api/v3/comic/${comicPathWord}/group/${groupPathWord}/chapters?limit=500&offset=${offset}`;
    const body = await this.request(path);
    return this.unwrapResults<CopyMangaListDto<CopyMangaChapterDto>>(body);
  }

  private shouldPrefetchDefaultGroup(mangaTitle: string): boolean {
    const raw = this.prefs.getHideDefaultChapterGroup().trim();
    if (raw.length === 0) {
      return true;
    }
    const lines = raw.split('\n').map((line: string) => line.trim()).filter((line: string) => line.length > 0);
    return !lines.includes(mangaTitle);
  }

  async fetchAllChapters(comicPathWord: string, mangaTitle: string, groups: Record<string, CopyMangaKeywordDto>):
    Promise<CopyMangaChapterDto[]> {
    const all: CopyMangaChapterDto[] = [];
    if (this.shouldPrefetchDefaultGroup(mangaTitle)) {
      const defaultPage = await this.fetchChapters(comicPathWord, DEFAULT_GROUP, 0);
      if (defaultPage.list.length === 0) {
        throw new Error('未获取到章节目录，请尝试在插件设置中切换 API 域名');
      }
      for (let i = 0; i < defaultPage.list.length; i++) {
        all.push(defaultPage.list[i]);
      }
    }
    const keys = Object.keys(groups);
    for (let g = 0; g < keys.length; g++) {
      const group = groups[keys[g]];
      if (group.path_word === DEFAULT_GROUP) {
        continue;
      }
      let offset = 0;
      let hasMore = true;
      while (hasMore) {
        const page = await this.fetchChapters(comicPathWord, group.path_word, offset);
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
    const pageWrapper = this.unwrapResults<CopyMangaChapterPageListWrapperDto>(body);
    if (pageWrapper.show_app) {
      throw new Error(CopyMangaConstants.BLOCKED_MESSAGE);
    }
    const chapter = pageWrapper.chapter;
    const resolution = this.prefs.getResolution();
    const entries: PageEntry[] = [];
    const words = chapter.words ?? [];
    for (let i = 0; i < chapter.contents.length; i++) {
      const order = i < words.length ? words[i] : i;
      entries.push({ order: order, url: chapter.contents[i].url });
    }
    entries.sort((a: PageEntry, b: PageEntry) => a.order - b.order);
    const urls: string[] = [];
    for (let i = 0; i < entries.length; i++) {
      const url = entries[i].url;
      if (url !== null && url.length > 0 && !url.includes('tachiyomi')) {
        urls.push(CopyMangaConstants.applyResolution(url, resolution));
      }
    }
    if (this.prefs.isChapterCommentsEnabled()) {
      urls.push(CopyMangaComments.buildMarkerUrl(chapter.uuid));
    }
    return urls;
  }

  async fetchChapterComments(chapterId: string): Promise<string[]> {
    const path = `/api/v3/roasts?limit=50&chapter_id=${encodeURIComponent(chapterId)}`;
    const roastBase = CopyMangaConstants.roastApiBaseUrl(this.prefs.getDomainIndex());
    const body = await this.request(path, undefined, roastBase);
    const commentList = this.unwrapResults<CopyMangaListDto<CopyMangaChapterCommentDto>>(body);
    if (commentList.list.length === 0) {
      return ['没有吐槽'];
    }
    const lines: string[] = [];
    for (let i = 0; i < commentList.list.length; i++) {
      const item = commentList.list[i];
      lines.push(`${item.user_name}: ${item.comment}`);
    }
    return lines;
  }

  formatMangaText(text: string): string {
    return this.maybeSimplify(text);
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
