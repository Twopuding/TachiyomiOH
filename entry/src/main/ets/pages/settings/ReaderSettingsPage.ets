import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { ReaderMode, ReaderPreferences } from '../../common/ReaderPreferences';
import { MangaRepository } from '../../repository/MangaRepository';
import { SettingToggleRow } from '../../components/SettingToggleRow';

interface ReaderBgOption {
  label: ResourceStr;
  color: string;
}

@Entry
@Component
export struct ReaderSettingsPage {
  @State keepScreenOn: boolean = false;
  @State autoWebtoon: boolean = true;
  @State selectedReaderBg: string = '#FF000000';
  @State horizontalMode: boolean = false;
  @State preloadSize: number = 10;
  @State autoscrollSec: number = 0;
  @State imageSuperResolution: boolean = true;
  private readerPrefs: ReaderPreferences = ReaderPreferences.getInstance();
  private repository: MangaRepository = MangaRepository.getInstance();
  private readonly bgOptions: ReaderBgOption[] = [
    { label: $r('app.string.reader_bg_black'), color: '#FF000000' },
    { label: $r('app.string.reader_bg_gray'), color: '#FF1A1A1A' },
    { label: $r('app.string.reader_bg_white'), color: '#FFFFFFFF' }
  ];

  aboutToAppear(): void {
    this.keepScreenOn = this.readerPrefs.keepScreenOn;
    this.autoWebtoon = this.repository.getAutoDetectWebtoon();
    this.selectedReaderBg = this.readerPrefs.backgroundColor;
    this.horizontalMode = this.readerPrefs.isHorizontalMode();
    this.preloadSize = this.readerPrefs.preloadSize;
    this.autoscrollSec = this.readerPrefs.autoscrollIntervalSec;
    this.imageSuperResolution = this.readerPrefs.imageSuperResolution;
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

          SettingToggleRow({
            title: $r('app.string.reader_pref_super_resolution'),
            subtitle: $r('app.string.reader_pref_super_resolution_desc'),
            showSubtitle: true,
            isOn: this.imageSuperResolution,
            onChanged: async (value: boolean) => {
              this.imageSuperResolution = value;
              await this.readerPrefs.setImageSuperResolution(value);
            }
          })

          SettingToggleRow({
            title: $r('app.string.reader_pref_horizontal'),
            subtitle: $r('app.string.reader_pref_horizontal_desc'),
            showSubtitle: true,
            isOn: this.horizontalMode,
            onChanged: async (value: boolean) => {
              this.horizontalMode = value;
              await this.readerPrefs.setReadingMode(
                value ? ReaderMode.HORIZONTAL : ReaderMode.VERTICAL
              );
            }
          })

          Column({ space: 8 }) {
            Text($r('app.string.reader_pref_preload'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Text(`${this.preloadSize}`)
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
            Slider({
              value: this.preloadSize,
              min: 0,
              max: 30,
              step: 1
            })
              .onChange(async (value: number) => {
                this.preloadSize = Math.round(value);
                await this.readerPrefs.setPreloadSize(this.preloadSize);
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          Column({ space: 8 }) {
            Text($r('app.string.reader_pref_autoscroll'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Text($r('app.string.reader_pref_autoscroll_desc'))
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
            Text(`${this.autoscrollSec} s`)
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
            Slider({
              value: this.autoscrollSec,
              min: 0,
              max: 15,
              step: 1
            })
              .onChange(async (value: number) => {
                this.autoscrollSec = Math.round(value);
                await this.readerPrefs.setAutoscrollIntervalSec(this.autoscrollSec);
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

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
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.reader_settings_title')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
