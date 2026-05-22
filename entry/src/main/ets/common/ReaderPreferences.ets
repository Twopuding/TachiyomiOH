import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AppConstants } from './AppConstants';

const KEY_KEEP_SCREEN_ON = 'keep_screen_on';
const KEY_READER_BG = 'reader_bg';

/**
 * Lightweight reader settings persisted via Preferences (Phase 4).
 */
export class ReaderPreferences {
  private static instance: ReaderPreferences | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;
  keepScreenOn: boolean = true;
  backgroundColor: string = '#FF000000';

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
    this.keepScreenOn = await this.prefs.get(KEY_KEEP_SCREEN_ON, true) as boolean;
    this.backgroundColor = await this.prefs.get(KEY_READER_BG, '#FF000000') as string;
  }

  async setKeepScreenOn(value: boolean): Promise<void> {
    this.keepScreenOn = value;
    if (this.prefs !== null) {
      await this.prefs.put(KEY_KEEP_SCREEN_ON, value);
      await this.prefs.flush();
    }
  }

  async setBackgroundColor(value: string): Promise<void> {
    this.backgroundColor = value;
    if (this.prefs !== null) {
      await this.prefs.put(KEY_READER_BG, value);
      await this.prefs.flush();
    }
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('ReaderPreferences not initialized');
    }
  }
}
