import { common, Want } from '@kit.AbilityKit';
import { MangaDatabase } from '../database/MangaDatabase';
import { MangaTrack, TrackSearchResult, createMangaTrack } from '../model/MangaTrack';
import { TrackIds, TrackStatus, trackerDisplayName } from '../model/TrackConstants';
import { MalTracker } from './MalTracker';
import { AnilistTracker } from './AnilistTracker';
import { KitsuTracker } from './KitsuTracker';
import { KitsuStatus } from '../model/TrackConstants';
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
  private readonly kitsu: KitsuTracker = new KitsuTracker();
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
    const kitsuUser = await this.prefs.getUsername(TrackIds.KITSU);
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
      },
      {
        syncId: TrackIds.KITSU,
        name: trackerDisplayName(TrackIds.KITSU),
        loggedIn: await this.kitsu.isLoggedIn(),
        username: kitsuUser
      }
    ];
  }

  getAuthUrl(syncId: number): string {
    if (syncId === TrackIds.MYANIMELIST) {
      return MalTracker.authUrl();
    }
    if (syncId === TrackIds.ANILIST) {
      return AnilistTracker.authUrl();
    }
    return '';
  }

  async loginKitsu(username: string, password: string): Promise<void> {
    await this.kitsu.login(username, password);
  }

  async openLoginInBrowser(context: common.Context, syncId: number): Promise<void> {
    if (syncId === TrackIds.KITSU) {
      throw new Error('Kitsu 请使用账号密码登录');
    }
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
    } else if (syncId === TrackIds.KITSU) {
      await this.kitsu.logout();
    }
  }

  async getTracksForManga(mangaId: number): Promise<MangaTrack[]> {
    return await this.database.getTracksByMangaId(mangaId);
  }

  static trackStatusLabel(syncId: number, status: number): string {
    if (syncId === TrackIds.MYANIMELIST) {
      if (status === TrackStatus.READING) {
        return 'reading';
      }
      if (status === TrackStatus.COMPLETED) {
        return 'completed';
      }
      if (status === TrackStatus.ON_HOLD) {
        return 'on hold';
      }
      if (status === TrackStatus.DROPPED) {
        return 'dropped';
      }
      if (status === TrackStatus.PLAN_TO_READ_MAL) {
        return 'plan to read';
      }
      if (status === TrackStatus.REREADING_MAL) {
        return 'rereading';
      }
    }
    if (syncId === TrackIds.KITSU) {
      if (status === KitsuStatus.READING) {
        return 'reading';
      }
      if (status === KitsuStatus.COMPLETED) {
        return 'completed';
      }
      if (status === KitsuStatus.ON_HOLD) {
        return 'on hold';
      }
      if (status === KitsuStatus.DROPPED) {
        return 'dropped';
      }
      if (status === KitsuStatus.PLAN_TO_READ) {
        return 'plan to read';
      }
    }
    if (syncId === TrackIds.ANILIST) {
      if (status === TrackStatus.READING) {
        return 'reading';
      }
      if (status === TrackStatus.COMPLETED) {
        return 'completed';
      }
      if (status === TrackStatus.ON_HOLD) {
        return 'on hold';
      }
      if (status === TrackStatus.DROPPED) {
        return 'dropped';
      }
      if (status === TrackStatus.PLAN_TO_READ_ANILIST) {
        return 'planning';
      }
      if (status === TrackStatus.REREADING_ANILIST) {
        return 'rereading';
      }
    }
    return '';
  }

  async search(syncId: number, query: string): Promise<TrackSearchResult[]> {
    if (syncId === TrackIds.MYANIMELIST) {
      return await this.mal.search(query);
    }
    if (syncId === TrackIds.KITSU) {
      return await this.kitsu.search(query);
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
    } else if (result.syncId === TrackIds.KITSU) {
      track = await this.kitsu.bindTrack(track, hasReadChapters);
    } else {
      track = await this.anilist.bindTrack(track, hasReadChapters);
    }
    return await this.database.upsertTrack(track);
  }

  async removeTrack(mangaId: number, syncId: number): Promise<void> {
    await this.database.deleteTrack(mangaId, syncId);
  }

  /** Re-bind existing track row to another manga (source migration). */
  async upsertTrackForMigration(track: MangaTrack): Promise<void> {
    await this.database.upsertTrack(track);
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
        } else if (t.syncId === TrackIds.KITSU && await this.kitsu.isLoggedIn()) {
          await this.kitsu.updateAfterRead(t, true);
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
