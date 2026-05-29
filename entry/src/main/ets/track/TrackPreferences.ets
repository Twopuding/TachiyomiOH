import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { TrackIds } from '../model/TrackConstants';

const PREFS_NAME = 'track_prefs';
const KEY_MAL_TOKEN = 'mal_oauth';
const KEY_ANILIST_TOKEN = 'anilist_oauth';
const KEY_MAL_USER = 'mal_username';
const KEY_ANILIST_USER = 'anilist_username';
const KEY_KITSU_TOKEN = 'kitsu_oauth';
const KEY_KITSU_USER = 'kitsu_user_id';

export interface MalOAuthToken {
  tokenType: string;
  refreshToken: string;
  accessToken: string;
  expiresIn: number;
  createdAt: number;
}

export interface AnilistOAuthToken {
  accessToken: string;
  tokenType: string;
  expires: number;
  expiresIn: number;
}

export interface KitsuOAuthToken {
  accessToken: string;
  refreshToken: string;
  tokenType: string;
  expiresIn: number;
  createdAt: number;
}

export class TrackPreferences {
  private static instance: TrackPreferences | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;

  static getInstance(): TrackPreferences {
    if (TrackPreferences.instance === null) {
      TrackPreferences.instance = new TrackPreferences();
    }
    return TrackPreferences.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    this.initPromise = preferences.getPreferences(context, PREFS_NAME).then((p) => {
      this.prefs = p;
    });
    return this.initPromise;
  }

  async getMalToken(): Promise<MalOAuthToken | null> {
    return this.loadJson<MalOAuthToken>(KEY_MAL_TOKEN);
  }

  async setMalToken(token: MalOAuthToken | null): Promise<void> {
    await this.saveJson(KEY_MAL_TOKEN, token);
  }

  async getAnilistToken(): Promise<AnilistOAuthToken | null> {
    return this.loadJson<AnilistOAuthToken>(KEY_ANILIST_TOKEN);
  }

  async setAnilistToken(token: AnilistOAuthToken | null): Promise<void> {
    await this.saveJson(KEY_ANILIST_TOKEN, token);
  }

  async getKitsuToken(): Promise<KitsuOAuthToken | null> {
    return this.loadJson<KitsuOAuthToken>(KEY_KITSU_TOKEN);
  }

  async setKitsuToken(token: KitsuOAuthToken | null): Promise<void> {
    await this.saveJson(KEY_KITSU_TOKEN, token);
  }

  async getUsername(syncId: number): Promise<string> {
    const key = TrackPreferences.userKey(syncId);
    await this.ensureReady();
    if (this.prefs === null) {
      return '';
    }
    return await this.prefs.get(key, '') as string;
  }

  async setUsername(syncId: number, username: string): Promise<void> {
    const key = TrackPreferences.userKey(syncId);
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(key, username);
      await this.prefs.flush();
    }
  }

  isMalExpired(token: MalOAuthToken): boolean {
    const adjusted = token.expiresIn - 60;
    const nowSec = Math.floor(Date.now() / 1000);
    return token.createdAt + adjusted < nowSec;
  }

  isAnilistExpired(token: AnilistOAuthToken): boolean {
    return Date.now() > token.expires;
  }

  private async loadJson<T>(key: string): Promise<T | null> {
    await this.ensureReady();
    if (this.prefs === null) {
      return null;
    }
    const raw = await this.prefs.get(key, '') as string;
    if (raw.length === 0) {
      return null;
    }
    try {
      return JSON.parse(raw) as T;
    } catch (_err) {
      return null;
    }
  }

  private async saveJson(key: string, value: object | null): Promise<void> {
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(key, value === null ? '' : JSON.stringify(value));
      await this.prefs.flush();
    }
  }

  private static userKey(syncId: number): string {
    if (syncId === TrackIds.MYANIMELIST) {
      return KEY_MAL_USER;
    }
    if (syncId === TrackIds.KITSU) {
      return KEY_KITSU_USER;
    }
    return KEY_ANILIST_USER;
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('TrackPreferences not initialized');
    }
  }
}
