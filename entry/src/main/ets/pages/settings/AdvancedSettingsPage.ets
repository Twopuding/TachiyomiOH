import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { MangaRepository } from '../../repository/MangaRepository';
import { SettingToggleRow } from '../../components/SettingToggleRow';

@Entry
@Component
export struct AdvancedSettingsPage {
  @State hideNsfw: boolean = true;
  @State autoUpdate: boolean = false;
  @State autoUpdateInterval: number = 12;
  @State statusMessage: string = '';
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    this.hideNsfw = this.repository.getHideNsfw();
    this.autoUpdate = this.repository.getAutoUpdateEnabled();
    this.autoUpdateInterval = this.repository.getAutoUpdateIntervalHours();
  }

  private getUiContext(): common.UIAbilityContext {
    return getContext(this) as common.UIAbilityContext;
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 12 }) {
          Text($r('app.string.advanced_settings_desc'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          SettingToggleRow({
            title: $r('app.string.pref_hide_nsfw'),
            subtitle: $r('app.string.pref_hide_nsfw_desc'),
            showSubtitle: true,
            isOn: this.hideNsfw,
            onChanged: async (value: boolean) => {
              this.hideNsfw = value;
              await this.repository.setHideNsfw(value);
            }
          })

          SettingToggleRow({
            title: $r('app.string.pref_auto_update'),
            subtitle: $r('app.string.pref_auto_update_desc'),
            showSubtitle: true,
            isOn: this.autoUpdate,
            onChanged: async (value: boolean) => {
              this.autoUpdate = value;
              await this.repository.setAutoUpdateEnabled(value, this.getUiContext());
            }
          })

          if (this.autoUpdate) {
            Row({ space: 12 }) {
              Text($r('app.string.pref_auto_update_interval'))
                .fontSize(14)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Select([
                { value: '6' }, { value: '12' }, { value: '24' }, { value: '48' }
              ])
                .selected(this.autoUpdateInterval === 6 ? 0 :
                  this.autoUpdateInterval === 12 ? 1 :
                    this.autoUpdateInterval === 24 ? 2 : 3)
                .value(String(this.autoUpdateInterval))
                .onSelect(async (index: number) => {
                  const hours = [6, 12, 24, 48][index];
                  this.autoUpdateInterval = hours;
                  await this.repository.setAutoUpdateIntervalHours(hours, this.getUiContext());
                })
            }
            .width('100%')
            .padding(12)
            .backgroundColor($r('app.color.surface'))
            .borderRadius(12)
          }

          Button($r('app.string.advanced_local_source'))
            .type(ButtonType.Capsule)
            .width('100%')
            .height(44)
            .backgroundColor($r('app.color.surface_variant'))
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              router.pushUrl({ url: 'pages/local/LocalSourcePage' });
            })

          Button($r('app.string.advanced_clear_cbz_cache'))
            .type(ButtonType.Capsule)
            .width('100%')
            .height(44)
            .backgroundColor($r('app.color.surface_variant'))
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              this.repository.clearCbzExtractCache();
              this.statusMessage = '本地压缩包解压缓存已清理';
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
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.advanced_settings_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
