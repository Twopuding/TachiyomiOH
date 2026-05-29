import { HttpClient } from '../../network/HttpClient';
import { HtmlHelper } from '../../common/HtmlHelper';

const DEFAULT_MIRROR = 'www.baozimh.com';
const ID_SEARCH_PREFIX = 'id:';
const PAGE_SIZE = 36;

export class BaoziMangaSummary {
  title: string = '';
  url: string = '';
  thumbnailUrl: string = '';
}

export class BaoziMangaDetails extends BaoziMangaSummary {
  author: string = '';
  description: string = '';
  status: number = 0;
}

export class BaoziMangaPageResult {
  items: BaoziMangaSummary[] = [];
  hasNext: boolean = false;
}

export class BaoziChapterRow {
  name: string = '';
  url: string = '';
  dateUpload: number = 0;
}

/**
 * HTML scraper for 包子漫画 (baozimh mirrors).
 * @see keiyoushi/extensions-source src/zh/baozimanhua/.../Baozi.kt
 */
export class BaoziApi {
  private readonly http = HttpClient.getInstance();
  private readonly domain: string;

  constructor(domain: string = DEFAULT_MIRROR) {
    this.domain = domain;
  }

  getBaseUrl(): string {
    return `https://${this.domain}`;
  }

  async fetchPopular(page: number): Promise<BaoziMangaPageResult> {
    const html = await this.getHtml(`${this.getBaseUrl()}/classify?page=${page}`);
    const items = BaoziApi.parseMangaCards(html, this.getBaseUrl());
    const result = new BaoziMangaPageResult();
    result.items = items;
    result.hasNext = items.length === PAGE_SIZE;
    return result;
  }

  async fetchLatest(_page: number): Promise<BaoziMangaPageResult> {
    const html = await this.getHtml(`${this.getBaseUrl()}/list/new`);
    const items = BaoziApi.parseMangaCards(html, this.getBaseUrl());
    const result = new BaoziMangaPageResult();
    result.items = items;
    result.hasNext = false;
    return result;
  }

  async search(query: string, page: number): Promise<BaoziMangaPageResult> {
    const trimmed = query.trim();
    if (trimmed.startsWith('https://')) {
      return await this.searchByUrl(trimmed);
    }
    if (trimmed.startsWith(ID_SEARCH_PREFIX)) {
      const id = trimmed.substring(ID_SEARCH_PREFIX.length);
      return await this.searchById(id);
    }
    if (trimmed.length === 0) {
      return await this.fetchPopular(page);
    }
    const base = this.getBaseUrl().replace('.dinnerku.com', '.baozimh.com');
    const url = `${base}/search?q=${encodeURIComponent(trimmed)}`;
    const html = await this.getHtml(url);
    const items = BaoziApi.parseMangaCards(html, this.getBaseUrl());
    return { items: items, hasNext: false };
  }

  async fetchMangaDetails(comicPath: string): Promise<BaoziMangaDetails> {
    const html = await this.getHtml(`${this.getBaseUrl()}${BaoziApi.normalizePath(comicPath)}`);
    return BaoziApi.parseMangaDetails(html, this.getBaseUrl());
  }

  async fetchChapters(comicPath: string): Promise<BaoziChapterRow[]> {
    const html = await this.getHtml(`${this.getBaseUrl()}${BaoziApi.normalizePath(comicPath)}`);
    return BaoziApi.parseChapters(html, this.getBaseUrl());
  }

  async fetchPageUrls(chapterPath: string, quickPages: boolean = true): Promise<string[]> {
    let chapterUrl = `${this.getBaseUrl()}${BaoziApi.normalizePath(chapterPath)}`;
    if (quickPages) {
      chapterUrl = BaoziApi.quickPageUrl(this.getBaseUrl(), chapterUrl);
    }
    const urls: string[] = [];
    let nextUrl = chapterUrl;
    for (let guard = 0; guard < 64; guard++) {
      const html = await this.getHtml(nextUrl);
      const pageImages = BaoziApi.parsePageImages(html, this.getBaseUrl());
      for (let i = 0; i < pageImages.length; i++) {
        urls.push(pageImages[i]);
      }
      const next = BaoziApi.findNextPageUrl(html, this.getBaseUrl());
      if (next.length === 0) {
        break;
      }
      nextUrl = next;
    }
    return urls.map((u: string) => u.replace('.baozicdn.com', '.baozimh.com'));
  }

