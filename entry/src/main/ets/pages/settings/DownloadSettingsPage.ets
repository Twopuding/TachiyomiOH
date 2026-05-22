import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { MangaRepository } from '../../repository/MangaRepository';
import { SettingToggleRow } from '../../components/SettingToggleRow';

@Entry
@Component
export struct DownloadSettingsPage {
  @State wifiOnly: boolean = false;
  @State totalSizeLabel: string = '';
  @State statusMessage: string = '';
  @State busy: boolean = false;
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    this.wifiOnly = this.repository.getWifiOnlyDownloads();
    this.refreshSize();
  }

  private async refreshSize(): Promise<void> {
    const bytes = await this.repository.getTotalDownloadSizeBytes();
    this.totalSizeLabel = this.formatSize(bytes);
  }

  private formatSize(bytes: number): string {
    if (bytes < 1024) {
      return `${bytes} B`;
    }
    if (bytes < 1024 * 1024) {
      return `${(bytes / 1024).toFixed(1)} KB`;
    }
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  private async clearAllDownloads(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.statusMessage = '';
    try {
      const count = await this.repository.deleteAllDownloads();
      this.statusMessage = `已删除 ${count} 个已下载章节`;
      await this.refreshSize();
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.busy = false;
    }
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 12 }) {
          Text($r('app.string.download_settings_desc'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          SettingToggleRow({
            title: $r('app.string.download_pref_wifi_only'),
            subtitle: $r('app.string.download_pref_wifi_only_desc'),
            showSubtitle: true,
            isOn: this.wifiOnly,
            onChanged: async (value: boolean) => {
              this.wifiOnly = value;
              await this.repository.setWifiOnlyDownloads(value);
            }
          })

          Row({ space: 8 }) {
            Text($r('app.string.downloads_total_size'))
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Text(this.totalSizeLabel.length > 0 ? this.totalSizeLabel : '—')
              .fontSize(14)
              .fontColor($r('app.color.text_tertiary'))
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          Button($r('app.string.download_open_manager'))
            .type(ButtonType.Capsule)
            .width('100%')
            .height(44)
            .backgroundColor($r('app.color.accent'))
            .fontColor(Color.White)
            .onClick(() => {
              router.pushUrl({ url: 'pages/downloads/DownloadsPage' });
            })

          Button($r('app.string.download_clear_all'))
            .type(ButtonType.Capsule)
            .width('100%')
            .height(44)
            .backgroundColor($r('app.color.surface_variant'))
            .fontColor($r('app.color.text_primary'))
            .enabled(!this.busy)
            .onClick(() => {
              this.clearAllDownloads();
            })

          if (this.statusMessage.length > 0) {
            Text(this.statusMessage)
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
          }
        }
        .width('100%')
        .padding(16)
      }
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.download_settings_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
