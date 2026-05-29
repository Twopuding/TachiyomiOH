import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AppConstants } from './AppConstants';

const KEY_KEEP_SCREEN_ON = 'pref_keep_screen_on_key';
const KEY_READER_BG = 'reader_bg';
/** @see TachiyomiSY ReaderPreferences.defaultReadingMode */
const KEY_READING_MODE = 'pref_default_reading_mode_key';
/** @see TachiyomiSY eh_preload_size */
const KEY_PRELOAD_SIZE = 'eh_preload_size';
/** @see TachiyomiSY eh_util_autoscroll_interval (seconds, 0 = off) */
const KEY_AUTOSCROLL_INTERVAL = 'eh_util_autoscroll_interval';
/** HarmonyOS Image.enhancedImageQuality super-resolution in reader */
const KEY_IMAGE_SUPER_RESOLUTION = 'reader_image_super_resolution';

/** 0 = vertical scroll, 1 = horizontal pager (SY RIGHT_TO_LEFT pager equivalent). */
export class ReaderMode {
  static readonly VERTICAL: number = 0;
  static readonly HORIZONTAL: number = 1;
}

/**
 * Reader settings persisted via Preferences.
 * @see TachiyomiSY eu/kanade/tachiyomi/ui/reader/setting/ReaderPreferences.kt
 */
export class ReaderPreferences {
  private static instance: ReaderPreferences | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;
  keepScreenOn: boolean = false;
  backgroundColor: string = '#FF000000';
  readingMode: number = ReaderMode.VERTICAL;
  preloadSize: number = 10;
  autoscrollIntervalSec: number = 0;
  imageSuperResolution: boolean = true;

  static getInstance(): ReaderPreferences {
    if (ReaderPreferences.instance === null) {
      ReaderPreferences.instance = new ReaderPreferences();
    }
    return ReaderPreferences.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    this.initPromise = this.doInit(context);
    return this.initPromise;
  }

  private async doInit(context: common.Context): Promise<void> {
    this.prefs = await preferences.getPreferences(context, AppConstants.READER_PREFS_NAME);
    this.keepScreenOn = await this.prefs.get(KEY_KEEP_SCREEN_ON, false) as boolean;
    this.backgroundColor = await this.prefs.get(KEY_READER_BG, '#FF000000') as string;
    this.readingMode = await this.prefs.get(KEY_READING_MODE, ReaderMode.VERTICAL) as number;
    this.preloadSize = await this.prefs.get(KEY_PRELOAD_SIZE, 10) as number;
    this.autoscrollIntervalSec = await this.prefs.get(KEY_AUTOSCROLL_INTERVAL, 0) as number;
    this.imageSuperResolution = await this.prefs.get(KEY_IMAGE_SUPER_RESOLUTION, true) as boolean;
  }

  async setKeepScreenOn(value: boolean): Promise<void> {
    this.keepScreenOn = value;
    await this.put(KEY_KEEP_SCREEN_ON, value);
  }

  async setBackgroundColor(value: string): Promise<void> {
    this.backgroundColor = value;
    await this.put(KEY_READER_BG, value);
  }

  async setReadingMode(value: number): Promise<void> {
    this.readingMode = value;
    await this.put(KEY_READING_MODE, value);
  }

  async setPreloadSize(value: number): Promise<void> {
    this.preloadSize = Math.max(0, Math.min(30, value));
    await this.put(KEY_PRELOAD_SIZE, this.preloadSize);
  }

  async setAutoscrollIntervalSec(value: number): Promise<void> {
    this.autoscrollIntervalSec = Math.max(0, value);
    await this.put(KEY_AUTOSCROLL_INTERVAL, this.autoscrollIntervalSec);
  }

  async setImageSuperResolution(value: boolean): Promise<void> {
    this.imageSuperResolution = value;
    await this.put(KEY_IMAGE_SUPER_RESOLUTION, value);
  }

  isHorizontalMode(): boolean {
    return this.readingMode === ReaderMode.HORIZONTAL;
  }

  private async put(key: string, value: string | number | boolean): Promise<void> {
    if (this.prefs !== null) {
      await this.prefs.put(key, value);
      await this.prefs.flush();
    }
  }
}
