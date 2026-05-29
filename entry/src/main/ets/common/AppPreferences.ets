import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREFS_NAME = 'app_prefs';
const KEY_HIDE_NSFW = 'hide_nsfw';
const KEY_LIBRARY_FILTER = 'library_view_filter';
const KEY_LIBRARY_TRACK_FILTER = 'library_track_filter';
const KEY_LATEST_SOURCES = 'latest_source_ids';
const KEY_AUTO_WEBTOON = 'auto_detect_webtoon';
const KEY_AUTO_UPDATE = 'auto_update_enabled';
const KEY_AUTO_UPDATE_INTERVAL = 'auto_update_interval_hours';

/** Dynamic library shelf filter (Phase 7). */
export enum LibraryViewFilter {
  ALL = 0,
  UNREAD = 1,
  READING = 2,
  COMPLETED = 3
}

/** Library filter by tracking service binding (Phase 7). */
export enum LibraryTrackFilter {
  ALL = 0,
  TRACKED = 1,
  UNTRACKED = 2,
  MAL = 3,
  ANILIST = 4
}

interface IdListPayload {
  ids: number[];
}

/**
 * App-wide preferences: NSFW filter, latest feed sources, library view, webtoon auto-detect.
 */
export class AppPreferences {
  private static instance: AppPreferences | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;
  /** @see TachiyomiSY SourcePreferences.showNsfwSource (default true → do not hide) */
  hideNsfw: boolean = false;
  libraryViewFilter: LibraryViewFilter = LibraryViewFilter.ALL;
  libraryTrackFilter: LibraryTrackFilter = LibraryTrackFilter.ALL;
  latestSourceIds: number[] = [];
  autoDetectWebtoon: boolean = true;
  autoUpdateEnabled: boolean = false;
  autoUpdateIntervalHours: number = 12;

  static getInstance(): AppPreferences {
    if (AppPreferences.instance === null) {
      AppPreferences.instance = new AppPreferences();
    }
    return AppPreferences.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    this.initPromise = this.doInit(context);
    return this.initPromise;
  }

  private async doInit(context: common.Context): Promise<void> {
    this.prefs = await preferences.getPreferences(context, PREFS_NAME);
    this.hideNsfw = await this.prefs.get(KEY_HIDE_NSFW, false) as boolean;
    const filterVal = await this.prefs.get(KEY_LIBRARY_FILTER, LibraryViewFilter.ALL) as number;
    this.libraryViewFilter = filterVal as LibraryViewFilter;
    const trackFilterVal = await this.prefs.get(KEY_LIBRARY_TRACK_FILTER, LibraryTrackFilter.ALL) as number;
    this.libraryTrackFilter = trackFilterVal as LibraryTrackFilter;
    this.latestSourceIds = await this.loadIdList(KEY_LATEST_SOURCES);
    this.autoDetectWebtoon = await this.prefs.get(KEY_AUTO_WEBTOON, true) as boolean;
    this.autoUpdateEnabled = await this.prefs.get(KEY_AUTO_UPDATE, false) as boolean;
    this.autoUpdateIntervalHours = await this.prefs.get(KEY_AUTO_UPDATE_INTERVAL, 12) as number;
  }

  async setHideNsfw(value: boolean): Promise<void> {
    this.hideNsfw = value;
    await this.putBool(KEY_HIDE_NSFW, value);
  }

  async setLibraryViewFilter(value: LibraryViewFilter): Promise<void> {
    this.libraryViewFilter = value;
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(KEY_LIBRARY_FILTER, value);
      await this.prefs.flush();
    }
  }

  async setLibraryTrackFilter(value: LibraryTrackFilter): Promise<void> {
    this.libraryTrackFilter = value;
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(KEY_LIBRARY_TRACK_FILTER, value);
      await this.prefs.flush();
    }
  }

  async setLatestSourceIds(ids: number[]): Promise<void> {
    this.latestSourceIds = ids.slice();
    await this.saveIdList(KEY_LATEST_SOURCES, this.latestSourceIds);
  }

  /**
   * Persist latest-feed source selection. Empty list = all picker sources on;
   * non-empty list = whitelist of enabled source ids.
   * @param pickerSourceIds Must match the sources shown in the picker UI.
   */
  async setLatestSourceSelected(sourceId: number, selected: boolean, pickerSourceIds: number[]): Promise<void> {
    if (selected) {
      if (this.latestSourceIds.length === 0) {
        return;
      }
      const idx = this.latestSourceIds.indexOf(sourceId);
      if (idx < 0) {
        this.latestSourceIds.push(sourceId);
        if (this.latestSourceIds.length >= pickerSourceIds.length) {
          this.latestSourceIds = [];
        }
      }
    } else {
      if (this.latestSourceIds.length === 0) {
        const next: number[] = [];
        for (let i = 0; i < pickerSourceIds.length; i++) {
          if (pickerSourceIds[i] !== sourceId) {
            next.push(pickerSourceIds[i]);
          }
        }
        this.latestSourceIds = next;
      } else {
        const idx = this.latestSourceIds.indexOf(sourceId);
        if (idx >= 0) {
          this.latestSourceIds.splice(idx, 1);
        }
      }
    }
    await this.saveIdList(KEY_LATEST_SOURCES, this.latestSourceIds);
  }

  isLatestSourceSelected(sourceId: number, defaultIfEmpty: boolean): boolean {
    if (this.latestSourceIds.length === 0) {
      return defaultIfEmpty;
    }
    return this.latestSourceIds.indexOf(sourceId) >= 0;
  }

  async setAutoDetectWebtoon(value: boolean): Promise<void> {
    this.autoDetectWebtoon = value;
    await this.putBool(KEY_AUTO_WEBTOON, value);
  }

  async setAutoUpdateEnabled(value: boolean): Promise<void> {
    this.autoUpdateEnabled = value;
    await this.putBool(KEY_AUTO_UPDATE, value);
  }

  async setAutoUpdateIntervalHours(hours: number): Promise<void> {
    this.autoUpdateIntervalHours = hours;
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(KEY_AUTO_UPDATE_INTERVAL, hours);
      await this.prefs.flush();
    }
  }

  private async putBool(key: string, value: boolean): Promise<void> {
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(key, value);
      await this.prefs.flush();
    }
  }

  private async loadIdList(key: string): Promise<number[]> {
    await this.ensureReady();
    if (this.prefs === null) {
      return [];
    }
    const raw = await this.prefs.get(key, '') as string;
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as IdListPayload;
      return parsed.ids ?? [];
    } catch (_err) {
      return [];
    }
  }

  private async saveIdList(key: string, ids: number[]): Promise<void> {
    await this.ensureReady();
    if (this.prefs !== null) {
      const payload: IdListPayload = { ids: ids };
      await this.prefs.put(key, JSON.stringify(payload));
      await this.prefs.flush();
    }
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('AppPreferences not initialized');
    }
  }
}
