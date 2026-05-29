import { HttpClient } from '../../network/HttpClient';
import {
  MangaDexAtHomeResponse,
  MangaDexAuthorAttributes,
  MangaDexChapterAttributes,
  MangaDexCollectionResponse,
  MangaDexCoverAttributes,
  MangaDexEntity,
  MangaDexEntityResponse,
  MangaDexMangaAttributes,
  MangaDexRelationship
} from './MangaDexDto';

const API_BASE = 'https://api.mangadex.org';
const COVER_BASE = 'https://uploads.mangadex.org/covers';
const SIMILAR_BASE = 'https://api.similarmanga.com/similar/';
const MANGA_WEB_BASE = 'https://mangadex.org';
const PAGE_SIZE = 20;

const CONTENT_RATINGS_SAFE = ['safe', 'suggestive', 'erotica'];
const TRANSLATED_LANGS = ['en', 'zh', 'zh-hk', 'ja', 'ko'];

/**
 * MangaDex official API v5 client.
 * @see https://api.mangadex.org/docs/
 */
export class MangaDexApi {
  private readonly http = HttpClient.getInstance();

  async fetchPopular(page: number): Promise<MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>> {
    return await this.fetchMangaList(page, 'followedCount');
  }

  async fetchLatest(page: number): Promise<MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>> {
    return await this.fetchMangaList(page, 'latestUploadedChapter');
  }

  async search(query: string, page: number): Promise<MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>> {
    const parts = [
      `limit=${PAGE_SIZE}`,
      `offset=${Math.max(0, page - 1) * PAGE_SIZE}`,
      'includes[]=cover_art',
      'includes[]=author',
      `title=${encodeURIComponent(query)}`
    ];
    for (let i = 0; i < CONTENT_RATINGS_SAFE.length; i++) {
      parts.push(`contentRating[]=${CONTENT_RATINGS_SAFE[i]}`);
    }
    return await this.requestMangaListWithParts(parts);
  }

  async fetchMangaDetails(mangaId: string): Promise<MangaDexEntityResponse<MangaDexEntity<MangaDexMangaAttributes>>> {
    const path = `/manga/${mangaId}?includes[]=cover_art&includes[]=author`;
    const body = await this.http.get(`${API_BASE}${path}`, { headers: this.buildHeaders() });
    return JSON.parse(body) as MangaDexEntityResponse<MangaDexEntity<MangaDexMangaAttributes>>;
  }

  async fetchChapterFeed(mangaId: string): Promise<MangaDexCollectionResponse<MangaDexEntity<MangaDexChapterAttributes>>> {
    const parts: string[] = [
      `limit=500`,
      `offset=0`,
      `order[chapter]=asc`,
      `order[volume]=asc`
    ];
    for (let i = 0; i < TRANSLATED_LANGS.length; i++) {
      parts.push(`translatedLanguage[]=${TRANSLATED_LANGS[i]}`);
    }
    const path = `/manga/${mangaId}/feed?${parts.join('&')}`;
    const body = await this.http.get(`${API_BASE}${path}`, { headers: this.buildHeaders() });
    return JSON.parse(body) as MangaDexCollectionResponse<MangaDexEntity<MangaDexChapterAttributes>>;
  }

  /**
   * Similar titles via SY third-party API.
   * @see TachiyomiSY exh/md/service/SimilarService.kt
   */
  async fetchSimilarMangaIds(mangaId: string): Promise<string[]> {
    const body = await this.http.get(`${SIMILAR_BASE}${mangaId}.json`, { headers: this.buildHeaders() });
    const parsed = JSON.parse(body) as Record<string, object>;
    const matches = parsed['matches'] as object[] | undefined;
    if (matches === undefined) {
      return [];
    }
    const ids: string[] = [];
    for (let i = 0; i < matches.length; i++) {
      const match = matches[i] as Record<string, string>;
      const id = match['id'] ?? '';
      if (id.length > 0) {
        ids.push(id);
      }
    }
    return ids;
  }

  /**
   * @see TachiyomiSY exh/md/service/MangaDexService.kt relatedManga
   */
  async fetchRelatedMangaIds(mangaId: string): Promise<string[]> {
    const path = `/manga/${mangaId}/relation`;
    const body = await this.http.get(`${API_BASE}${path}`, { headers: this.buildHeaders() });
    const parsed = JSON.parse(body) as Record<string, object[]>;
    const data = parsed['data'] ?? [];
    const ids: string[] = [];
    for (let i = 0; i < data.length; i++) {
      const entry = data[i] as Record<string, object[]>;
      const relationships = entry['relationships'] ?? [];
      if (relationships.length > 0) {
        const rel = relationships[0] as Record<string, string>;
        const id = rel['id'] ?? '';
        if (id.length > 0) {
          ids.push(id);
        }
      }
    }
    return ids;
  }

