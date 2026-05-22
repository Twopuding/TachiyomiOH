import router from '@ohos.router';

import { HdsNavigation } from '@kit.UIDesignKit';

import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';

import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { PageContentInsets } from '../../common/PageContentInsets';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';



interface SettingItem {

  title: ResourceStr;

  subtitle: ResourceStr;

  symbol: Resource;

  action?: () => void;

}



@Component

export struct MorePage {

  private navEffect = MaterialEffectHelper.getNavigationEffect();
  private listScroller: Scroller = new Scroller();
  @StorageLink(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP) navigationBarHeightVp: number = 0;



  private readonly settingsGroups: SettingItem[][] = [

    [

      {

        title: $r('app.string.more_library'),

        subtitle: $r('app.string.more_library_desc'),

        symbol: $r('sys.symbol.bookshelf'),

        action: () => {

          router.pushUrl({ url: 'pages/settings/LibrarySettingsPage' });

        }

      },

      {

        title: $r('app.string.more_reader'),

        subtitle: $r('app.string.more_reader_desc'),

        symbol: $r('sys.symbol.book'),

        action: () => {

          router.pushUrl({ url: 'pages/settings/ReaderSettingsPage' });

        }

      },

      {

        title: $r('app.string.more_downloads'),

        subtitle: $r('app.string.more_downloads_desc'),

        symbol: $r('sys.symbol.arrow_down_circle'),

        action: () => {

          router.pushUrl({ url: 'pages/settings/DownloadSettingsPage' });

        }

      },

      {

        title: $r('app.string.more_tracking'),

        subtitle: $r('app.string.more_tracking_desc'),

        symbol: $r('sys.symbol.star'),

        action: () => {

          router.pushUrl({ url: 'pages/track/TrackSettingsPage' });

        }

      }

    ],

    [

      {

        title: $r('app.string.more_backup'),

        subtitle: $r('app.string.more_backup_desc'),

        symbol: $r('sys.symbol.externaldrive'),

        action: () => {

          router.pushUrl({ url: 'pages/backup/BackupPage' });

        }

      },

      {

        title: $r('app.string.more_advanced'),

        subtitle: $r('app.string.more_advanced_desc'),

        symbol: $r('sys.symbol.gearshape'),

        action: () => {

          router.pushUrl({ url: 'pages/settings/AdvancedSettingsPage' });

        }

      }

    ],

    [

      {

        title: $r('app.string.more_about'),

        subtitle: $r('app.string.more_about_desc'),

        symbol: $r('sys.symbol.info_circle'),

        action: () => {

          router.pushUrl({ url: 'pages/settings/AboutPage' });

        }

      }

    ]

  ];



  @Builder

  SettingRow(item: SettingItem) {

    Row({ space: 12 }) {

      Column() {

        SymbolGlyph(item.symbol)

          .fontSize(20)

          .fontColor([$r('app.color.accent')])

      }

      .width(40)

      .height(40)

      .justifyContent(FlexAlign.Center)

      .alignItems(HorizontalAlign.Center)

      .backgroundColor($r('app.color.surface_variant'))

      .borderRadius(10)



      Column({ space: 2 }) {

        Text(item.title)

          .fontSize(15)

          .fontWeight(FontWeight.Medium)

          .fontColor($r('app.color.text_primary'))

        Text(item.subtitle)

          .fontSize(12)

          .fontColor($r('app.color.text_secondary'))

          .maxLines(1)

          .textOverflow({ overflow: TextOverflow.Ellipsis })

      }

      .alignItems(HorizontalAlign.Start)

      .layoutWeight(1)



      SymbolGlyph($r('sys.symbol.chevron_right'))

        .fontSize(14)

        .fontColor([$r('app.color.text_tertiary')])

    }

    .width('100%')

    .padding(12)

    .backgroundColor($r('app.color.surface'))

    .borderRadius(12)

    .onClick(() => {

      item.action?.();

    })

  }



  build() {

    HdsNavigation() {

      Scroll(this.listScroller) {

        Column({ space: 16 }) {

          Row({ space: 12 }) {

            Column() {

              SymbolGlyph($r('sys.symbol.text_book_closed'))

                .fontSize(32)

                .fontColor([Color.White])

            }

            .width(64)

            .height(64)

            .justifyContent(FlexAlign.Center)

            .alignItems(HorizontalAlign.Center)

            .linearGradient({

              angle: 135,

              colors: [[$r('app.color.accent'), 0], [$r('app.color.accent_secondary'), 1]]

            })

            .borderRadius(16)



            Column({ space: 4 }) {

              Text($r('app.string.app_display_name'))

                .fontSize(20)

                .fontWeight(FontWeight.Bold)

                .fontColor($r('app.color.text_primary'))

              Text($r('app.string.app_tagline'))

                .fontSize(13)

                .fontColor($r('app.color.text_secondary'))

            }

            .alignItems(HorizontalAlign.Start)

            .layoutWeight(1)

          }

          .width('100%')

          .padding(16)

          .backgroundColor($r('app.color.surface'))

          .borderRadius(16)



          ForEach(this.settingsGroups, (group: SettingItem[], groupIndex: number) => {

            Column({ space: 8 }) {

              ForEach(group, (item: SettingItem) => {

                this.SettingRow(item)

              }, (item: SettingItem, index: number) => `${groupIndex}-${index}`)

            }

          }, (_group: SettingItem[], index: number) => `${index}`)

        }

        .width('100%')

        .padding({
          left: PageContentInsets.tabPageHorizontalVp(),
          right: PageContentInsets.tabPageHorizontalVp(),
          top: PageContentInsets.tabPageListContentTopVp(),
          bottom: PageContentInsets.tabPageBottomVp(this.navigationBarHeightVp)
        })

      }

      .width('100%')

      .height('100%')

      .scrollBar(BarState.Off)

      .edgeEffect(EdgeEffect.Spring)

      .clip(false)

    }

    .titleBar(HdsNavigationHelper.createTabListTitleBar($r('app.string.tab_more'), this.navEffect))

    .titleMode(HdsNavigationHelper.tabTitleMode())

    .hideBackButton(true)

    .bindToScrollable(HdsNavigationHelper.tabListScrollTargets(this.listScroller))

    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])

  }

}

