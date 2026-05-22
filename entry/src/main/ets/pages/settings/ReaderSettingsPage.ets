import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { ReaderPreferences } from '../../common/ReaderPreferences';
import { MangaRepository } from '../../repository/MangaRepository';
import { SettingToggleRow } from '../../components/SettingToggleRow';

interface ReaderBgOption {
  label: ResourceStr;
  color: string;
}

@Entry
@Component
export struct ReaderSettingsPage {
  @State keepScreenOn: boolean = true;
  @State autoWebtoon: boolean = true;
  @State selectedReaderBg: string = '#FF000000';
  private readerPrefs: ReaderPreferences = ReaderPreferences.getInstance();
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();
  private readonly bgOptions: ReaderBgOption[] = [
    { label: $r('app.string.reader_bg_black'), color: '#FF000000' },
    { label: $r('app.string.reader_bg_gray'), color: '#FF1A1A1A' },
    { label: $r('app.string.reader_bg_white'), color: '#FFFFFFFF' }
  ];

  aboutToAppear(): void {
    this.keepScreenOn = this.readerPrefs.keepScreenOn;
    this.autoWebtoon = this.repository.getAutoDetectWebtoon();
    this.selectedReaderBg = this.readerPrefs.backgroundColor;
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 12 }) {
          Text($r('app.string.reader_settings_desc'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          SettingToggleRow({
            title: $r('app.string.reader_pref_keep_screen'),
            subtitle: $r('app.string.reader_pref_keep_screen_desc'),
            showSubtitle: true,
            isOn: this.keepScreenOn,
            onChanged: async (value: boolean) => {
              this.keepScreenOn = value;
              await this.readerPrefs.setKeepScreenOn(value);
            }
          })

          SettingToggleRow({
            title: $r('app.string.pref_auto_webtoon'),
            subtitle: $r('app.string.pref_auto_webtoon_desc'),
            showSubtitle: true,
            isOn: this.autoWebtoon,
            onChanged: async (value: boolean) => {
              this.autoWebtoon = value;
              await this.repository.setAutoDetectWebtoon(value);
            }
          })

          Column({ space: 8 }) {
            Text($r('app.string.reader_pref_background'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Row({ space: 8 }) {
              ForEach(this.bgOptions, (opt: ReaderBgOption) => {
                Button(opt.label)
                  .type(ButtonType.Capsule)
                  .layoutWeight(1)
                  .height(36)
                  .fontSize(12)
                  .backgroundColor(this.selectedReaderBg === opt.color ?
                    $r('app.color.accent') : $r('app.color.surface_variant'))
                  .fontColor(this.selectedReaderBg === opt.color ?
                    Color.White : $r('app.color.text_primary'))
                  .onClick(async () => {
                    this.selectedReaderBg = opt.color;
                    await this.readerPrefs.setBackgroundColor(opt.color);
                  })
              }, (opt: ReaderBgOption) => opt.color)
            }
            .width('100%')
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)
        }
        .width('100%')
        .padding(16)
      }
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.reader_settings_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
