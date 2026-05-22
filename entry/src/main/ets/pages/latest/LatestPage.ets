import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { AppPreferences } from '../../common/AppPreferences';
import { MangaRepository } from '../../repository/MangaRepository';
import { LatestFeedService, LatestSourceCursor } from '../../service/LatestFeedService';
import { MangaCatalogItem } from '../../source/MangaCatalogItem';
import { Manga, createManga } from '../../model/Manga';
import { Source } from '../../model/Source';
import { EmptyStateView } from '../../components/EmptyStateView';
import { MangaCoverCard } from '../../components/MangaCoverCard';
import { AppConstants } from '../../common/AppConstants';
import { PageContentInsets } from '../../common/PageContentInsets';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { UpdatesContent } from '../updates/UpdatesContent';

@Component
export struct LatestPage {
  @State sectionIndex: number = AppConstants.LATEST_SECTION_FEED;
  @State catalogItems: MangaCatalogItem[] = [];
  @State cursors: LatestSourceCursor[] = [];
  @State isLoading: boolean = true;
  @State isLoadingMore: boolean = false;
  @State errorMessage: string = '';
  @State showSourcePicker: boolean = false;
  @State eligibleSources: Source[] = [];
  private repository: MangaRepository = MangaRepository.getInstance();
  private feedService: LatestFeedService = LatestFeedService.getInstance();
  private appPrefs: AppPreferences = AppPreferences.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();
  private listScroller: Scroller = new Scroller();
  private updatesScroller: Scroller = new Scroller();
  @StorageLink(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP) navigationBarHeightVp: number = 0;

  aboutToAppear(): void {
    this.reloadFeed();
  }

  private async reloadFeed(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    try {
      const result = await this.feedService.fetchInitial();
      this.catalogItems = result.items;
      this.cursors = result.cursors;
      if (this.catalogItems.length === 0 && this.feedService.getEligibleSources().length === 0) {
        this.errorMessage = '';
      }
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
      this.catalogItems = [];
      this.cursors = [];
    } finally {
      this.isLoading = false;
    }
  }

  private async loadMore(): Promise<void> {
    if (this.isLoadingMore || !this.feedService.hasMorePages(this.cursors)) {
      return;
    }
    this.isLoadingMore = true;
    try {
      const result = await this.feedService.fetchMore(this.cursors);
      this.catalogItems = this.catalogItems.concat(result.items);
      this.cursors = result.cursors;
    } catch (_err) {
      // Ignore load-more errors
    } finally {
      this.isLoadingMore = false;
    }
  }

  private openSourcePicker(): void {
    this.eligibleSources = this.repository.getSources().filter((s: Source) =>
      s.supportsLatest && (!this.appPrefs.hideNsfw || !s.isNsfw)
    );
    this.showSourcePicker = true;
  }

  private catalogToManga(item: MangaCatalogItem): Manga {
    return createManga(
      0,
      item.title,
      item.author,
      item.sourceId,
      item.sourceName,
      0,
      '',
      '',
      0,
      item.coverUrl,
      item.url,
      item.description
    );
  }

  private openDetail(item: MangaCatalogItem): void {
    router.pushUrl({
      url: 'pages/manga/MangaDetailPage',
      params: { sourceId: item.sourceId, comicUrl: item.url }
    });
  }

  @Builder
  SectionSwitcher() {
    Row({ space: 8 }) {
      Button($r('app.string.tab_latest'))
        .type(ButtonType.Capsule)
        .fontColor(this.sectionIndex === AppConstants.LATEST_SECTION_FEED ? Color.White : $r('app.color.text_primary'))
        .backgroundColor(this.sectionIndex === AppConstants.LATEST_SECTION_FEED ?
          $r('app.color.accent') : $r('app.color.surface_variant'))
        .onClick(() => {
          this.sectionIndex = AppConstants.LATEST_SECTION_FEED;
        })
      Button($r('app.string.tab_updates'))
        .type(ButtonType.Capsule)
        .fontColor(this.sectionIndex === AppConstants.LATEST_SECTION_UPDATES ? Color.White : $r('app.color.text_primary'))
        .backgroundColor(this.sectionIndex === AppConstants.LATEST_SECTION_UPDATES ?
          $r('app.color.accent') : $r('app.color.surface_variant'))
        .onClick(() => {
          this.sectionIndex = AppConstants.LATEST_SECTION_UPDATES;
        })
    }
    .width('100%')
    .padding({
      left: PageContentInsets.tabPageHorizontalVp(),
      right: PageContentInsets.tabPageHorizontalVp(),
      top: PageContentInsets.tabPageTopVp()
    })
    .margin({ bottom: 12 })
  }

