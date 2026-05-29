import { HttpClient } from '../network/HttpClient';
import { MangaTrack, TrackSearchResult } from '../model/MangaTrack';
import { KitsuStatus, TrackIds } from '../model/TrackConstants';
import { KitsuOAuthToken, TrackPreferences } from './TrackPreferences';

const CLIENT_ID = 'dd031b32d2f56c990b1425efe6c42ad847e7fe3ab46bf1299f05ecd856bdb7dd';
const CLIENT_SECRET = '54d7307928f63414defd96399fc31ba847961ceaecef3a5fd93144e960c0e151';
const BASE_URL = 'https://kitsu.app/api/edge/';
const LOGIN_URL = 'https://kitsu.app/api/oauth/token';
const ALGOLIA_KEY_URL = 'https://kitsu.app/api/edge/algolia-keys/media/';
const ALGOLIA_APP_ID = 'AWQO5J657S';
const ALGOLIA_URL = `https://${ALGOLIA_APP_ID}-dsn.algolia.net/1/indexes/production_media/query/`;
const VND_JSON = 'application/vnd.api+json';

/**
 * @see TachiyomiSY eu/kanade/tachiyomi/data/track/kitsu/Kitsu.kt
 */
export class KitsuTracker {
  private readonly http: HttpClient = HttpClient.getInstance();
  private readonly prefs: TrackPreferences = TrackPreferences.getInstance();

  async login(username: string, password: string): Promise<string> {
    const body = [
      `username=${encodeURIComponent(username)}`,
      `password=${encodeURIComponent(password)}`,
      'grant_type=password',
      `client_id=${CLIENT_ID}`,
      `client_secret=${CLIENT_SECRET}`
    ].join('&');
    const raw = await this.http.postForm(LOGIN_URL, body);
    const parsed = JSON.parse(raw) as Record<string, string | number>;
    const token: KitsuOAuthToken = {
      accessToken: String(parsed['access_token'] ?? ''),
      refreshToken: String(parsed['refresh_token'] ?? ''),
      tokenType: String(parsed['token_type'] ?? 'Bearer'),
      expiresIn: Number(parsed['expires_in'] ?? 0),
      createdAt: Math.floor(Date.now() / 1000)
    };
    await this.prefs.setKitsuToken(token);
    const userId = await this.getCurrentUserId(token.accessToken);
    await this.prefs.setUsername(TrackIds.KITSU, userId);
    return userId;
  }

  async logout(): Promise<void> {
    await this.prefs.setKitsuToken(null);
    await this.prefs.setUsername(TrackIds.KITSU, '');
  }

  async isLoggedIn(): Promise<boolean> {
    const user = await this.prefs.getUsername(TrackIds.KITSU);
    const token = await this.prefs.getKitsuToken();
    return user.length > 0 && token !== null;
  }

  async search(query: string): Promise<TrackSearchResult[]> {
    const keyRaw = await this.http.get(ALGOLIA_KEY_URL);
    const keyParsed = JSON.parse(keyRaw) as Record<string, Record<string, string>>;
    const algoliaKey = keyParsed['media']?.['key'] ?? '';
    if (algoliaKey.length === 0) {
      return [];
    }
    const filter = '&facetFilters=%5B%22kind%3Amanga%22%5D';
    const params = `query=${encodeURIComponent(query)}${filter}`;
    const payload = `{"params":"${params}"}`;
    const raw = await this.http.postJson(ALGOLIA_URL, payload, {
      headers: {
        'Content-Type': 'application/json',
        'X-Algolia-Application-Id': ALGOLIA_APP_ID,
        'X-Algolia-API-Key': algoliaKey
      }
    });
    const parsed = JSON.parse(raw) as Record<string, object[]>;
    const hits = (parsed['hits'] as object[]) ?? [];
    const results: TrackSearchResult[] = [];
    for (let i = 0; i < hits.length; i++) {
      const hit = hits[i] as Record<string, string | number | object>;
      if (String(hit['subtype'] ?? '') === 'novel') {
        continue;
      }
      const remoteId = Number(hit['id'] ?? 0);
      const poster = hit['posterImage'] as Record<string, Record<string, string>> | undefined;
      const original = poster?.['original']?.['url'] ?? '';
      results.push({
        syncId: TrackIds.KITSU,
        remoteId: remoteId,
        title: String(hit['canonicalTitle'] ?? ''),
        coverUrl: original,
        totalChapters: Number(hit['chapterCount'] ?? 0),
        remoteUrl: `https://kitsu.app/manga/${remoteId}`
      });
    }
    return results;
  }

