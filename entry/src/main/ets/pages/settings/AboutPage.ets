import { bundleManager } from '@kit.AbilityKit';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';

@Entry
@Component
export struct AboutPage {
  @State versionName: string = '0.1.0-alpha';
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    this.loadVersion();
  }

  private async loadVersion(): Promise<void> {
    try {
      const info = await bundleManager.getBundleInfoForSelf(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION
      );
      if (info.versionName.length > 0) {
        this.versionName = info.versionName;
      }
    } catch (_err) {
      // Keep default from app.json5
    }
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 16 }) {
          Column({ space: 8 }) {
            Column() {
              SymbolGlyph($r('sys.symbol.text_book_closed'))
                .fontSize(40)
                .fontColor([Color.White])
            }
            .width(80)
            .height(80)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .linearGradient({
              angle: 135,
              colors: [[$r('app.color.accent'), 0], [$r('app.color.accent_secondary'), 1]]
            })
            .borderRadius(20)

            Text($r('app.string.app_display_name'))
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Row({ space: 4 }) {
              Text($r('app.string.about_version'))
                .fontSize(14)
                .fontColor($r('app.color.text_secondary'))
              Text(this.versionName)
                .fontSize(14)
                .fontColor($r('app.color.text_secondary'))
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
          .padding(24)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(16)

          Column({ space: 8 }) {
            Text($r('app.string.about_upstream'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Text($r('app.string.about_upstream_desc'))
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          Column({ space: 8 }) {
            Text($r('app.string.about_license'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Text($r('app.string.about_license_desc'))
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)
        }
        .width('100%')
        .padding(16)
      }
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.about_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
