import { HttpClient } from '../network/HttpClient';
import { Manga } from '../model/Manga';
import { MangaTrack } from '../model/MangaTrack';
import { RecommendItem } from '../model/RecommendItem';
import { TrackIds } from '../model/TrackConstants';
import { MangaDexSource } from '../source/mangadex/MangaDexSource';
import { SourceIds } from '../source/SourceIds';
import { MalOAuthToken, TrackPreferences } from '../track/TrackPreferences';

export class RecommendationSection {
  name: string = '';
  items: RecommendItem[] = [];
  error: string = '';
}

/**
 * Tracker-based manga recommendations (AniList / MAL).
 * @see TachiyomiSY exh/recs/sources/AniListPagingSource.kt, MyAnimeListPagingSource.kt
 */
export class RecommendationService {
  private static instance: RecommendationService | null = null;
  private readonly http: HttpClient = HttpClient.getInstance();
  private readonly prefs: TrackPreferences = TrackPreferences.getInstance();
  private readonly mangaDex: MangaDexSource = new MangaDexSource();

  static getInstance(): RecommendationService {
    if (RecommendationService.instance === null) {
      RecommendationService.instance = new RecommendationService();
    }
    return RecommendationService.instance;
  }

  async fetchSections(manga: Manga, tracks: MangaTrack[]): Promise<RecommendationSection[]> {
    const sections: RecommendationSection[] = [];
    if (manga.sourceId === SourceIds.MANGADEX && manga.url.length > 0) {
      const mdSection = new RecommendationSection();
      mdSection.name = 'MangaDex';
      try {
        mdSection.items = await this.mangaDex.fetchRecommendations(manga.url);
      } catch (err) {
        mdSection.error = err instanceof Error ? err.message : String(err);
      }
      sections.push(mdSection);
    }
    const anilistTrack = this.findTrack(tracks, TrackIds.ANILIST);
    const malTrack = this.findTrack(tracks, TrackIds.MYANIMELIST);
    if (await this.isAnilistLoggedIn()) {
      const section = new RecommendationSection();
      section.name = 'AniList';
      try {
        section.items = await this.fetchAnilist(manga.title, anilistTrack?.remoteId ?? 0);
      } catch (err) {
        section.error = err instanceof Error ? err.message : String(err);
      }
      sections.push(section);
    }
    if (await this.isMalLoggedIn()) {
      const section = new RecommendationSection();
      section.name = 'MyAnimeList';
      try {
        section.items = await this.fetchMal(manga.title, malTrack?.remoteId ?? 0);
      } catch (err) {
        section.error = err instanceof Error ? err.message : String(err);
      }
      sections.push(section);
    }
    return sections;
  }

  private findTrack(tracks: MangaTrack[], syncId: number): MangaTrack | null {
    for (let i = 0; i < tracks.length; i++) {
      if (tracks[i].syncId === syncId) {
        return tracks[i];
      }
    }
    return null;
  }

  private async isAnilistLoggedIn(): Promise<boolean> {
    const user = await this.prefs.getUsername(TrackIds.ANILIST);
    const token = await this.prefs.getAnilistToken();
    return user.length > 0 && token !== null && !this.prefs.isAnilistExpired(token);
  }

  private async isMalLoggedIn(): Promise<boolean> {
    const user = await this.prefs.getUsername(TrackIds.MYANIMELIST);
    const token = await this.prefs.getMalToken();
    return user.length > 0 && token !== null;
  }