  async bindTrack(track: MangaTrack, hasReadChapters: boolean): Promise<MangaTrack> {
    const token = await this.ensureAccessToken();
    const userId = await this.prefs.getUsername(TrackIds.KITSU);
    const remote = await this.findLibraryEntry(track.remoteId, userId, token);
    if (remote !== null) {
      track.libraryId = remote.libraryId;
      track.lastChapterRead = remote.lastChapterRead;
      track.totalChapters = remote.totalChapters;
      track.status = remote.status;
      track.score = remote.score;
      if (track.status !== KitsuStatus.COMPLETED && hasReadChapters) {
        track.status = KitsuStatus.READING;
      }
      return await this.updateRemote(track, token);
    }
    track.status = hasReadChapters ? KitsuStatus.READING : KitsuStatus.PLAN_TO_READ;
    track.score = 0;
    return await this.addRemote(track, userId, token);
  }

  async updateAfterRead(track: MangaTrack, didReadChapter: boolean): Promise<MangaTrack> {
    if (didReadChapter && track.status !== KitsuStatus.COMPLETED) {
      if (track.totalChapters > 0 && track.lastChapterRead >= track.totalChapters) {
        track.status = KitsuStatus.COMPLETED;
        track.finishDate = Date.now();
      } else {
        track.status = KitsuStatus.READING;
        if (track.lastChapterRead <= 1) {
          track.startDate = Date.now();
        }
      }
    }
    const token = await this.ensureAccessToken();
    return await this.updateRemote(track, token);
  }

  private async addRemote(track: MangaTrack, userId: string, token: string): Promise<MangaTrack> {
    const status = kitsuStatusToApi(track.status);
    const progress = Math.floor(track.lastChapterRead);
    const body =
      `{"data":{"type":"libraryEntries","attributes":{"status":"${status}","progress":${progress},"private":${track.isPrivate}},"relationships":{"user":{"data":{"id":"${userId}","type":"users"}},"media":{"data":{"id":"${track.remoteId}","type":"manga"}}}}}`;
    const raw = await this.http.postJson(`${BASE_URL}library-entries`, body, {
      headers: this.authHeaders(token)
    });
    const parsed = JSON.parse(raw) as Record<string, Record<string, string>>;
    track.libraryId = parseInt(parsed['data']?.['id'] ?? '0', 10);
    return track;
  }

  private async updateRemote(track: MangaTrack, token: string): Promise<MangaTrack> {
    if (track.libraryId <= 0) {
      return track;
    }
    const status = kitsuStatusToApi(track.status);
    const progress = Math.floor(track.lastChapterRead);
    let attrs =
      `"status":"${status}","progress":${progress},"private":${track.isPrivate}`;
    if (track.score > 0) {
      attrs = `${attrs},"ratingTwenty":${Math.round(track.score * 2)}`;
    }
    const body =
      `{"data":{"type":"library-entries","id":"${track.libraryId}","attributes":{${attrs}}}}`;
    await this.http.patch(`${BASE_URL}library-entries/${track.libraryId}`, body, {
      headers: this.authHeaders(token)
    });
    return track;
  }

