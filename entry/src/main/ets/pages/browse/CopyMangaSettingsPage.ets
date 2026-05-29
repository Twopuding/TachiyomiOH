import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { CopyMangaOptionChip } from '../../components/CopyMangaOptionChip';
import { SettingToggleRow } from '../../components/SettingToggleRow';
import { CopyMangaConstants, CopyMangaDomainEntry } from '../../source/copymanga/CopyMangaConstants';
import { CopyMangaPreferencesRepository } from '../../repository/CopyMangaPreferencesRepository';

@Entry
@Component
struct CopyMangaSettingsPage {
  @State domainIndex: number = CopyMangaConstants.DEFAULT_DOMAIN_INDEX;
  @State resolution: string = CopyMangaConstants.DEFAULT_RESOLUTION;
  @State appVersion: string = CopyMangaConstants.DEFAULT_APP_VERSION;
  @State hideDefaultGroup: string = '';
  @State loginSearch: boolean = false;
  @State chapterComments: boolean = false;
  @State showScTitle: boolean = false;
  @State loggedIn: boolean = false;
  @State statusMessage: string = '';
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private prefs: CopyMangaPreferencesRepository = CopyMangaPreferencesRepository.getInstance();

  aboutToAppear(): void {
    SafeAreaInsets.refreshFromContext(getContext(this));
    this.reload();
  }

  private reload(): void {
    this.domainIndex = this.prefs.getDomainIndex();
    this.resolution = this.prefs.getResolution();
    this.appVersion = this.prefs.getAppVersion();
    this.hideDefaultGroup = this.prefs.getHideDefaultChapterGroup();
    this.loginSearch = this.prefs.isLoginSearchEnabled();
    this.chapterComments = this.prefs.isChapterCommentsEnabled();
    this.showScTitle = this.prefs.isShowScTitleEnabled();
    this.loggedIn = this.prefs.isLoggedIn();
  }

  private selectDomain(index: number): void {
    if (this.domainIndex === index) {
      return;
    }
    this.domainIndex = index;
    this.prefs.setDomainIndex(index).catch((err: Error) => {
      this.statusMessage = err.message;
      this.reload();
    });
  }

  private selectResolution(value: string): void {
    if (this.resolution === value) {
      return;
    }
    this.resolution = value;
    this.prefs.setResolution(value).catch((err: Error) => {
      this.statusMessage = err.message;
      this.reload();
    });
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 16 }) {
          Text($r('app.string.copymanga_settings_desc'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          Column({ space: 8 }) {
            Text($r('app.string.copymanga_api_domain'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .width('100%')
            Text($r('app.string.copymanga_api_domain_hint'))
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
            ForEach(CopyMangaConstants.DOMAINS, (_entry: CopyMangaDomainEntry, index: number) => {
              CopyMangaOptionChip({
                label: CopyMangaConstants.domainLabel(index),
                selected: this.domainIndex === index,
                onSelect: () => {
                  this.selectDomain(index);
                }
              })
            }, (_entry: CopyMangaDomainEntry, index: number) => `domain_${index}`)
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          Column({ space: 8 }) {
            Text($r('app.string.copymanga_resolution'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .width('100%')
            Row({ space: 8 }) {
              ForEach(CopyMangaConstants.RESOLUTIONS, (value: string) => {
                CopyMangaOptionChip({
                  label: `${value}px`,
                  selected: this.resolution === value,
                  onSelect: () => {
                    this.selectResolution(value);
                  }
                })
              }, (value: string) => `res_${value}`)
            }
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          Column({ space: 8 }) {
            Text($r('app.string.copymanga_app_version'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .width('100%')
            TextInput({ text: this.appVersion, placeholder: CopyMangaConstants.DEFAULT_APP_VERSION })
              .onChange(async (value: string) => {
                this.appVersion = value;
                await this.prefs.setAppVersion(value);
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          SettingToggleRow({
            title: $r('app.string.copymanga_login_search'),
            subtitle: $r('app.string.copymanga_login_search_desc'),
            showSubtitle: true,
            isOn: this.loginSearch,
            onChanged: async (value: boolean) => {
              this.loginSearch = value;
              await this.prefs.setLoginSearch(value);
            }
          })

          Row({ space: 8 }) {
            Text(this.loggedIn ? $r('app.string.copymanga_logged_in') : $r('app.string.copymanga_not_logged_in'))
              .fontSize(14)
              .layoutWeight(1)
            Button($r('app.string.copymanga_open_login'))
              .type(ButtonType.Capsule)
              .backgroundColor($r('app.color.accent'))
              .fontColor(Color.White)
              .onClick(() => {
                router.pushUrl({ url: 'pages/browse/CopyMangaLoginPage' });
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          SettingToggleRow({
            title: $r('app.string.copymanga_show_sc_title'),
            subtitle: $r('app.string.copymanga_show_sc_title_desc'),
            showSubtitle: true,
            isOn: this.showScTitle,
            onChanged: async (value: boolean) => {
              this.showScTitle = value;
              await this.prefs.setShowScTitle(value);
            }
          })

          SettingToggleRow({
            title: $r('app.string.copymanga_chapter_comments'),
            subtitle: $r('app.string.copymanga_chapter_comments_desc'),
            showSubtitle: true,
            isOn: this.chapterComments,
            onChanged: async (value: boolean) => {
              this.chapterComments = value;
              await this.prefs.setChapterComments(value);
            }
          })

          Column({ space: 8 }) {
            Text($r('app.string.copymanga_hide_default_group'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .width('100%')
            Text($r('app.string.copymanga_hide_default_group_desc'))
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
            TextArea({ text: this.hideDefaultGroup })
              .height(120)
              .onChange(async (value: string) => {
                this.hideDefaultGroup = value;
                await this.prefs.setHideDefaultChapterGroup(value);
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          if (this.statusMessage.length > 0) {
            Text(this.statusMessage)
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.copymanga_settings_title')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }

  onPageShow(): void {
    this.reload();
  }
}
