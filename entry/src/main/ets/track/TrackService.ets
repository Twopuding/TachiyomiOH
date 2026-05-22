import { common, Want } from '@kit.AbilityKit';
import { MangaDatabase } from '../database/MangaDatabase';
import { MangaTrack, TrackSearchResult, createMangaTrack } from '../model/MangaTrack';
import { TrackIds, trackerDisplayName } from '../model/TrackConstants';
import { MalTracker } from './MalTracker';
import { AnilistTracker } from './AnilistTracker';
import { TrackPreferences } from './TrackPreferences';

export interface TrackerLoginState {
  syncId: number;
  name: string;
  loggedIn: boolean;
  username: string;
}

export class TrackService {
  private static instance: TrackService | null = null;
  private readonly database: MangaDatabase = MangaDatabase.getInstance();
  private readonly mal: MalTracker = new MalTracker();
  private readonly anilist: AnilistTracker = new AnilistTracker();
  private readonly prefs: TrackPreferences = TrackPreferences.getInstance();

  static getInstance(): TrackService {
    if (TrackService.instance === null) {
      TrackService.instance = new TrackService();
    }
    return TrackService.instance;
  }

  async init(context: common.Context): Promise<void> {
    await this.prefs.init(context);
  }

  async getLoginStates(): Promise<TrackerLoginState[]> {
    const malUser = await this.prefs.getUsername(TrackIds.MYANIMELIST);
    const aniUser = await this.prefs.getUsername(TrackIds.ANILIST);
    return [
      {
        syncId: TrackIds.MYANIMELIST,
        name: trackerDisplayName(TrackIds.MYANIMELIST),
        loggedIn: await this.mal.isLoggedIn(),
        username: malUser
      },
      {
        syncId: TrackIds.ANILIST,
        name: trackerDisplayName(TrackIds.ANILIST),
        loggedIn: await this.anilist.isLoggedIn(),
        username: aniUser
      }
    ];
  }

  getAuthUrl(syncId: number): string {
    if (syncId === TrackIds.MYANIMELIST) {
      return MalTracker.authUrl();
    }
    return AnilistTracker.authUrl();
  }

  async openLoginInBrowser(context: common.Context, syncId: number): Promise<void> {
    const uiContext = context as common.UIAbilityContext;
    const want: Want = {
      action: 'ohos.want.action.viewData',
      uri: this.getAuthUrl(syncId),
      entities: ['entity.system.browsable']
    };
    await uiContext.startAbility(want);
  }

  async handleOAuthRedirect(uri: string): Promise<void> {
    try {
      const parsed = uri.replace('mihon://', '');
      const hostEnd = parsed.indexOf('?');
      const fragmentEnd = parsed.indexOf('#');
      const host = hostEnd >= 0 ? parsed.substring(0, hostEnd) :
        (fragmentEnd >= 0 ? parsed.substring(0, fragmentEnd) : parsed);
      const paramStr = hostEnd >= 0 ? parsed.substring(hostEnd + 1) :
        (fragmentEnd >= 0 ? parsed.substring(fragmentEnd + 1) : '');
      const params = TrackService.parseParams(paramStr);
      if (host === 'myanimelist-auth' && params['code'] !== undefined) {
        await this.mal.loginWithCode(params['code']);
      } else if (host === 'anilist-auth' && params['access_token'] !== undefined) {
        await this.anilist.loginWithToken(params['access_token']);
      }
    } catch (_err) {
      // OAuth errors are surfaced on next settings visit
    }
  }

  async logout(syncId: number): Promise<void> {
    if (syncId === TrackIds.MYANIMELIST) {
      await this.mal.logout();
    } else if (syncId === TrackIds.ANILIST) {
      await this.anilist.logout();
    }
  }

  async getTracksForManga(mangaId: number): Promise<MangaTrack[]> {
    return await this.database.getTracksByMangaId(mangaId);
  }

  async search(syncId: number, query: string): Promise<TrackSearchResult[]> {
    if (syncId === TrackIds.MYANIMELIST) {
      return await this.mal.search(query);
    }
    return await this.anilist.search(query);
  }

  async bindManga(
    mangaId: number,
    mangaTitle: string,
    result: TrackSearchResult,
    hasReadChapters: boolean
  ): Promise<MangaTrack> {
    let track = createMangaTrack(0, mangaId, result.syncId, result.remoteId, result.title);
    track.totalChapters = result.totalChapters;
    track.remoteUrl = result.remoteUrl;
    if (track.title.length === 0) {
      track.title = mangaTitle;
    }
    if (result.syncId === TrackIds.MYANIMELIST) {
      track = await this.mal.bindTrack(track, hasReadChapters);
    } else {
      track = await this.anilist.bindTrack(track, hasReadChapters);
    }
    return await this.database.upsertTrack(track);
  }

  async removeTrack(mangaId: number, syncId: number): Promise<void> {
    await this.database.deleteTrack(mangaId, syncId);
  }

  async syncAfterChapterRead(mangaId: number, chapterNumber: number): Promise<void> {
    const tracks = await this.database.getTracksByMangaId(mangaId);
    for (let i = 0; i < tracks.length; i++) {
      const t = tracks[i];
      if (chapterNumber > t.lastChapterRead) {
        t.lastChapterRead = chapterNumber;
      }
      try {
        if (t.syncId === TrackIds.MYANIMELIST && await this.mal.isLoggedIn()) {
          await this.mal.updateAfterRead(t, true);
        } else if (t.syncId === TrackIds.ANILIST && await this.anilist.isLoggedIn()) {
          await this.anilist.updateAfterRead(t, true);
        }
        await this.database.upsertTrack(t);
      } catch (_err) {
        // Non-fatal: reading progress is saved locally regardless
      }
    }
  }

  private static parseParams(paramStr: string): Record<string, string> {
    const map: Record<string, string> = {};
    if (paramStr.length === 0) {
      return map;
    }
    const parts = paramStr.split('&');
    for (let i = 0; i < parts.length; i++) {
      const pair = parts[i].split('=');
      if (pair.length >= 1 && pair[0].length > 0) {
        map[decodeURIComponent(pair[0])] = decodeURIComponent(pair[1] ?? '');
      }
    }
    return map;
  }
}