  private async findLibraryEntry(
    remoteId: number,
    userId: string,
    token: string
  ): Promise<MangaTrack | null> {
    const url =
      `${BASE_URL}library-entries?filter[manga_id]=${remoteId}&filter[user_id]=${userId}&include=manga`;
    const raw = await this.http.get(url, { headers: this.authHeaders(token) });
    const parsed = JSON.parse(raw) as Record<string, object[]>;
    const data = parsed['data'] as object[] | undefined;
    if (data === undefined || data.length === 0) {
      return null;
    }
    const entry = data[0] as Record<string, object>;
    const attrs = entry['attributes'] as Record<string, string | number>;
    const libraryId = parseInt(String(entry['id'] ?? '0'), 10);
    const lastChapterRead = Number(attrs['progress'] ?? 0);
    const status = kitsuApiToStatus(String(attrs['status'] ?? ''));
    const score = Number(attrs['ratingTwenty'] ?? 0) / 2;
    return {
      id: 0,
      mangaId: 0,
      syncId: TrackIds.KITSU,
      remoteId: remoteId,
      libraryId: libraryId,
      title: '',
      lastChapterRead: lastChapterRead,
      totalChapters: 0,
      status: status,
      score: score,
      remoteUrl: '',
      startDate: 0,
      finishDate: 0,
      isPrivate: false
    };
  }

  private async getCurrentUserId(accessToken: string): Promise<string> {
    const raw = await this.http.get(`${BASE_URL}users?filter[self]=true`, {
      headers: this.authHeaders(accessToken)
    });
    const parsed = JSON.parse(raw) as Record<string, object[]>;
    const data = parsed['data'] as object[];
    const user = data[0] as Record<string, string>;
    return String(user['id'] ?? '');
  }

  private async ensureAccessToken(): Promise<string> {
    const token = await this.prefs.getKitsuToken();
    if (token === null) {
      throw new Error('请先登录 Kitsu');
    }
    const now = Math.floor(Date.now() / 1000);
    if (token.createdAt + token.expiresIn - 60 > now) {
      return token.accessToken;
    }
    const body = [
      'grant_type=refresh_token',
      `refresh_token=${encodeURIComponent(token.refreshToken)}`,
      `client_id=${CLIENT_ID}`,
      `client_secret=${CLIENT_SECRET}`
    ].join('&');
    const raw = await this.http.postForm(LOGIN_URL, body);
    const parsed = JSON.parse(raw) as Record<string, string | number>;
    const refreshed: KitsuOAuthToken = {
      accessToken: String(parsed['access_token'] ?? ''),
      refreshToken: String(parsed['refresh_token'] ?? token.refreshToken),
      tokenType: String(parsed['token_type'] ?? 'Bearer'),
      expiresIn: Number(parsed['expires_in'] ?? 0),
      createdAt: now
    };
    await this.prefs.setKitsuToken(refreshed);
    return refreshed.accessToken;
  }

  private authHeaders(token: string): Record<string, string> {
    return {
      'Authorization': `Bearer ${token}`,
      'Content-Type': VND_JSON,
      'Accept': VND_JSON
    };
  }
}

function kitsuStatusToApi(status: number): string {
  if (status === KitsuStatus.READING) {
    return 'current';
  }
  if (status === KitsuStatus.COMPLETED) {
    return 'completed';
  }
  if (status === KitsuStatus.ON_HOLD) {
    return 'on_hold';
  }
  if (status === KitsuStatus.DROPPED) {
    return 'dropped';
  }
  return 'planned';
}

function kitsuApiToStatus(api: string): number {
  if (api === 'current') {
    return KitsuStatus.READING;
  }
  if (api === 'completed') {
    return KitsuStatus.COMPLETED;
  }
  if (api === 'on_hold') {
    return KitsuStatus.ON_HOLD;
  }
  if (api === 'dropped') {
    return KitsuStatus.DROPPED;
  }
  return KitsuStatus.PLAN_TO_READ;
}
