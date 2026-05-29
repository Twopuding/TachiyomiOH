import { HttpClient } from '../../network/HttpClient';
import { VomicCrypto } from './VomicCrypto';
import { VomicChapterDto, VomicChapterIds, VomicMangaDto, VomicMangaPageResult } from './VomicDto';

const DEFAULT_DOMAIN = 'www.vomicmh.com';
const USER_AGENT = 'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36';

const UNREADABLE_PLACEHOLDER = 'https://cdn.vomicer.com/qiniu/vomic/otherImg/info2.webp';

/**
 * vomic / vomicmh JSON API.
 * @see keiyoushi/extensions-source src/zh/vomic/.../Vomic.kt
 */
export class VomicApi {
  private readonly http = HttpClient.getInstance();
  private readonly baseUrl: string;
  private readonly apiUrl: string;

  constructor(domain: string = DEFAULT_DOMAIN) {
    const normalized = domain.trim().replace(/^https?:\/\//i, '');
    if (normalized.startsWith('www.') || normalized.startsWith('api.')) {
      const tld = normalized.substring(4);
      this.baseUrl = `http://www.${tld}`;
      this.apiUrl = `http://api.${tld}`;
    } else {
      this.baseUrl = `http://${normalized}`;
      this.apiUrl = `http://${normalized}`;
    }
  }

  getBaseUrl(): string {
    return this.baseUrl;
  }

  async fetchPopular(page: number): Promise<VomicMangaPageResult> {
    const body = await this.getJson(`${this.apiUrl}/api/v1/rank/rank-data?rank_id=1&page=${page}`);
    const root = this.parseJson<Record<string, Object>>(body);
    const data = root['data'] as Record<string, Object> | undefined;
    const rawList = (data?.['result'] as Object[] | undefined) ?? [];
    const items = VomicApi.mapMangaList(rawList).filter((m: VomicMangaDto) => m.title.length > 0);
    const result = new VomicMangaPageResult();
    result.items = items;
    result.hasNext = page < 4;
    return result;
  }

  async search(title: string, category: string, page: number): Promise<VomicMangaPageResult> {
    const query =
      `title=${encodeURIComponent(title)}` +
      `&category=${encodeURIComponent(category)}` +
      `&page=${encodeURIComponent(String(page))}`;
    const body = await this.getJson(`${this.apiUrl}/api/v1/search/search-comic-data?${query}`);
    const root = this.parseJson<Record<string, Object>>(body);
    const data = root['data'] as Record<string, Object> | undefined;
    const pageResult = new VomicMangaPageResult();
    if (data === undefined) {
      return pageResult;
    }
    const resultCount = Number(data['result_count'] ?? 0);
    const pageNum = Number(data['page'] ?? page);
    const rawList = resultCount !== 0 ? (data['result'] as Object[] | undefined) ?? [] : [];
    const items = VomicApi.mapMangaList(rawList);
    pageResult.items = items.filter((m: VomicMangaDto) => m.title.length > 0);
    pageResult.hasNext = pageNum < 100 && pageNum * 12 < resultCount;
    return pageResult;
  }

  async fetchMangaDetails(mangaId: string): Promise<VomicMangaDto> {
    const body = await this.getJson(
      `${this.apiUrl}/api/v1/detail/get-comic-detail-data?mid=${encodeURIComponent(mangaId)}`
    );
    const root = this.parseJson<Record<string, Object>>(body);
    const data = root['data'];
    if (data === undefined || data === null) {
      throw new Error('漫画详情不存在');
    }
    return VomicApi.mapManga(data as Record<string, Object>, true);
  }

  async fetchChapters(mangaId: string): Promise<VomicChapterDto[]> {
    const body = await this.getJson(
      `${this.apiUrl}/api/v1/detail/get-comic-detail-chapter-data?mid=${encodeURIComponent(mangaId)}`
    );
    const root = this.parseJson<Record<string, Object>>(body);
    const raw = root['data'] as Object[] | undefined;
    return VomicApi.mapChapterList(raw ?? []);
  }

  async fetchPageUrls(mangaId: string, chapterId: string): Promise<string[]> {
    const query = await VomicCrypto.buildPageQuery(mangaId, chapterId);
    const url = `${this.apiUrl}/api/v2/page/get-comic-page-img-data?` +
      `k=${encodeURIComponent(query.key)}` +
      `&t=${encodeURIComponent(query.time)}` +
      `&e=${encodeURIComponent(query.encrypted)}`;
    const body = await this.getJson(url);
    const root = this.parseJson<Record<string, Object>>(body);
    const pages = (root['data'] as string[] | undefined) ?? [];
    if (pages.length === 1 && pages[0] === UNREADABLE_PLACEHOLDER) {
      throw new Error('无法阅读此章节');
    }
    return pages;
  }

  static extractMangaId(comicUrl: string): string {
    const trimmed = comicUrl.trim();
    if (trimmed.length >= 34 && trimmed.startsWith('/')) {
      return trimmed.substring(1, 33);
    }
    return trimmed;
  }

  static extractChapterIds(chapterUrl: string): VomicChapterIds | null {
    const url = chapterUrl.trim();
    if (url.length < 38) {
      return null;
    }
    const ids = new VomicChapterIds();
    ids.mangaId = url.substring(url.length - 32, url.length);
    ids.chapterId = url.substring(3, 35);
    return ids;
  }

  private async getJson(url: string): Promise<string> {
    return await this.http.get(url, {
      headers: {
        'User-Agent': USER_AGENT
      }
    });
  }

  private parseJson<T>(body: string): T {
    return JSON.parse(body) as T;
  }

  private static mapMangaList(raw: Object[]): VomicMangaDto[] {
    const list: VomicMangaDto[] = [];
    for (let i = 0; i < raw.length; i++) {
      list.push(VomicApi.mapManga(raw[i] as Record<string, Object>, false));
    }
    return list;
  }

  private static mapManga(raw: Record<string, Object>, details: boolean): VomicMangaDto {
    const dto = new VomicMangaDto();
    dto.mid = String(raw['mid'] ?? '');
    dto.title = String(raw['title'] ?? '');
    dto.cover_img_url = String(raw['cover_img_url'] ?? '');
    const authors = raw['authors_name'] as string[] | undefined;
    dto.authors_name = authors ?? [];
    dto.status = String(raw['status'] ?? '');
    dto.description = String(raw['description'] ?? '');
    if (details) {
      const site = raw['site'] as Record<string, Object> | undefined;
      if (site !== undefined) {
        dto.site_cn = String(site['site_cn'] ?? '');
        dto.site_en = String(site['site_en'] ?? '');
      }
      const categories = raw['categories'];
      if (Array.isArray(categories)) {
        const parts: string[] = [];
        for (let i = 0; i < categories.length; i++) {
          parts.push(String(categories[i]));
        }
        dto.categories = parts.join(', ');
      }
    }
    return dto;
  }

  private static mapChapterList(raw: Object[]): VomicChapterDto[] {
    const list: VomicChapterDto[] = [];
    for (let i = 0; i < raw.length; i++) {
      const item = raw[i] as Record<string, Object>;
      const dto = new VomicChapterDto();
      dto.title = String(item['title'] ?? '');
      dto.cid = String(item['cid'] ?? '');
      dto.update_time = String(item['update_time'] ?? '');
      list.push(dto);
    }
    return list;
  }
}
