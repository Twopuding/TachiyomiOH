import { HttpClient } from '../network/HttpClient';
import { MangaTrack, TrackSearchResult } from '../model/MangaTrack';
import { TrackIds, TrackStatus } from '../model/TrackConstants';
import { AnilistOAuthToken, TrackPreferences } from './TrackPreferences';

const CLIENT_ID = '16329';
const API_URL = 'https://graphql.anilist.co/';
const AUTH_URL = 'https://anilist.co/api/v2/oauth/authorize';

export class AnilistTracker {
  private readonly http: HttpClient = HttpClient.getInstance();
  private readonly prefs: TrackPreferences = TrackPreferences.getInstance();

  static authUrl(): string {
    return `${AUTH_URL}?client_id=${CLIENT_ID}&response_type=token`;
  }

  async loginWithToken(accessToken: string): Promise<string> {
    const token: AnilistOAuthToken = {
      accessToken,
      tokenType: 'Bearer',
      expires: Date.now() + 31536000000,
      expiresIn: 31536000000
    };
    await this.prefs.setAnilistToken(token);
    const userId = await this.getCurrentUserId(token.accessToken);
    await this.prefs.setUsername(TrackIds.ANILIST, String(userId));
    return String(userId);
  }

  async logout(): Promise<void> {
    await this.prefs.setAnilistToken(null);
    await this.prefs.setUsername(TrackIds.ANILIST, '');
  }

  async isLoggedIn(): Promise<boolean> {
    const user = await this.prefs.getUsername(TrackIds.ANILIST);
    const token = await this.prefs.getAnilistToken();
    return user.length > 0 && token !== null && !this.prefs.isAnilistExpired(token);
  }

  async search(query: string): Promise<TrackSearchResult[]> {
    const token = await this.ensureAccessToken();
    const gql = `query Search($query: String) {
      Page(perPage: 30) {
        media(search: $query, type: MANGA, format_not_in: [NOVEL]) {
          id
          title { userPreferred }
          coverImage { large }
          chapters
        }
      }
    }`;
    const searchVars: AnilistGraphqlVariables = { query: query };
    const raw = await this.graphql(token, gql, searchVars);
    const parsed = JSON.parse(raw) as AnilistSearchResponse;
    const media = parsed.data?.Page?.media ?? [];
    const results: TrackSearchResult[] = [];
    for (let i = 0; i < media.length; i++) {
      const m = media[i];
      results.push({
        syncId: TrackIds.ANILIST,
        remoteId: m.id,
        title: m.title?.userPreferred ?? '',
        coverUrl: m.coverImage?.large ?? '',
        totalChapters: m.chapters ?? 0,
        remoteUrl: `https://anilist.co/manga/${m.id}`
      });
    }
    return results;
  }

  async bindTrack(track: MangaTrack, hasReadChapters: boolean): Promise<MangaTrack> {
    const token = await this.ensureAccessToken();
    const userId = parseInt(await this.prefs.getUsername(TrackIds.ANILIST), 10);
    const remote = await this.findLibManga(track, userId, token);
    if (remote !== null) {
      track.libraryId = remote.libraryId;
      track.lastChapterRead = remote.lastChapterRead;
      track.totalChapters = remote.totalChapters;
      track.status = remote.status;
      track.score = remote.score;
      if (track.status !== TrackStatus.COMPLETED && hasReadChapters &&
        track.status !== TrackStatus.REREADING_ANILIST) {
        track.status = TrackStatus.READING;
      }
      return await this.updateRemote(track, token);
    }
    track.status = hasReadChapters ? TrackStatus.READING : TrackStatus.PLAN_TO_READ_ANILIST;
    track.score = 0;
    return await this.addRemote(track, token);
  }

  async updateRemote(track: MangaTrack, accessToken?: string): Promise<MangaTrack> {
    const token = accessToken ?? await this.ensureAccessToken();
    if (track.libraryId <= 0) {
      return await this.addRemote(track, token);
    }
    const gql = `mutation Update($listId: Int, $progress: Int, $status: MediaListStatus) {
      SaveMediaListEntry(id: $listId, progress: $progress, status: $status) { id }
    }`;
    const updateVars: AnilistGraphqlVariables = {
      listId: track.libraryId,
      progress: Math.floor(track.lastChapterRead),
      status: anilistStatusToApi(track.status)
    };
    await this.graphql(token, gql, updateVars);
    return track;
  }

  async updateAfterRead(track: MangaTrack, didReadChapter: boolean): Promise<MangaTrack> {
    if (track.status !== TrackStatus.COMPLETED && didReadChapter) {
      if (track.totalChapters > 0 &&
        Math.floor(track.lastChapterRead) >= track.totalChapters) {
        track.status = TrackStatus.COMPLETED;
        track.finishDate = Date.now();
      } else if (track.status !== TrackStatus.REREADING_ANILIST) {
        track.status = TrackStatus.READING;
        if (track.lastChapterRead === 1) {
          track.startDate = Date.now();
        }
      }
    }
    return await this.updateRemote(track);
  }

