import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { MangaRepository, HistoryEntry } from '../../repository/MangaRepository';
import { EmptyStateView } from '../../components/EmptyStateView';
import { PageContentInsets } from '../../common/PageContentInsets';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';

@Component
export struct HistoryPage {
  @State historyItems: HistoryEntry[] = [];
  @State loading: boolean = true;
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();
  private listScroller: Scroller = new Scroller();
  @StorageLink(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP) navigationBarHeightVp: number = 0;

  aboutToAppear(): void {
    this.loadHistory();
  }

  private async loadHistory(): Promise<void> {
    this.loading = true;
    try {
      this.historyItems = await this.repository.getHistoryEntries();
    } finally {
      this.loading = false;
    }
  }

  private formatRelativeTime(timestamp: number): string {
    const diffMs = Date.now() - timestamp;
    const diffHours = Math.floor(diffMs / 3600000);
    if (diffHours < 1) {
      return '刚刚';
    }
    if (diffHours < 24) {
      return `${diffHours} 小时前`;
    }
    const diffDays = Math.floor(diffHours / 24);
    return `${diffDays} 天前`;
  }

  private openHistoryItem(item: HistoryEntry): void {
    router.pushUrl({
      url: 'pages/reader/ReaderPage',
      params: {
        mangaId: item.manga.id,
        chapterId: item.chapter.id
      }
    });
  }

  build() {
    HdsNavigation() {
      Column() {
        if (this.loading) {
          Column() {
            LoadingProgress()
              .width(48)
              .height(48)
              .color($r('app.color.accent'))
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.historyItems.length === 0) {
          Column() {
            EmptyStateView({
              title: $r('app.string.history_empty_title'),
              description: $r('app.string.history_empty_desc'),
              symbol: $r('sys.symbol.clock')
            })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ scroller: this.listScroller, space: 8 }) {
            ForEach(this.historyItems, (item: HistoryEntry) => {
              ListItem() {
                Row({ space: 12 }) {
                  if (item.manga.coverUrl.length > 0) {
                    Image(item.manga.coverUrl)
                      .width(44)
                      .height(60)
                      .objectFit(ImageFit.Cover)
                      .borderRadius(6)
                  } else {
                    Column() {
                      SymbolGlyph($r('sys.symbol.book'))
                        .fontSize(20)
                        .fontColor([$r('app.color.accent')])
                    }
                    .width(44)
                    .height(60)
                    .justifyContent(FlexAlign.Center)
                    .alignItems(HorizontalAlign.Center)
                    .backgroundColor($r('app.color.surface_variant'))
                    .borderRadius(6)
                  }

                  Column({ space: 4 }) {
                    Text(item.manga.title)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.text_primary'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(item.chapter.name)
                      .fontSize(13)
                      .fontColor($r('app.color.text_secondary'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    if (item.history.lastPageRead > 0) {
                      Text(`第 ${item.history.lastPageRead + 1} 页`)
                        .fontSize(11)
                        .fontColor($r('app.color.text_tertiary'))
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Text(this.formatRelativeTime(item.history.lastRead))
                    .fontSize(12)
                    .fontColor($r('app.color.text_tertiary'))
                }
                .width('100%')
                .padding(12)
                .backgroundColor($r('app.color.surface'))
                .borderRadius(12)
                .onClick(() => {
                  this.openHistoryItem(item);
                })
              }
            }, (item: HistoryEntry) => `${item.history.id}`)
          }
          .layoutWeight(1)
          .width('100%')
          .padding({
            left: PageContentInsets.tabPageHorizontalVp(),
            right: PageContentInsets.tabPageHorizontalVp(),
            top: PageContentInsets.tabPageListContentTopVp(),
            bottom: PageContentInsets.tabPageBottomVp(this.navigationBarHeightVp)
          })
          .scrollBar(BarState.Off)
          .clip(false)
        }
      }
      .width('100%')
      .height('100%')
      .clip(false)
      .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean) => {
        if (isVisible) {
          this.loadHistory();
        }
      })
    }
    .titleBar(HdsNavigationHelper.createTabListTitleBar($r('app.string.tab_history'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .hideBackButton(true)
    .bindToScrollable(HdsNavigationHelper.tabListScrollTargets(this.listScroller))
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])
  }
}
