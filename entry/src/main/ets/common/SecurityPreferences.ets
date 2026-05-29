import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

/** @see TachiyomiSY SecurityPreferences.SecureScreenMode */
export enum SecureScreenMode {
  ALWAYS = 0,
  INCOGNITO = 1,
  NEVER = 2
}

const PREFS_NAME = 'security_prefs';
/** @see TachiyomiSY SecurityPreferences.secureScreen */
const KEY_SECURE_SCREEN = 'secure_screen_v2';
/** @see TachiyomiSY SecurityPreferences.hideNotificationContent */
const KEY_HIDE_NOTIFICATION_CONTENT = 'hide_notification_content';

/**
 * Security preferences aligned with upstream TachiyomiSY SecurityPreferences.
 * App lock is not implemented — users rely on system lock screen / biometrics.
 */
export class SecurityPreferences {
  private static instance: SecurityPreferences | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;

  secureScreen: SecureScreenMode = SecureScreenMode.INCOGNITO;
  hideNotificationContent: boolean = false;

  static getInstance(): SecurityPreferences {
    if (SecurityPreferences.instance === null) {
      SecurityPreferences.instance = new SecurityPreferences();
    }
    return SecurityPreferences.instance;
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
    const secureVal = await this.prefs.get(KEY_SECURE_SCREEN, SecureScreenMode.INCOGNITO) as number;
    this.secureScreen = secureVal as SecureScreenMode;
    this.hideNotificationContent =
      await this.prefs.get(KEY_HIDE_NOTIFICATION_CONTENT, false) as boolean;
  }

  async setSecureScreen(mode: SecureScreenMode): Promise<void> {
    this.secureScreen = mode;
    await this.putInt(KEY_SECURE_SCREEN, mode);
  }

  /** Fullscreen anti-peep maps to ALWAYS; off maps to NEVER (upstream secure_screen_v2). */
  isFullscreenPrivacyEnabled(): boolean {
    return this.secureScreen === SecureScreenMode.ALWAYS;
  }

  async setFullscreenPrivacyEnabled(enabled: boolean): Promise<void> {
    await this.setSecureScreen(enabled ? SecureScreenMode.ALWAYS : SecureScreenMode.NEVER);
  }

  async setHideNotificationContent(value: boolean): Promise<void> {
    this.hideNotificationContent = value;
    await this.putBool(KEY_HIDE_NOTIFICATION_CONTENT, value);
  }

  private async putBool(key: string, value: boolean): Promise<void> {
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(key, value);
      await this.prefs.flush();
    }
  }

  private async putInt(key: string, value: number): Promise<void> {
    await this.ensureReady();
    if (this.prefs !== null) {
      await this.prefs.put(key, value);
      await this.prefs.flush();
    }
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('SecurityPreferences not initialized');
    }
  }
}
