import { HttpClient } from '../network/HttpClient';
import { MangaTrack } from '../model/MangaTrack';
import { TrackSearchResult } from '../model/MangaTrack';
import { TrackIds, TrackStatus } from '../model/TrackConstants';
import { MalOAuthToken, TrackPreferences } from './TrackPreferences';
import { PkceUtil } from './PkceUtil';

const CLIENT_ID = 'c46c9e24640a64dad5be5ca7a1a53a0f';
const BASE_OAUTH = 'https://myanimelist.net/v1/oauth2';
const BASE_API = 'https://api.myanimelist.net/v2';
const SEARCH_FIELDS =
  'id,title,synopsis,num_chapters,mean,main_picture,status,media_type,start_date';

let codeVerifier: string = '';

export class MalTracker {
  private readonly http: HttpClient = HttpClient.getInstance();
  private readonly prefs: TrackPreferences = TrackPreferences.getInstance();

  static authUrl(): string {
    codeVerifier = PkceUtil.generateCodeVerifier();
    const params = [
      `client_id=${CLIENT_ID}`,
      `code_challenge=${encodeURIComponent(codeVerifier)}`,
      'response_type=code'
    ];
    return `${BASE_OAUTH}/authorize?${params.join('&')}`;
  }

  async loginWithCode(authCode: string): Promise<string> {
    const body = [
      `client_id=${encodeURIComponent(CLIENT_ID)}`,
      `code=${encodeURIComponent(authCode)}`,
      `code_verifier=${encodeURIComponent(codeVerifier)}`,
      'grant_type=authorization_code'
    ].join('&');
    const raw = await this.http.postForm(`${BASE_OAUTH}/token`, body);
    const parsed = JSON.parse(raw) as Record<string, string | number>;
    const token: MalOAuthToken = {
      tokenType: String(parsed['token_type'] ?? 'Bearer'),
      refreshToken: String(parsed['refresh_token'] ?? ''),
      accessToken: String(parsed['access_token'] ?? ''),
      expiresIn: Number(parsed['expires_in'] ?? 0),
      createdAt: Math.floor(Date.now() / 1000)
    };
    await this.prefs.setMalToken(token);
    const username = await this.getCurrentUser(token.accessToken);
    await this.prefs.setUsername(TrackIds.MYANIMELIST, username);
    return username;
  }

  async logout(): Promise<void> {
    await this.prefs.setMalToken(null);
    await this.prefs.setUsername(TrackIds.MYANIMELIST, '');
  }

  async isLoggedIn(): Promise<boolean> {
    const user = await this.prefs.getUsername(TrackIds.MYANIMELIST);
    const token = await this.prefs.getMalToken();
    return user.length > 0 && token !== null;
  }

  async search(query: string): Promise<TrackSearchResult[]> {
    const token = await this.ensureAccessToken();
    const url =
      `${BASE_API}/manga?q=${encodeURIComponent(query.slice(0, 64))}&nsfw=true&fields=${SEARCH_FIELDS}`;
    const raw = await this.http.get(url, { headers: { 'Authorization': `Bearer ${token}` } });
    const data = JSON.parse(raw) as MalSearchResponse;
    const results: TrackSearchResult[] = [];
    if (data.data !== undefined) {
      for (let i = 0; i < data.data.length; i++) {
        const node = data.data[i].node;
        if (node.media_type !== undefined && node.media_type.includes('novel')) {
          continue;
        }
        results.push({
          syncId: TrackIds.MYANIMELIST,
          remoteId: node.id,
          title: node.title,
          coverUrl: node.main_picture?.medium ?? '',
          totalChapters: node.num_chapters ?? 0,
          remoteUrl: `https://myanimelist.net/manga/${node.id}`
        });
      }
    }
    return results;
  }

  async bindTrack(track: MangaTrack, hasReadChapters: boolean): Promise<MangaTrack> {
    const token = await this.ensureAccessToken();
    const remote = await this.findListItem(track, token);
    if (remote !== null) {
      track.lastChapterRead = remote.lastChapterRead;
      track.totalChapters = remote.totalChapters;
      track.status = remote.status;
      track.score = remote.score;
      track.startDate = remote.startDate;
      track.finishDate = remote.finishDate;
      if (track.status !== TrackStatus.COMPLETED && hasReadChapters && track.status !== TrackStatus.REREADING_MAL) {
        track.status = TrackStatus.READING;
      }
      return await this.updateRemote(track, token);
    }
    track.status = hasReadChapters ? TrackStatus.READING : TrackStatus.PLAN_TO_READ_MAL;
    track.score = 0;
    return await this.updateRemote(track, token);
  }

  async updateRemote(track: MangaTrack, accessToken?: string): Promise<MangaTrack> {
    const token = accessToken ?? await this.ensureAccessToken();
    const statusStr = malStatusToApi(track.status);
    const body = [
      `status=${encodeURIComponent(statusStr)}`,
      `is_rereading=${track.status === TrackStatus.REREADING_MAL}`,
      `score=${track.score}`,
      `num_chapters_read=${Math.floor(track.lastChapterRead)}`
    ].join('&');
    const url = `${BASE_API}/manga/${track.remoteId}/my_list_status`;
    await this.http.put(url, body, { headers: { 'Authorization': `Bearer ${token}` } });
    return track;
  }

