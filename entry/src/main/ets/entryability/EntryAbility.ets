import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { MaterialEffectHelper } from '../common/MaterialEffectHelper';
import { SafeAreaInsets } from '../common/SafeAreaInsets';
import { SystemBarHelper } from '../common/SystemBarHelper';
import { MangaRepository } from '../repository/MangaRepository';
import { TrackService } from '../track/TrackService';
import { SecureWindowHelper } from '../common/SecureWindowHelper';

const DOMAIN = 0x0000;
const TAG = 'EntryAbility';

export default class EntryAbility extends UIAbility {
  private windowStageRef: window.WindowStage | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    MangaRepository.getInstance().init(this.context).then(() => {
      return SecureWindowHelper.applyForContext(this.context);
    }).catch((err: Error) => {
      hilog.error(DOMAIN, TAG, 'Failed to init database: %{public}s', err.message);
    });
    this.handleTrackOAuthWant(want);
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }

  onNewWant(want: Want): void {
    this.handleTrackOAuthWant(want);
  }

  private handleTrackOAuthWant(want: Want): void {
    const uri = want.uri;
    if (uri !== undefined && uri.length > 0 && uri.indexOf('mihon://') === 0) {
      TrackService.getInstance().init(this.context).then(() => {
        return TrackService.getInstance().handleOAuthRedirect(uri);
      }).catch((err: Error) => {
        hilog.error(DOMAIN, TAG, 'OAuth redirect failed: %{public}s', err.message);
      });
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'Ability onWindowStageCreate');
    this.windowStageRef = windowStage;

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the content.');
      this.setupImmersiveWindow(windowStage);
    });
  }

  private async setupImmersiveWindow(windowStage: window.WindowStage): Promise<void> {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return;
    }

    try {
      const mainWindow = windowStage.getMainWindowSync();
      await mainWindow.setWindowLayoutFullScreen(true);
      await mainWindow.setWindowBackgroundColor('#00000000');
      await SystemBarHelper.applyForWindow(mainWindow, this.context.config.colorMode);
      SafeAreaInsets.initFromWindow(mainWindow);
      await SecureWindowHelper.applyForWindowStage(windowStage);
      hilog.info(DOMAIN, TAG, 'Immersive window setup completed');
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Failed to setup immersive window: %{public}s',
        (error as BusinessError).message);
    }
  }

  onConfigurationUpdate(): void {
    if (this.windowStageRef === null || !MaterialEffectHelper.isApi23OrAbove()) {
      return;
    }
    try {
      const mainWindow = this.windowStageRef.getMainWindowSync();
      SystemBarHelper.applyForWindow(mainWindow, this.context.config.colorMode).catch((err: Error) => {
        hilog.error(DOMAIN, TAG, 'Failed to update system bar: %{public}s', err.message);
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'onConfigurationUpdate system bar: %{public}s',
        (error as BusinessError).message);
    }
  }

  onWindowStageDestroy(): void {
    this.windowStageRef = null;
    hilog.info(DOMAIN, TAG, 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onForeground');
    SecureWindowHelper.applyForContext(this.context).catch((err: Error) => {
      hilog.error(DOMAIN, TAG, 'Secure screen: %{public}s', err.message);
    });
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'Ability onBackground');
    if (this.windowStageRef !== null && SecureWindowHelper.isFullscreenPrivacyEnabled()) {
      SecureWindowHelper.applyForWindowStage(this.windowStageRef).catch((err: Error) => {
        hilog.error(DOMAIN, TAG, 'Privacy on background: %{public}s', err.message);
      });
    }
  }
}
