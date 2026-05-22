import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { TrackService, TrackerLoginState } from '../../track/TrackService';
import { TrackIds } from '../../model/TrackConstants';

@Entry
@Component
export struct TrackSettingsPage {
  @State trackers: TrackerLoginState[] = [];
  @State loading: boolean = true;
  @State statusMessage: string = '';
  private trackService: TrackService = TrackService.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    this.loadStates();
  }

  private async loadStates(): Promise<void> {
    this.loading = true;
    try {
      this.trackers = await this.trackService.getLoginStates();
    } finally {
      this.loading = false;
    }
  }

  private async login(syncId: number): Promise<void> {
    this.statusMessage = '';
    try {
      await this.trackService.openLoginInBrowser(getContext(this), syncId);
      this.statusMessage = '请在浏览器完成登录，完成后返回本应用';
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    }
  }

  private async logout(syncId: number): Promise<void> {
    await this.trackService.logout(syncId);
    await this.loadStates();
    this.statusMessage = '已退出登录';
  }

  build() {
    HdsNavigation() {
      Column() {
        if (this.loading) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color($r('app.color.accent'))
        } else {
          if (this.statusMessage.length > 0) {
            Text(this.statusMessage)
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
              .margin({ bottom: 12 })
          }
          ForEach(this.trackers, (tracker: TrackerLoginState) => {
            Column({ space: 8 }) {
              Row() {
                Column({ space: 4 }) {
                  Text(tracker.name)
                    .fontSize(16)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                  Text(tracker.loggedIn ? tracker.username : $r('app.string.track_not_logged_in'))
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                if (tracker.loggedIn) {
                  Button($r('app.string.track_logout'))
                    .type(ButtonType.Capsule)
                    .height(32)
                    .fontSize(12)
                    .backgroundColor($r('app.color.surface_variant'))
                    .fontColor($r('app.color.text_primary'))
                    .onClick(() => {
                      this.logout(tracker.syncId);
                    })
                } else {
                  Button($r('app.string.track_login'))
                    .type(ButtonType.Capsule)
                    .height(32)
                    .fontSize(12)
                    .backgroundColor($r('app.color.accent'))
                    .fontColor(Color.White)
                    .onClick(() => {
                      this.login(tracker.syncId);
                    })
                }
              }
              .width('100%')
              .padding(12)
              .backgroundColor($r('app.color.surface'))
              .borderRadius(12)
            }
          }, (tracker: TrackerLoginState) => `${tracker.syncId}`)
        }
      }
      .width('100%')
      .height('100%')
      .padding(16)
      .onVisibleAreaChange([0.0, 1.0], (visible: boolean) => {
        if (visible) {
          this.loadStates();
        }
      })
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.track_settings_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