  @Builder
  SourcePickerPanel() {
    Column({ space: 12 }) {
      Text($r('app.string.latest_pick_sources'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .width('100%')

      Text($r('app.string.latest_pick_sources_hint'))
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')

      ForEach(this.eligibleSources, (source: Source) => {
        Row({ space: 8 }) {
          Text(source.name)
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Toggle({
            type: ToggleType.Switch,
            isOn: this.appPrefs.isLatestSourceSelected(source.id, true)
          })
            .selectedColor($r('app.color.accent'))
            .onChange(async () => {
              await this.repository.toggleLatestFeedSource(source.id);
            })
        }
        .width('100%')
        .padding({ top: 4, bottom: 4 })
      }, (source: Source) => `latest_src_${source.id}`)

      Button($r('app.string.action_close'))
        .type(ButtonType.Capsule)
        .width('100%')
        .backgroundColor($r('app.color.surface_variant'))
        .fontColor($r('app.color.text_primary'))
        .onClick(() => {
          this.showSourcePicker = false;
          this.reloadFeed();
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.surface'))
    .borderRadius({ topLeft: 16, topRight: 16 })
  }

  private getActiveScrollTargets(): Array<Scroller> {
    if (this.sectionIndex === AppConstants.LATEST_SECTION_UPDATES) {
      return HdsNavigationHelper.tabListScrollTargets(this.updatesScroller);
    }
    return HdsNavigationHelper.tabListScrollTargets(this.listScroller);
  }

  build() {
    HdsNavigation() {
      Column() {
        this.SectionSwitcher()

        if (this.sectionIndex === AppConstants.LATEST_SECTION_UPDATES) {
          UpdatesContent({ listScroller: this.updatesScroller })
        } else if (this.isLoading) {
          Column() {
            LoadingProgress()
              .width(48)
              .height(48)
              .color($r('app.color.accent'))
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.catalogItems.length === 0) {
          Column() {
            EmptyStateView({
              title: $r('app.string.latest_empty_title'),
              description: $r('app.string.latest_empty_desc'),
              symbol: $r('sys.symbol.star')
            })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll(this.listScroller) {
            Column({ space: 12 }) {
              GridRow({
                columns: { sm: AppConstants.GRID_COLUMNS_PHONE, md: AppConstants.GRID_COLUMNS_TABLET },
                gutter: { x: 12, y: 16 }
              }) {
                ForEach(this.catalogItems, (item: MangaCatalogItem, index: number) => {
                  GridCol() {
                    Column({ space: 4 }) {
                      MangaCoverCard({
                        manga: this.catalogToManga(item),
                        showContinue: false,
                        onItemClick: () => {
                          this.openDetail(item);
                        }
                      })
                      if (item.sourceName.length > 0) {
                        Text(item.sourceName)
                          .fontSize(10)
                          .fontColor($r('app.color.text_tertiary'))
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                          .width('100%')
                      }
                    }
                  }
                }, (item: MangaCatalogItem, index: number) =>
                  `${item.sourceId}_${item.url}_${index}`)
              }

              if (this.feedService.hasMorePages(this.cursors)) {
                Button(this.isLoadingMore ? $r('app.string.latest_loading') : $r('app.string.latest_load_more'))
                  .type(ButtonType.Capsule)
                  .width('100%')
                  .height(40)
                  .backgroundColor($r('app.color.surface_variant'))
                  .fontColor($r('app.color.text_primary'))
                  .enabled(!this.isLoadingMore)
                  .onClick(() => {
                    this.loadMore();
                  })
              }
            }
            .width('100%')
            .padding({
              left: PageContentInsets.tabPageHorizontalVp(),
              right: PageContentInsets.tabPageHorizontalVp(),
              top: PageContentInsets.tabPageListContentTopVp(),
              bottom: PageContentInsets.tabPageBottomVp(this.navigationBarHeightVp)
            })
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .clip(false)
        }
      }
      .width('100%')
      .height('100%')
      .clip(false)
      .bindSheet(this.showSourcePicker, this.SourcePickerPanel(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: true,
        onDisappear: () => {
          this.showSourcePicker = false;
        }
      })
      .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean) => {
        if (isVisible) {
          this.reloadFeed();
        }
      })
    }
    .titleBar(HdsNavigationHelper.createTabListTitleBar(
      $r('app.string.tab_latest'),
      this.navEffect,
      this.sectionIndex === AppConstants.LATEST_SECTION_FEED ?
        [HdsNavigationHelper.createMenuItem($r('sys.symbol.sort'), () => {
          this.openSourcePicker();
        })] : undefined
    ))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .hideBackButton(true)
    .bindToScrollable(this.getActiveScrollTargets())
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])
  }
}