  private async fetchAnilist(title: string, remoteId: number): Promise<RecommendItem[]> {
    const token = await this.ensureAnilistToken();
    const query = remoteId > 0 ?
      `query Recommendations($id: Int!) {
        Media(id: $id) {
          recommendations(sort: RATING_DESC) {
            edges { node { mediaRecommendation {
              title { userPreferred }
              coverImage { large }
              siteUrl
            } } }
          }
        }
      }` :
      `query Recommendations($search: String!) {
        Page(perPage: 1) {
          media(search: $search, type: MANGA) {
            recommendations(sort: RATING_DESC) {
              edges { node { mediaRecommendation {
                title { userPreferred }
                coverImage { large }
                siteUrl
              } } }
            }
          }
        }
      }`;
    const variables: Record<string, number | string> = remoteId > 0 ?
      { 'id': remoteId } : { 'search': title };
    const body = JSON.stringify({ query, variables });
    const raw = await this.http.postJson('https://graphql.anilist.co/', body, {
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      }
    });
    return this.parseAnilistRecommendations(raw, remoteId > 0);
  }

  private parseAnilistRecommendations(raw: string, byId: boolean): RecommendItem[] {
    const parsed = JSON.parse(raw) as Record<string, object>;
    const data = parsed['data'] as Record<string, object>;
    let edges: object[] = [];
    if (byId) {
      const media = data['Media'] as Record<string, object>;
      const rec = media['recommendations'] as Record<string, object[]>;
      edges = rec['edges'] as object[];
    } else {
      const page = data['Page'] as Record<string, object[]>;
      const mediaArr = page['media'] as object[];
      if (mediaArr.length === 0) {
        return [];
      }
      const media0 = mediaArr[0] as Record<string, object>;
      const rec = media0['recommendations'] as Record<string, object[]>;
      edges = rec['edges'] as object[];
    }
    const items: RecommendItem[] = [];
    for (let i = 0; i < edges.length; i++) {
      const edge = edges[i] as Record<string, object>;
      const node = edge['node'] as Record<string, object>;
      const recMedia = node['mediaRecommendation'] as Record<string, object>;
      const item = new RecommendItem();
      const titleObj = recMedia['title'] as Record<string, string>;
      item.title = titleObj['userPreferred'] ?? '';
      const cover = recMedia['coverImage'] as Record<string, string>;
      item.coverUrl = cover['large'] ?? '';
      item.url = String(recMedia['siteUrl'] ?? '');
      item.sourceName = 'AniList';
      if (item.title.length > 0) {
        items.push(item);
      }
    }
    return items;
  }

  private async fetchMal(title: string, remoteId: number): Promise<RecommendItem[]> {
    const token = await this.ensureMalToken();
    let mangaId = remoteId;
    if (mangaId <= 0) {
      const searchUrl =
        `${'https://api.myanimelist.net/v2/manga'}?q=${encodeURIComponent(title)}&limit=1&fields=id`;
      const searchRaw = await this.http.get(searchUrl, {
        headers: { 'Authorization': `Bearer ${token.accessToken}` }
      });
      const searchParsed = JSON.parse(searchRaw) as Record<string, object[]>;
      const data = searchParsed['data'];
      if (data === undefined || data.length === 0) {
        return [];
      }
      const node = data[0] as Record<string, object>;
      mangaId = Number(node['id'] ?? 0);
    }
    if (mangaId <= 0) {
      return [];
    }
    const url =
      `https://api.myanimelist.net/v2/manga/${mangaId}/recommendations?fields=manga{title,main_picture}`;
    const raw = await this.http.get(url, {
      headers: { 'Authorization': `Bearer ${token.accessToken}` }
    });
    const parsed = JSON.parse(raw) as Record<string, object[]>;
    const data = parsed['data'] ?? [];
    const items: RecommendItem[] = [];
    for (let i = 0; i < data.length; i++) {
      const entry = data[i] as Record<string, object>;
      const recManga = entry['manga'] as Record<string, object>;
      const item = new RecommendItem();
      item.title = String(recManga['title'] ?? '');
      const pic = recManga['main_picture'] as Record<string, string>;
      item.coverUrl = pic['medium'] ?? pic['large'] ?? '';
      item.sourceName = 'MyAnimeList';
      if (item.title.length > 0) {
        items.push(item);
      }
    }
    return items;
  }

  private async ensureAnilistToken(): Promise<string> {
    const token = await this.prefs.getAnilistToken();
    if (token === null || this.prefs.isAnilistExpired(token)) {
      throw new Error('请先登录 AniList');
    }
    return token.accessToken;
  }

  private async ensureMalToken(): Promise<MalOAuthToken> {
    const token = await this.prefs.getMalToken();
    if (token === null) {
      throw new Error('请先登录 MyAnimeList');
    }
    return token;
  }
}