  private async searchById(id: string): Promise<BaoziMangaPageResult> {
    const details = await this.fetchMangaDetails(`/comic/${id}`);
    details.url = `/comic/${id}`;
    const result = new BaoziMangaPageResult();
    result.items = [details];
    result.hasNext = false;
    return result;
  }

  private async searchByUrl(url: string): Promise<BaoziMangaPageResult> {
    const match = url.match(/\/comic\/([^/?#]+)/i);
    if (match === null || match[1] === undefined) {
      throw new Error('不支持的包子漫画链接');
    }
    return await this.searchById(match[1]);
  }

  private async getHtml(url: string): Promise<string> {
    return await this.http.get(url, {
      headers: {
        'Referer': `${this.getBaseUrl()}/`,
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
      }
    });
  }

  private static normalizePath(path: string): string {
    return path.startsWith('/') ? path : `/${path}`;
  }

  private static parseMangaCards(html: string, baseUrl: string): BaoziMangaSummary[] {
    const items: BaoziMangaSummary[] = [];
    const cardPattern = /<a\b[^>]*class=["'][^"']*comics-card__poster[^"']*["'][^>]*>/gi;
    const cards = html.match(cardPattern) ?? [];
    for (let i = 0; i < cards.length; i++) {
      const tag = cards[i];
      const href = HtmlHelper.firstMatch(tag, /\bhref=["']([^"']+)["']/i);
      const title = HtmlHelper.firstMatch(tag, /\btitle=["']([^"']+)["']/i);
      if (href.length === 0 || title.length === 0) {
        continue;
      }
      const item = new BaoziMangaSummary();
      item.title = HtmlHelper.decodeEntities(title);
      item.url = BaoziApi.pathFromUrl(href, baseUrl);
      const thumbBlock = html.substring(html.indexOf(tag), html.indexOf(tag) + 800);
      const thumb = HtmlHelper.firstMatch(thumbBlock, /<amp-img\b[^>]*\bsrc=["']([^"']+)["']/i);
      item.thumbnailUrl = thumb.length > 0 ? HtmlHelper.resolveUrl(baseUrl, thumb) : '';
      items.push(item);
    }
    return items;
  }

  private static parseMangaDetails(html: string, baseUrl: string): BaoziMangaDetails {
    const details = new BaoziMangaDetails();
    details.title = HtmlHelper.firstMatch(html, /<h1[^>]*class=["'][^"']*comics-detail__title[^"']*["'][^>]*>([^<]*)</i);
    const thumb = HtmlHelper.firstMatch(html, /<div[^>]*class=["'][^"']*pure-g[^"']*["'][^>]*>[\s\S]*?<amp-img\b[^>]*\bsrc=["']([^"']+)["']/i);
    details.thumbnailUrl = thumb.length > 0 ? HtmlHelper.resolveUrl(baseUrl, thumb) : '';
    details.author = HtmlHelper.firstMatch(html, /<h2[^>]*class=["'][^"']*comics-detail__author[^"']*["'][^>]*>([^<]*)</i);
    details.description = HtmlHelper.firstMatch(html, /<p[^>]*class=["'][^"']*comics-detail__desc[^"']*["'][^>]*>([^<]*)</i);
    const tag = HtmlHelper.firstMatch(html, /<div[^>]*class=["'][^"']*tag-list[^"']*["'][^>]*>[\s\S]*?<span[^>]*class=["'][^"']*tag[^"']*["'][^>]*>([^<]*)</i);
    if (tag === '连载中' || tag === '連載中') {
      details.status = 1;
    } else if (tag === '已完结' || tag === '已完結') {
      details.status = 2;
    } else {
      details.status = 0;
    }
    return details;
  }

  private static parseChapters(html: string, baseUrl: string): BaoziChapterRow[] {
    const chapters: BaoziChapterRow[] = [];
    const blockPattern = /<div[^>]*class=["'][^"']*comics-chapters[^"']*["'][^>]*>[\s\S]*?<\/div>/gi;
    const blocks = html.match(blockPattern) ?? [];
    for (let i = blocks.length - 1; i >= 0; i--) {
      const block = blocks[i];
      const linkPattern = /<a\b[^>]*href=["']([^"']+)["'][^>]*>([\s\S]*?)<\/a>/gi;
      let match: RegExpExecArray | null = linkPattern.exec(block);
      while (match !== null) {
        const name = HtmlHelper.decodeEntities(match[2].replace(/<[^>]+>/g, '').trim());
        const row = new BaoziChapterRow();
        row.name = name;
        row.url = BaoziApi.pathFromUrl(match[1], baseUrl);
        row.dateUpload = 0;
        chapters.push(row);
        match = linkPattern.exec(block);
      }
    }
    const dateText = HtmlHelper.firstMatch(html, /<em[^>]*>([^<]*年[^<]*)</i);
    if (chapters.length > 0 && dateText.length > 0) {
      const parsed = BaoziApi.parseChineseDate(dateText);
      if (parsed > 0) {
        chapters[0].dateUpload = parsed;
      }
    }
    return chapters;
  }

  private static parsePageImages(html: string, baseUrl: string): string[] {
    const urls: string[] = [];
    const pattern = /<amp-img\b[^>]*\bsrc=["']([^"']+)["'][^>]*>/gi;
    const section = HtmlHelper.firstMatch(html, /(<div[^>]*class=["'][^"']*comic-contain[^"']*["'][\s\S]*)/i);
    const source = section.length > 0 ? section : html;
    let match: RegExpExecArray | null = pattern.exec(source);
    while (match !== null) {
      urls.push(HtmlHelper.resolveUrl(baseUrl, match[1]));
      match = pattern.exec(source);
    }
    return urls;
  }

  private static findNextPageUrl(html: string, baseUrl: string): string {
    const block = HtmlHelper.firstMatch(html, /<a\b[^>]*id=["']next-chapter["'][^>]*>[\s\S]*?<\/a>/i);
    if (block.length === 0) {
      return '';
    }
    const text = block.replace(/<[^>]+>/g, '');
    if (text.indexOf('下一页') < 0 && text.indexOf('下一頁') < 0) {
      return '';
    }
    const href = HtmlHelper.firstMatch(block, /\bhref=["']([^"']+)["']/i);
    return href.length > 0 ? HtmlHelper.resolveUrl(baseUrl, href) : '';
  }

  private static quickPageUrl(baseUrl: string, chapterUrl: string): string {
    const query = chapterUrl.split('?')[1] ?? '';
    const params = new Map<string, string>();
    query.split('&').forEach((part: string) => {
      const eq = part.indexOf('=');
      if (eq > 0) {
        params.set(decodeURIComponent(part.substring(0, eq)), decodeURIComponent(part.substring(eq + 1)));
      }
    });
    const comicId = params.get('comic_id') ?? '';
    const section = params.get('section_slot') ?? '';
    const chapter = params.get('chapter_slot') ?? '';
    if (comicId.length === 0) {
      return chapterUrl;
    }
    return `${baseUrl}/comic/chapter/${comicId}/${section}_${chapter}.html`;
  }

  private static pathFromUrl(href: string, baseUrl: string): string {
    const absolute = HtmlHelper.resolveUrl(baseUrl, href);
    const origin = HtmlHelper.resolveUrl(baseUrl, '/');
    if (absolute.startsWith(origin)) {
      return absolute.substring(origin.length - 1);
    }
    try {
      const path = absolute.replace(/^https?:\/\/[^/]+/i, '');
      return path.length > 0 ? path : href;
    } catch (_err) {
      return href;
    }
  }

  private static parseChineseDate(text: string): number {
    const cleaned = text.replace(/[()（）]/g, '').replace(/\s*更新$/, '').trim();
    const match = cleaned.match(/(\d{4})年(\d{1,2})月(\d{1,2})日/);
    if (match === null) {
      return 0;
    }
    const year = Number(match[1]);
    const month = Number(match[2]) - 1;
    const day = Number(match[3]);
    return new Date(year, month, day).getTime();
  }
}