  async updateAfterRead(track: MangaTrack, didReadChapter: boolean): Promise<MangaTrack> {
    if (track.status !== TrackStatus.COMPLETED && didReadChapter) {
      if (track.totalChapters > 0 &&
        Math.floor(track.lastChapterRead) >= track.totalChapters) {
        track.status = TrackStatus.COMPLETED;
        track.finishDate = Date.now();
      } else if (track.status !== TrackStatus.REREADING_MAL) {
        track.status = TrackStatus.READING;
        if (track.lastChapterRead === 1) {
          track.startDate = Date.now();
        }
      }
    }
    return await this.updateRemote(track);
  }

  private async findListItem(track: MangaTrack, token: string): Promise<MangaTrack | null> {
    const url =
      `${BASE_API}/manga/${track.remoteId}?fields=num_chapters,my_list_status{start_date,finish_date,status,score,num_chapters_read}`;
    const raw = await this.http.get(url, { headers: { 'Authorization': `Bearer ${token}` } });
    const parsed = JSON.parse(raw) as MalListItemResponse;
    const list = parsed.my_list_status;
    if (list === undefined || list === null) {
      if (parsed.num_chapters !== undefined) {
        track.totalChapters = parsed.num_chapters;
      }
      return null;
    }
    track.lastChapterRead = list.num_chapters_read ?? 0;
    track.score = list.score ?? 0;
    track.status = malApiToStatus(list.status);
    track.totalChapters = parsed.num_chapters ?? track.totalChapters;
    return track;
  }

  private async getCurrentUser(token: string): Promise<string> {
    const raw = await this.http.get(`${BASE_API}/users/@me`, {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    const parsed = JSON.parse(raw) as Record<string, string>;
    return parsed['name'] ?? 'MAL User';
  }

  private async ensureAccessToken(): Promise<string> {
    let oauth = await this.prefs.getMalToken();
    if (oauth === null) {
      throw new Error('MyAnimeList 未登录');
    }
    if (this.prefs.isMalExpired(oauth)) {
      oauth = await this.refreshToken(oauth);
    }
    return oauth.accessToken;
  }

  private async refreshToken(oauth: MalOAuthToken): Promise<MalOAuthToken> {
    const body = [
      `client_id=${encodeURIComponent(CLIENT_ID)}`,
      `refresh_token=${encodeURIComponent(oauth.refreshToken)}`,
      'grant_type=refresh_token'
    ].join('&');
    const raw = await this.http.postForm(`${BASE_OAUTH}/token`, body, {
      headers: { 'Authorization': `Bearer ${oauth.accessToken}` }
    });
    const parsed = JSON.parse(raw) as Record<string, string | number>;
    const refreshed: MalOAuthToken = {
      tokenType: String(parsed['token_type'] ?? oauth.tokenType),
      refreshToken: String(parsed['refresh_token'] ?? oauth.refreshToken),
      accessToken: String(parsed['access_token'] ?? oauth.accessToken),
      expiresIn: Number(parsed['expires_in'] ?? oauth.expiresIn),
      createdAt: Math.floor(Date.now() / 1000)
    };
    await this.prefs.setMalToken(refreshed);
    return refreshed;
  }
}

function malStatusToApi(status: number): string {
  switch (status) {
    case TrackStatus.READING:
    case TrackStatus.REREADING_MAL:
      return 'reading';
    case TrackStatus.COMPLETED:
      return 'completed';
    case TrackStatus.ON_HOLD:
      return 'on_hold';
    case TrackStatus.DROPPED:
      return 'dropped';
    case TrackStatus.PLAN_TO_READ_MAL:
      return 'plan_to_read';
    default:
      return 'reading';
  }
}

function malApiToStatus(status: string | undefined): number {
  switch (status) {
    case 'completed':
      return TrackStatus.COMPLETED;
    case 'on_hold':
      return TrackStatus.ON_HOLD;
    case 'dropped':
      return TrackStatus.DROPPED;
    case 'plan_to_read':
      return TrackStatus.PLAN_TO_READ_MAL;
    default:
      return TrackStatus.READING;
  }
}

interface MalMainPicture {
  medium?: string;
}

interface MalSearchNode {
  id: number;
  title: string;
  num_chapters?: number;
  media_type?: string;
  main_picture?: MalMainPicture;
}

interface MalSearchEntry {
  node: MalSearchNode;
}

interface MalSearchResponse {
  data?: MalSearchEntry[];
}

interface MalListStatus {
  status?: string;
  score?: number;
  num_chapters_read?: number;
}

interface MalListItemResponse {
  num_chapters?: number;
  my_list_status?: MalListStatus | null;
}