  private async addRemote(track: MangaTrack, token: string): Promise<MangaTrack> {
    const gql = `mutation Add($mangaId: Int, $progress: Int, $status: MediaListStatus) {
      SaveMediaListEntry(mediaId: $mangaId, progress: $progress, status: $status) { id }
    }`;
    const addVars: AnilistGraphqlVariables = {
      mangaId: track.remoteId,
      progress: Math.floor(track.lastChapterRead),
      status: anilistStatusToApi(track.status)
    };
    const raw = await this.graphql(token, gql, addVars);
    const parsed = JSON.parse(raw) as AnilistAddResponse;
    track.libraryId = parsed.data?.SaveMediaListEntry?.id ?? 0;
    return track;
  }

  private async findLibManga(track: MangaTrack, userId: number, token: string): Promise<MangaTrack | null> {
    const gql = `query Find($id: Int!, $mangaId: Int!) {
      Page {
        mediaList(userId: $id, type: MANGA, mediaId: $mangaId) {
          id
          status
          progress
          score(format: POINT_100)
          media { id chapters title { userPreferred } }
        }
      }
    }`;
    const findVars: AnilistGraphqlVariables = { id: userId, mangaId: track.remoteId };
    const raw = await this.graphql(token, gql, findVars);
    const parsed = JSON.parse(raw) as AnilistFindResponse;
    const entries = parsed.data?.Page?.mediaList ?? [];
    if (entries.length === 0) {
      return null;
    }
    const entry = entries[0];
    track.libraryId = entry.id;
    track.lastChapterRead = entry.progress ?? 0;
    track.score = entry.score ?? 0;
    track.status = anilistApiToStatus(entry.status);
    track.totalChapters = entry.media?.chapters ?? 0;
    track.title = entry.media?.title?.userPreferred ?? track.title;
    return track;
  }

  private async getCurrentUserId(token: string): Promise<number> {
    const gql = 'query { Viewer { id } }';
    const emptyVars: AnilistGraphqlVariables = {};
    const raw = await this.graphql(token, gql, emptyVars);
    const parsed = JSON.parse(raw) as AnilistViewerResponse;
    return parsed.data?.Viewer?.id ?? 0;
  }

  private async ensureAccessToken(): Promise<string> {
    const oauth = await this.prefs.getAnilistToken();
    if (oauth === null || this.prefs.isAnilistExpired(oauth)) {
      throw new Error('AniList 未登录');
    }
    return oauth.accessToken;
  }

  private async graphql(token: string, query: string, variables: AnilistGraphqlVariables): Promise<string> {
    const bodyObj: AnilistGraphqlRequest = { query: query, variables: variables };
    const body = JSON.stringify(bodyObj);
    return await this.http.postJson(API_URL, body, {
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json',
        'Accept': 'application/json'
      }
    });
  }
}

function anilistStatusToApi(status: number): string {
  switch (status) {
    case TrackStatus.READING:
      return 'CURRENT';
    case TrackStatus.COMPLETED:
      return 'COMPLETED';
    case TrackStatus.ON_HOLD:
      return 'PAUSED';
    case TrackStatus.DROPPED:
      return 'DROPPED';
    case TrackStatus.PLAN_TO_READ_ANILIST:
      return 'PLANNING';
    case TrackStatus.REREADING_ANILIST:
      return 'REPEATING';
    default:
      return 'CURRENT';
  }
}

function anilistApiToStatus(status: string | undefined): number {
  switch (status) {
    case 'COMPLETED':
      return TrackStatus.COMPLETED;
    case 'PAUSED':
      return TrackStatus.ON_HOLD;
    case 'DROPPED':
      return TrackStatus.DROPPED;
    case 'PLANNING':
      return TrackStatus.PLAN_TO_READ_ANILIST;
    case 'REPEATING':
      return TrackStatus.REREADING_ANILIST;
    default:
      return TrackStatus.READING;
  }
}

interface AnilistGraphqlVariables {
  query?: string;
  listId?: number;
  progress?: number;
  status?: string;
  mangaId?: number;
  id?: number;
}

interface AnilistGraphqlRequest {
  query: string;
  variables: AnilistGraphqlVariables;
}

interface AnilistTitle {
  userPreferred?: string;
}

interface AnilistCoverImage {
  large?: string;
}

interface AnilistMedia {
  id: number;
  chapters?: number;
  title?: AnilistTitle;
  coverImage?: AnilistCoverImage;
}

interface AnilistSearchPage {
  media?: AnilistMedia[];
}

interface AnilistSearchData {
  Page?: AnilistSearchPage;
}

interface AnilistSearchResponse {
  data?: AnilistSearchData;
}

interface AnilistListPage {
  mediaList?: AnilistListEntry[];
}

interface AnilistFindData {
  Page?: AnilistListPage;
}

interface AnilistFindResponse {
  data?: AnilistFindData;
}

interface AnilistSaveEntry {
  id: number;
}

interface AnilistSaveData {
  SaveMediaListEntry?: AnilistSaveEntry;
}

interface AnilistAddResponse {
  data?: AnilistSaveData;
}

interface AnilistViewer {
  id: number;
}

interface AnilistViewerData {
  Viewer?: AnilistViewer;
}

interface AnilistViewerResponse {
  data?: AnilistViewerData;
}

interface AnilistListEntry {
  id: number;
  status?: string;
  progress?: number;
  score?: number;
  media?: AnilistMedia;
}
