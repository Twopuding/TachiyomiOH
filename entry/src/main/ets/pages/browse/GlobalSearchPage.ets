import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaRepository } from '../../repository/MangaRepository';
import { GlobalSearchResult } from '../../repository/SourceCatalogService';
import { MangaCatalogItem } from '../../source/MangaCatalogItem';
import { Manga, createManga } from '../../model/Manga';
import { MangaCoverCard } from '../../components/MangaCoverCard';
import { EmptyStateView } from '../../components/EmptyStateView';

interface GlobalSearchParams {
  initialQuery?: string;
}

@Entry
@Component
export struct GlobalSearchPage {
  @State searchQuery: string = '';
  @State results: GlobalSearchResult[] = [];
  @State isLoading: boolean = false;
  @State errorMessage: string = '';
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();

  aboutToAppear(): void {
    SafeAreaInsets.refreshFromContext(getContext(this));
    const params = router.getParams() as GlobalSearchParams;
    if (params.initialQuery !== undefined && params.initialQuery.trim().length > 0) {
      this.searchQuery = params.initialQuery.trim();
      this.runSearch();
    }
  }

  private async runSearch(): Promise<void> {
    if (this.searchQuery.trim().length === 0) {
      this.results = [];
      return;
    }
    this.isLoading = true;
    this.errorMessage = '';
    try {
      this.results = await this.repository.globalSearch(this.searchQuery, 1);
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
      this.results = [];
    } finally {
      this.isLoading = false;
    }
  }

  private catalogItemToManga(item: MangaCatalogItem): Manga {
    return createManga(
      0,
      item.title,
      item.author,
      item.sourceId,
      item.sourceName,
      0,
      '',
      `remote:${item.url}`,
      Date.now(),
      item.coverUrl
    );
  }

  private openDetail(item: MangaCatalogItem): void {
    router.pushUrl({
      url: 'pages/manga/MangaDetailPage',
      params: {
        sourceId: item.sourceId,
        comicUrl: item.url,
        title: item.title,
        author: item.author,
        coverUrl: item.coverUrl
      }
    });
  }

  build() {
    HdsNavigation() {
      Column({ space: 12 }) {
        Search({ value: this.searchQuery, placeholder: $r('app.string.global_search_hint') })
          .width('100%')
          .onSubmit((value: string) => {
            this.searchQuery = value;
            this.runSearch();
          })
          .onChange((value: string) => {
            this.searchQuery = value;
          })

        Button($r('app.string.global_search_action'))
          .type(ButtonType.Capsule)
          .width('100%')
          .backgroundColor($r('app.color.accent'))
          .fontColor(Color.White)
          .enabled(!this.isLoading)
          .onClick(() => {
            this.runSearch();
          })

        if (this.errorMessage.length > 0) {
          Text(this.errorMessage)
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
        }

        if (this.isLoading) {
          Column() {
            LoadingProgress()
              .width(40)
              .height(40)
              .color($r('app.color.accent'))
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.results.length === 0 && this.searchQuery.trim().length > 0) {
          Column() {
            EmptyStateView({
              title: $r('app.string.source_empty_title'),
              description: $r('app.string.global_search_empty_desc'),
              symbol: $r('sys.symbol.magnifyingglass')
            })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            Column({ space: 16 }) {
              ForEach(this.results, (group: GlobalSearchResult) => {
                Column({ space: 8 }) {
                  Text(group.sourceName)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                    .width('100%')

                  GridRow({ columns: 3, gutter: 10 }) {
                    ForEach(group.items, (item: MangaCatalogItem, index: number) => {
                      GridCol() {
                        MangaCoverCard({
                          manga: this.catalogItemToManga(item),
                          onItemClick: () => {
                            this.openDetail(item);
                          }
                        })
                      }
                    }, (item: MangaCatalogItem, index: number) => `${group.sourceId}_${item.url}_${index}`)
                  }
                }
              }, (group: GlobalSearchResult) => `${group.sourceId}`)
            }
            .width('100%')
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.browse_global_search')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
