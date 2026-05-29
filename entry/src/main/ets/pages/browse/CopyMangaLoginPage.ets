import router from '@ohos.router';
import { webview } from '@kit.ArkWeb';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { CopyMangaApi } from '../../source/copymanga/CopyMangaApi';
import { CopyMangaConstants } from '../../source/copymanga/CopyMangaConstants';
import { CopyMangaPreferencesRepository } from '../../repository/CopyMangaPreferencesRepository';

@Entry
@Component
struct CopyMangaLoginPage {
  @State statusMessage: string = '';
  @State loggedIn: boolean = false;
  @State loginUrl: string = CopyMangaConstants.loginUrl();
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private controller: webview.WebviewController = new webview.WebviewController();
  private prefs: CopyMangaPreferencesRepository = CopyMangaPreferencesRepository.getInstance();

  aboutToAppear(): void {
    SafeAreaInsets.refreshFromContext(getContext(this));
    this.loginUrl = CopyMangaConstants.loginUrl(this.prefs.getDomainIndex());
    this.loggedIn = this.prefs.isLoggedIn();
    try {
      webview.WebviewController.initializeWebEngine();
    } catch (_err) {
      // Already initialized
    }
  }

  private async extractTokenFromWeb(): Promise<void> {
    this.statusMessage = '';
    try {
      this.controller.runJavaScript(
        'localStorage.getItem("user")',
        (error: Error, raw: string) => {
          if (error) {
            this.statusMessage = error.message;
            return;
          }
          this.onLocalStorageUser(raw);
        }
      );
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    }
  }

  private async onLocalStorageUser(raw: string): Promise<void> {
    const token = CopyMangaApi.parseTokenFromLocalStorageUser(raw);
    if (token === null || token.length === 0) {
      this.statusMessage = '未检测到登录信息，请先在网页中完成登录';
      return;
    }
    const api = new CopyMangaApi();
    const ok = await api.validateAuthToken(token);
    if (!ok) {
      this.statusMessage = '登录校验失败，请重试';
      return;
    }
    this.loggedIn = true;
    this.statusMessage = '登录成功';
    setTimeout(() => {
      router.back();
    }, 600);
  }

  private async logout(): Promise<void> {
    await this.prefs.clearAuthToken();
    this.loggedIn = false;
    this.statusMessage = '已退出登录';
  }

  build() {
    HdsNavigation() {
      Column({ space: 12 }) {
        Text($r('app.string.copymanga_login_hint'))
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')

        Web({ src: this.loginUrl, controller: this.controller })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .layoutWeight(1)
          .width('100%')

        Row({ space: 8 }) {
          Button($r('app.string.copymanga_login_confirm'))
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .backgroundColor($r('app.color.accent'))
            .fontColor(Color.White)
            .onClick(() => {
              this.extractTokenFromWeb();
            })

          if (this.loggedIn) {
            Button($r('app.string.copymanga_login_logout'))
              .type(ButtonType.Capsule)
              .backgroundColor($r('app.color.surface_variant'))
              .fontColor($r('app.color.accent'))
              .onClick(() => {
                this.logout();
              })
          }
        }
        .width('100%')

        if (this.statusMessage.length > 0) {
          Text(this.statusMessage)
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
        }
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.copymanga_login_title')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
