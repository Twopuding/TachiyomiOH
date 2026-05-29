import router from '@ohos.router';
import { MangaRepository } from '../../repository/MangaRepository';
import { Manga } from '../../model/Manga';
import { MangaCoverCard } from '../../components/MangaCoverCard';
import { EmptyStateView } from '../../components/EmptyStateView';
import { AppConstants } from '../../common/AppConstants';
import { PageContentInsets } from '../../common/PageContentInsets';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { LatestTabRefreshSignal } from '../../common/LatestTabRefreshSignal';
import { LibraryUpdateResult } from '../../service/LibraryUpdateService';

/** Minimum pull distance (vp) before release triggers refresh. */
const UPDATES_PULL_REFRESH_OFFSET_VP: number = 64;

@Component
export struct UpdatesContent {
  @State updates: Manga[] = [];
  @State loading: boolean = true;
  @State checkingUpdates: boolean = false;
  @State updateStatus: string = '';
  @State isPullRefreshing: boolean = false;
  @State updatesInitialized: boolean = false;
  @StorageLink(LatestTabRefreshSignal.NONCE_KEY) @Watch('onExternalRefreshRequest') refreshNonce: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  listScroller: Scroller = new Scroller();
  @StorageLink(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP) navigationBarHeightVp: number = 0;

  aboutToAppear(): void {
    if (!this.updatesInitialized) {
      this.loadUpdates(true);
    }
  }

  private onExternalRefreshRequest(): void {
    this.refreshFromUser();
  }

  private refreshFromUser(): void {
    if (this.checkingUpdates) {
      return;
    }
    this.loadUpdates(false);
  }

  private async loadUpdates(showFullScreenLoading: boolean): Promise<void> {
    if (showFullScreenLoading) {
      this.loading = true;
    }
    try {
      this.updates = await this.repository.getRecentUpdates();
      this.updatesInitialized = true;
    } finally {
      if (showFullScreenLoading) {
        this.loading = false;
      }
      this.isPullRefreshing = false;
    }
  }

  private async onPullRefresh(): Promise<void> {
    if (this.checkingUpdates) {
      this.isPullRefreshing = false;
      return;
    }
    await this.loadUpdates(false);
  }

  private async checkLibraryUpdates(): Promise<void> {
    if (this.checkingUpdates) {
      return;
    }
    this.checkingUpdates = true;
    this.updateStatus = '';
    try {
      const result: LibraryUpdateResult = await this.repository.checkLibraryUpdates((progress) => {
        this.updateStatus = `${progress.current}/${progress.total} ${progress.mangaTitle}`;
      });
      this.updateStatus = this.formatUpdateSummary(result);
      await this.loadUpdates(false);
    } catch (err) {
      this.updateStatus = err instanceof Error ? err.message : String(err);
    } finally {
      this.checkingUpdates = false;
    }
  }

  private formatUpdateSummary(result: LibraryUpdateResult): string {
    if (result.checked === 0) {
      return '没有可检查的在线漫画';
    }
    return `已检查 ${result.checked} 部，${result.updated} 部有新章节（共 ${result.newChaptersTotal} 话）` +
      (result.failed > 0 ? `，${result.failed} 部失败` : '');
  }

  @Builder
  UpdatesListBody() {
    if (this.loading) {
      Column() {
        LoadingProgress()
          .width(48)
          .height(48)
          .color($r('app.color.accent'))
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    } else if (this.updates.length === 0) {
      Column() {
        EmptyStateView({
          title: $r('app.string.updates_empty_title'),
          description: $r('app.string.updates_empty_desc'),
          symbol: $r('sys.symbol.bell')
        })
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    } else {
      Scroll(this.listScroller) {
        GridRow({
          columns: { sm: AppConstants.GRID_COLUMNS_PHONE, md: AppConstants.GRID_COLUMNS_TABLET },
          gutter: { x: 12, y: 16 }
        }) {
          ForEach(this.updates, (manga: Manga) => {
            GridCol() {
              MangaCoverCard({
                manga: manga,
                onItemClick: (item: Manga) => {
                  router.pushUrl({
                    url: 'pages/manga/MangaDetailPage',
                    params: { mangaId: item.id }
                  });
                }
              })
            }
          }, (manga: Manga) => `${manga.id}`)
        }
        .width('100%')
        .padding({
          left: PageContentInsets.tabPageHorizontalVp(),
          right: PageContentInsets.tabPageHorizontalVp(),
          bottom: PageContentInsets.tabPageBottomVp(this.navigationBarHeightVp)
        })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .clip(false)
    }
  }

  build() {
    Column() {
      Row() {
        Column({ space: 4 }) {
          Text($r('app.string.updates_subtitle'))
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
          if (this.updateStatus.length > 0) {
            Text(this.updateStatus)
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button({ type: ButtonType.Capsule }) {
          Row({ space: 4 }) {
            if (this.checkingUpdates) {
              LoadingProgress()
                .width(16)
                .height(16)
                .color($r('app.color.accent'))
            } else {
              SymbolGlyph($r('sys.symbol.arrow_clockwise'))
                .fontSize(14)
                .fontColor([$r('app.color.accent')])
            }
            Text($r('app.string.updates_check_library'))
              .fontSize(13)
              .fontColor($r('app.color.accent'))
          }
        }
        .height(32)
        .backgroundColor($r('app.color.surface_variant'))
        .enabled(!this.checkingUpdates)
        .onClick(() => {
          this.checkLibraryUpdates();
        })
      }
      .width('100%')
      .padding({
        left: PageContentInsets.tabPageHorizontalVp(),
        right: PageContentInsets.tabPageHorizontalVp()
      })
      .margin({ bottom: 12 })

      Refresh({ refreshing: $$this.isPullRefreshing }) {
        this.UpdatesListBody()
      }
      .layoutWeight(1)
      .width('100%')
      .refreshOffset(UPDATES_PULL_REFRESH_OFFSET_VP)
      .pullToRefresh(true)
      .onRefreshing(() => {
        this.onPullRefresh();
      })
    }
    .width('100%')
    .height('100%')
    .clip(false)
  }
}
