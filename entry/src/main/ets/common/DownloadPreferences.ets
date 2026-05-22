import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREFS_NAME = 'download_prefs';
const KEY_WIFI_ONLY = 'wifi_only_downloads';

/**
 * Download-related preferences (Phase 8).
 */
export class DownloadPreferences {
  private static instance: DownloadPreferences | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;
  wifiOnlyDownloads: boolean = false;

  static getInstance(): DownloadPreferences {
    if (DownloadPreferences.instance === null) {
      DownloadPreferences.instance = new DownloadPreferences();
    }
    return DownloadPreferences.instance;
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
    this.wifiOnlyDownloads = await this.prefs.get(KEY_WIFI_ONLY, false) as boolean;
  }

  async setWifiOnlyDownloads(value: boolean): Promise<void> {
    this.wifiOnlyDownloads = value;
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(KEY_WIFI_ONLY, value);
      await this.prefs.flush();
    }
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('DownloadPreferences not initialized');
    }
  }
}
