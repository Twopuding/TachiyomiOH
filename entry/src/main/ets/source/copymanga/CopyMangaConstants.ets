/**
 * copymanga-copy20 v1.4.80 constants (API + paired WebView hosts).
 * @see https://github.com/LittleSurvival/copymanga-copy20
 */
export interface CopyMangaDomainEntry {
  apiHost: string;
  webHost: string;
  label: string;
  /** 热辣漫画 API — roasts use 拷贝 API per extension v1.4.80. */
  isRela: boolean;
}

export class CopyMangaConstants {
  /** Ordered like copymanga-copy20 v1.4.80; index 0 = 热辣漫画 (default). */
  static readonly DOMAINS: CopyMangaDomainEntry[] = [
    { apiHost: 'mapi.hotmangasd.com', webHost: 'www.mangacopy.com', label: '热辣漫画', isRela: true },
    { apiHost: 'mapi.hotmangasf.com', webHost: 'www.mangacopy.com', label: '热辣漫画', isRela: true },
    { apiHost: 'mapi.hotmangasg.com', webHost: 'www.mangacopy.com', label: '热辣漫画', isRela: true },
    { apiHost: 'api.2026copy.com', webHost: 'www.2026copy.com', label: '大陆专线 拷贝新站', isRela: false },
    { apiHost: 'api.2025copy.com', webHost: 'www.2025copy.com', label: '大陆专线', isRela: false },
    { apiHost: 'api.manga2025.com', webHost: 'www.manga2025.com', label: '大陆专线', isRela: false },
    { apiHost: 'api.mangacopy.com', webHost: 'www.mangacopy.com', label: '国际服', isRela: false },
    { apiHost: 'mapi.copy20.com', webHost: 'www.copy20.com', label: '大陆专线', isRela: false },
    { apiHost: 'mapi.copy2000.site', webHost: 'www.copy20.com', label: '大陆专线', isRela: false }
  ];

  static readonly API_DOMAINS: string[] = CopyMangaConstants.DOMAINS.map((d: CopyMangaDomainEntry) => d.apiHost);

  /** Default: 大陆专线拷贝新站 (api.2026copy.com). 热辣 mapi.* 目前返回非 JSON。 */
  static readonly DEFAULT_DOMAIN_INDEX: number = 3;

  /** 拷贝吐槽 API when using 热辣域名 (v1.4.80). */
  static readonly ROAST_API_HOST: string = 'api.2026copy.com';

  static readonly DEFAULT_WEB_BASE_URL: string = 'https://www.mangacopy.com';

  static readonly DEFAULT_RESOLUTION: string = '800';
  static readonly DEFAULT_APP_VERSION: string = '2.3.0';
  static readonly RESOLUTIONS: string[] = ['800', '1200', '1500'];
  static readonly BLOCKED_MESSAGE: string = '加载失败，如果重试无效请在 GitHub 上反馈';

  /** Matches copymanga-copy20 index.json (code 80). */
  static readonly EXTENSION_VERSION: number = 80;

  private static readonly RESOLUTION_PATTERN: RegExp = /(\d+)(x\.(?:jpg|webp)$)/;

  static domainEntry(index: number): CopyMangaDomainEntry | undefined {
    return CopyMangaConstants.DOMAINS[index];
  }

  static domainLabel(index: number): string {
    const entry = CopyMangaConstants.domainEntry(index);
    if (entry === undefined) {
      return '';
    }
    return `${entry.apiHost} (${entry.label})`;
  }

  static isValidDomainIndex(index: number): boolean {
    return index >= 0 && index < CopyMangaConstants.DOMAINS.length;
  }

  static isRelaDomain(index: number): boolean {
    const entry = CopyMangaConstants.domainEntry(index);
    return entry !== undefined && entry.isRela;
  }

  static webBaseUrl(index: number): string {
    const entry = CopyMangaConstants.domainEntry(index);
    const host = entry !== undefined ? entry.webHost : CopyMangaConstants.DOMAINS[0].webHost;
    return `https://${host}`;
  }

  static loginUrl(index: number = CopyMangaConstants.DEFAULT_DOMAIN_INDEX): string {
    return CopyMangaConstants.webBaseUrl(index);
  }

  static buildWebUrl(index: number, path: string): string {
    const base = CopyMangaConstants.webBaseUrl(index);
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return path.startsWith('/') ? `${base}${path}` : `${base}/${path}`;
  }

  static roastApiBaseUrl(domainIndex: number): string {
    if (CopyMangaConstants.isRelaDomain(domainIndex)) {
      return `https://${CopyMangaConstants.ROAST_API_HOST}`;
    }
    const entry = CopyMangaConstants.domainEntry(domainIndex);
    if (entry !== undefined) {
      return `https://${entry.apiHost}`;
    }
    return `https://${CopyMangaConstants.ROAST_API_HOST}`;
  }

  static applyResolution(url: string, resolution: string): string {
    if (!CopyMangaConstants.RESOLUTION_PATTERN.test(url)) {
      return url;
    }
    return url.replace(CopyMangaConstants.RESOLUTION_PATTERN, `${resolution}$2`);
  }
}