  async fetchMangasByIds(
    ids: string[]
  ): Promise<MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>> {
    if (ids.length === 0) {
      return {
        result: 'ok',
        response: 'collection',
        data: [],
        limit: 0,
        offset: 0,
        total: 0
      };
    }
    const parts: string[] = [
      `limit=${ids.length}`,
      'includes[]=cover_art',
      'includes[]=author'
    ];
    for (let i = 0; i < ids.length; i++) {
      parts.push(`ids[]=${encodeURIComponent(ids[i])}`);
    }
    const path = `/manga?${parts.join('&')}`;
    const body = await this.http.get(`${API_BASE}${path}`, { headers: this.buildHeaders() });
    return JSON.parse(body) as MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>;
  }

  static mangaWebUrl(mangaId: string): string {
    return `${MANGA_WEB_BASE}/title/${mangaId}`;
  }

  async fetchChapterPages(chapterId: string): Promise<string[]> {
    const body = await this.http.get(`${API_BASE}/at-home/server/${chapterId}`, {
      headers: this.buildHeaders()
    });
    const wrapped = JSON.parse(body) as MangaDexAtHomeResponse;
    const base = wrapped.baseUrl;
    const hash = wrapped.chapter.hash;
    const files = wrapped.chapter.dataSaver.length > 0 ?
      wrapped.chapter.dataSaver : wrapped.chapter.data;
    const urls: string[] = [];
    for (let i = 0; i < files.length; i++) {
      urls.push(`${base}/data-saver/${hash}/${files[i]}`);
    }
    return urls;
  }

  static extractMangaId(comicUrl: string): string {
    const prefix = '/manga/';
    if (comicUrl.startsWith(prefix)) {
      return comicUrl.substring(prefix.length);
    }
    return comicUrl;
  }

  static extractChapterId(chapterUrl: string): string {
    const marker = '/chapter/';
    const idx = chapterUrl.indexOf(marker);
    if (idx >= 0) {
      return chapterUrl.substring(idx + marker.length);
    }
    return chapterUrl;
  }

  static pickLocalizedText(map: Record<string, string> | undefined, preferred: string[] = ['en', 'zh', 'ja']): string {
    if (map === undefined) {
      return '';
    }
    for (let i = 0; i < preferred.length; i++) {
      const value = map[preferred[i]];
      if (value !== undefined && value.length > 0) {
        return value;
      }
    }
    const keys = Object.keys(map);
    for (let i = 0; i < keys.length; i++) {
      const value = map[keys[i]];
      if (value.length > 0) {
        return value;
      }
    }
    return '';
  }

  static resolveCoverUrl(
    mangaId: string,
    entity: MangaDexEntity<MangaDexMangaAttributes>,
    included?: MangaDexEntity<MangaDexCoverAttributes>[]
  ): string {
    const rels = entity.relationships ?? [];
    for (let i = 0; i < rels.length; i++) {
      if (rels[i].type === 'cover_art' && included !== undefined) {
        for (let j = 0; j < included.length; j++) {
          if (included[j].id === rels[i].id) {
            const fileName = included[j].attributes?.fileName ?? '';
            if (fileName.length > 0) {
              return `${COVER_BASE}/${mangaId}/${fileName}`;
            }
          }
        }
      }
    }
    return '';
  }

  static resolveAuthors(
    entity: MangaDexEntity<MangaDexMangaAttributes>,
    included?: MangaDexEntity<MangaDexAuthorAttributes>[]
  ): string {
    const names: string[] = [];
    const rels = entity.relationships ?? [];
    for (let i = 0; i < rels.length; i++) {
      if (rels[i].type === 'author' && included !== undefined) {
        for (let j = 0; j < included.length; j++) {
          if (included[j].id === rels[i].id) {
            const name = included[j].attributes?.name ?? '';
            if (name.length > 0) {
              names.push(name);
            }
          }
        }
      }
    }
    return names.join(', ');
  }

  private async fetchMangaList(
    page: number,
    orderField: string
  ): Promise<MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>> {
    const parts = this.buildMangaQuery(page);
    parts.push(`order[${orderField}]=desc`);
    return await this.requestMangaListWithParts(parts);
  }

  private buildMangaQuery(page: number): string[] {
    const parts: string[] = [
      `limit=${PAGE_SIZE}`,
      `offset=${Math.max(0, page - 1) * PAGE_SIZE}`,
      'includes[]=cover_art',
      'includes[]=author'
    ];
    for (let i = 0; i < CONTENT_RATINGS_SAFE.length; i++) {
      parts.push(`contentRating[]=${CONTENT_RATINGS_SAFE[i]}`);
    }
    return parts;
  }

  private async requestMangaListWithParts(
    parts: string[]
  ): Promise<MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>> {
    const path = `/manga?${parts.join('&')}`;
    const body = await this.http.get(`${API_BASE}${path}`, { headers: this.buildHeaders() });
    return JSON.parse(body) as MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>;
  }

  private buildHeaders(): Record<string, string> {
    return {
      'User-Agent': 'TachiyomiOH/0.1.0 (HarmonyOS; MangaDex API client)'
    };
  }
}
