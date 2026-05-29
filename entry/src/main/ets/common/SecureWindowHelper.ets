import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SecureScreenMode, SecurityPreferences } from './SecurityPreferences';

const DOMAIN = 0x0000;
const TAG = 'SecureWindowHelper';

/**
 * HarmonyOS fullscreen privacy (anti-peep): {@link window.Window#setWindowPrivacyMode}.
 * Blocks screenshots/recording and hides content in the task switcher preview.
 * @see TachiyomiSY setSecureScreen / FLAG_SECURE
 */
export class SecureWindowHelper {
  /** Whether fullscreen privacy is enabled per user preference. */
  static isFullscreenPrivacyEnabled(): boolean {
    return SecurityPreferences.getInstance().secureScreen === SecureScreenMode.ALWAYS;
  }

  static async applyForContext(context: common.Context): Promise<void> {
    try {
      const lastWindow = await window.getLastWindow(context);
      await SecureWindowHelper.setPrivacyModeOnWindow(lastWindow, SecureWindowHelper.isFullscreenPrivacyEnabled());
    } catch (_err) {
      // Window may not exist yet
    }
  }

  static async applyForWindowStage(windowStage: window.WindowStage): Promise<void> {
    try {
      const mainWindow = windowStage.getMainWindowSync();
      await SecureWindowHelper.setPrivacyModeOnWindow(mainWindow, SecureWindowHelper.isFullscreenPrivacyEnabled());
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'applyForWindowStage failed: %{public}s',
        (error as BusinessError).message);
    }
  }

  static async setFullscreenPrivacy(context: common.Context, enabled: boolean): Promise<void> {
    try {
      const lastWindow = await window.getLastWindow(context);
      await SecureWindowHelper.setPrivacyModeOnWindow(lastWindow, enabled);
    } catch (_err) {
      // ignore
    }
  }

  private static async setPrivacyModeOnWindow(win: window.Window, enabled: boolean): Promise<void> {
    await new Promise<void>((resolve, reject) => {
      win.setWindowPrivacyMode(enabled, (err: BusinessError) => {
        if (err.code) {
          reject(new Error(err.message));
          return;
        }
        hilog.info(DOMAIN, TAG, 'Privacy mode %{public}s', enabled ? 'on' : 'off');
        resolve();
      });
    });
  }
}
