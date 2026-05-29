import router from '@ohos.router';
import { HdsNavigation, HdsNavigationBadgeIconOptions } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MangaRepository } from '../../repository/MangaRepository';
import { SavedSearch } from '../../model/SavedSearch';
import { MangaCatalogItem, MangaCatalogPage } from '../../source/MangaCatalogItem';
import { Manga, createManga } from '../../model/Manga';
import { EmptyStateView } from '../../components/EmptyStateView';
import { MangaCoverCard } from '../../components/MangaCoverCard';
import { SourceIds } from '../../source/SourceIds';
import { CopyMangaFilterOption, CopyMangaFilterState } from '../../source/copymanga/CopyMangaFilters';

interface SourceBrowseParams {
  sourceId?: number;
  sourceName?: string;
  /** Plain text search on open. */
  initialQuery?: string;
  /** Tag/genre search (filter when possible). @see TachiyomiSY searchGenre */
  genreSearch?: string;
}

@Entry
@Component
export struct SourceBrowsePage {
  @State sourceId: number = 0;
  @State sourceName: string = '';
  @State searchQuery: string = '';
  @State catalogItems: MangaCatalogItem[] = [];
  @State isLoading: boolean = false;
  @State errorMessage: string = '';
  @State currentPage: number = 1;
  @State hasNextPage: boolean = false;
  @State browseMode: number = 0;
  @State savedSearches: SavedSearch[] = [];
  @State showFilterPanel: boolean = false;
  @State supportsFilters: boolean = false;
  @State copyMangaFilters: CopyMangaFilterState = new CopyMangaFilterState();
  private repository: MangaRepository = MangaRepository.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as SourceBrowseParams;
    if (params.sourceId !== undefined) {
      this.sourceId = params.sourceId;
    }
    if (params.sourceName !== undefined) {
      this.sourceName = params.sourceName;
    }
    this.supportsFilters = this.repository.supportsCopyMangaFilters(this.sourceId);
    if (this.supportsFilters) {
      const source = this.repository.getCopyMangaSource(this.sourceId);
      if (source !== null) {
        this.copyMangaFilters = source.createDefaultFilters();
        source.loadThemeOptions(this.copyMangaFilters).then(() => {
          this.copyMangaFilters = this.copyMangaFilters.clone();
        });
      }
    }
    const unavailable = this.repository.getSourceUnavailableMessage(this.sourceId);
    if (unavailable !== null) {
      this.errorMessage = unavailable;
      return;
    }
    if (params.genreSearch !== undefined && params.genreSearch.trim().length > 0) {
      this.applyGenreSearch(params.genreSearch.trim());
    } else if (params.initialQuery !== undefined && params.initialQuery.trim().length > 0) {
      this.searchQuery = params.initialQuery.trim();
      this.loadPage(1, false);
    } else {
      this.loadPage(1, false);
    }
    this.loadSavedSearches();
  }

  private async applyGenreSearch(genreName: string): Promise<void> {
    try {
      const plan = await this.repository.buildGenreSearchPlan(this.sourceId, genreName);
      if (plan.copyMangaFilters !== null) {
        this.copyMangaFilters = plan.copyMangaFilters.clone();
      }
      if (plan.useCategoryBrowse) {
        this.browseMode = 2;
        this.searchQuery = '';
      } else {
        this.searchQuery = plan.query;
        this.browseMode = 0;
      }
      this.loadPage(1, false);
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
      this.searchQuery = genreName;
      this.loadPage(1, false);
    }
  }

  private async loadSavedSearches(): Promise<void> {
    this.savedSearches = await this.repository.getSavedSearches(this.sourceId);
  }

  private async saveCurrentSearch(): Promise<void> {
    const query = this.searchQuery.trim();
    if (query.length === 0) {
      return;
    }
    await this.repository.saveSearch(this.sourceId, query, query);
    await this.loadSavedSearches();
  }

  private applySavedSearch(entry: SavedSearch): void {
    this.searchQuery = entry.query;
    this.loadPage(1, false);
  }

  private async loadPage(page: number, append: boolean): Promise<void> {
    if (this.isLoading) {
      return;
    }
    this.isLoading = true;
    this.errorMessage = '';
    try {
      let result: MangaCatalogPage;
      const query = this.searchQuery.trim();
      if (query.length > 0) {
        const filters = this.supportsFilters ? this.copyMangaFilters : undefined;
        result = await this.repository.browseSearch(this.sourceId, query, page, filters);
      } else if (this.browseMode === 1) {
        result = await this.repository.browseLatest(this.sourceId, page);
      } else if (this.browseMode === 2 && this.supportsFilters) {
        const source = this.repository.getCopyMangaSource(this.sourceId);
        if (source === null) {
          throw new Error('图源不支持筛选');
        }
        result = await source.fetchBrowse(page, this.copyMangaFilters);
      } else {
        result = await this.repository.browsePopular(this.sourceId, page);
      }
      if (append) {
        this.catalogItems = this.catalogItems.concat(result.items);
      } else {
        this.catalogItems = result.items;
      }
      this.currentPage = page;
      this.hasNextPage = result.hasNextPage;
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      this.errorMessage = message;
      if (!append) {
        this.catalogItems = [];
      }
    } finally {
      this.isLoading = false;
    }
  }

  private resetFilters(): void {
    this.copyMangaFilters.resetCategoryFilters();
    this.copyMangaFilters.searchScopeIndex = 0;
    if (this.browseMode === 2) {
      this.loadPage(1, false);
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

  private async addToLibrary(item: MangaCatalogItem): Promise<void> {
    await this.repository.addCatalogItemToLibrary(item);
  }

  @Builder
  FilterOptionChip(label: string, selected: boolean, onTap: () => void) {
    Button(label)
      .type(ButtonType.Capsule)
      .height(32)
      .fontSize(12)
      .fontColor(selected ? Color.White : $r('app.color.text_primary'))
      .backgroundColor(selected ? $r('app.color.accent') : $r('app.color.surface_variant'))
      .onClick(onTap)
  }

  @Builder
  FilterSelectRow(
    title: Resource,
    options: CopyMangaFilterOption[],
    selectedIndex: number,
    onSelect: (index: number) => void
  ) {
    Column({ space: 6 }) {
      Text(title)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
      Scroll() {
        Row({ space: 8 }) {
          ForEach(options, (opt: CopyMangaFilterOption, index: number) => {
            this.FilterOptionChip(opt.label, selectedIndex === index, () => {
              onSelect(index);
            })
          }, (opt: CopyMangaFilterOption, index: number) => `${opt.value}_${index}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  CopyMangaFilterPanel() {
    Column({ space: 12 }) {
      Text($r('app.string.source_filter_hint'))
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')

      this.FilterSelectRow(
        $r('app.string.source_filter_search_scope'),
        CopyMangaFilterState.searchScopeOptions(),
        this.copyMangaFilters.searchScopeIndex,
        (index: number) => {
          this.copyMangaFilters.searchScopeIndex = index;
          this.loadPage(1, false);
        }
      )

      this.FilterSelectRow(
        $r('app.string.source_filter_rank'),
        CopyMangaFilterState.rankOptions(),
        this.copyMangaFilters.rankIndex,
        (index: number) => {
          this.copyMangaFilters.rankIndex = index;
          if (this.browseMode === 2) {
            this.loadPage(1, false);
          }
        }
      )

      Row({ space: 8 }) {
        Column({ space: 6 }) {
          this.FilterSelectRow(
            $r('app.string.source_filter_sort'),
            CopyMangaFilterState.sortOptions(),
            this.copyMangaFilters.sortIndex,
            (index: number) => {
              this.copyMangaFilters.sortIndex = index;
              if (this.browseMode === 2) {
                this.loadPage(1, false);
              }
            }
          )
        }
        .layoutWeight(1)

        Button(this.copyMangaFilters.sortAscending ? $r('app.string.source_sort_asc') : $r('app.string.source_sort_desc'))
          .type(ButtonType.Capsule)
          .height(32)
          .fontSize(12)
          .backgroundColor($r('app.color.surface_variant'))
          .fontColor($r('app.color.accent'))
          .onClick(() => {
            this.copyMangaFilters.sortAscending = !this.copyMangaFilters.sortAscending;
            if (this.browseMode === 2) {
              this.loadPage(1, false);
            }
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      this.FilterSelectRow(
        $r('app.string.source_filter_top'),
        CopyMangaFilterState.topOptions(),
        this.copyMangaFilters.topIndex,
        (index: number) => {
          this.copyMangaFilters.topIndex = index;
          if (this.browseMode === 2) {
            this.loadPage(1, false);
          }
        }
      )

      if (this.copyMangaFilters.themesLoading) {
        Text($r('app.string.source_filter_theme_loading'))
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      } else {
        this.FilterSelectRow(
          $r('app.string.source_filter_theme'),
          this.copyMangaFilters.themeOptions,
          this.copyMangaFilters.themeIndex,
          (index: number) => {
            this.copyMangaFilters.themeIndex = index;
            if (this.browseMode === 2) {
              this.loadPage(1, false);
            }
          }
        )
      }

      Button($r('app.string.source_filter_reset'))
        .type(ButtonType.Capsule)
        .width('100%')
        .height(36)
        .backgroundColor($r('app.color.surface_variant'))
        .fontColor($r('app.color.accent'))
        .onClick(() => {
          this.resetFilters();
        })
    }
    .width('100%')
    .padding(12)
    .backgroundColor($r('app.color.surface'))
    .borderRadius(12)
  }

  build() {
    HdsNavigation() {
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          Search({ value: this.searchQuery, placeholder: $r('app.string.source_search_hint') })
            .layoutWeight(1)
            .onSubmit((value: string) => {
              this.searchQuery = value;
              this.loadPage(1, false);
            })
            .onChange((value: string) => {
              this.searchQuery = value;
            })

          Button({ type: ButtonType.Capsule }) {
            SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(16)
              .fontColor([$r('app.color.accent')])
          }
          .width(40)
          .height(40)
          .backgroundColor($r('app.color.surface_variant'))
          .onClick(() => {
            this.loadPage(1, false);
          })

          if (this.searchQuery.trim().length > 0) {
            Button({ type: ButtonType.Capsule }) {
              SymbolGlyph($r('sys.symbol.bookmark'))
                .fontSize(16)
                .fontColor([$r('app.color.accent')])
            }
            .width(40)
            .height(40)
            .backgroundColor($r('app.color.surface_variant'))
            .onClick(() => {
              this.saveCurrentSearch();
            })
          }
        }

        if (this.savedSearches.length > 0) {
          Scroll() {
            Row({ space: 8 }) {
              ForEach(this.savedSearches, (entry: SavedSearch) => {
                Button(entry.name)
                  .type(ButtonType.Capsule)
                  .height(32)
                  .fontSize(12)
                  .backgroundColor($r('app.color.surface_variant'))
                  .fontColor($r('app.color.accent'))
                  .onClick(() => {
                    this.applySavedSearch(entry);
                  })
              }, (entry: SavedSearch) => `${entry.id}`)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
        }

        Scroll() {
          Row({ space: 8 }) {
            Button(this.browseMode === 0 ? $r('app.string.source_tab_popular') : $r('app.string.source_tab_popular'))
              .type(ButtonType.Capsule)
              .fontColor(this.browseMode === 0 ? Color.White : $r('app.color.text_primary'))
              .backgroundColor(this.browseMode === 0 ? $r('app.color.accent') : $r('app.color.surface_variant'))
              .onClick(() => {
                this.browseMode = 0;
                this.loadPage(1, false);
              })

            Button($r('app.string.source_tab_latest'))
              .type(ButtonType.Capsule)
              .fontColor(this.browseMode === 1 ? Color.White : $r('app.color.text_primary'))
              .backgroundColor(this.browseMode === 1 ? $r('app.color.accent') : $r('app.color.surface_variant'))
              .onClick(() => {
                this.browseMode = 1;
                this.loadPage(1, false);
              })

            if (this.supportsFilters) {
              Button($r('app.string.source_tab_filter'))
                .type(ButtonType.Capsule)
                .fontColor(this.browseMode === 2 ? Color.White : $r('app.color.text_primary'))
                .backgroundColor(this.browseMode === 2 ? $r('app.color.accent') : $r('app.color.surface_variant'))
                .onClick(() => {
                  this.browseMode = 2;
                  this.loadPage(1, false);
                })
            }
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')

        if (this.supportsFilters && this.showFilterPanel) {
          this.CopyMangaFilterPanel()
        }

        if (this.errorMessage.length > 0) {
          Text(this.errorMessage)
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
        }

        if (this.isLoading && this.catalogItems.length === 0) {
          Column() {
            LoadingProgress()
              .width(48)
              .height(48)
              .color($r('app.color.accent'))
            Text($r('app.string.source_loading'))
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: 8 })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.catalogItems.length === 0) {
          Column() {
            EmptyStateView({
              title: $r('app.string.source_empty_title'),
              description: $r('app.string.source_empty_desc'),
              symbol: $r('sys.symbol.book')
            })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            GridRow({ columns: 3, gutter: 12 }) {
              ForEach(this.catalogItems, (item: MangaCatalogItem, index: number) => {
                GridCol() {
                  Column({ space: 6 }) {
                    MangaCoverCard({
                      manga: this.catalogItemToManga(item),
                      onItemClick: () => {
                        router.pushUrl({
                          url: 'pages/manga/MangaDetailPage',
                          params: {
                            sourceId: this.sourceId,
                            comicUrl: item.url,
                            title: item.title,
                            author: item.author,
                            coverUrl: item.coverUrl
                          }
                        });
                      }
                    })
                    Button($r('app.string.source_add_library'))
                      .type(ButtonType.Capsule)
                      .width('100%')
                      .height(32)
                      .fontSize(12)
                      .backgroundColor($r('app.color.surface_variant'))
                      .fontColor($r('app.color.accent'))
                      .onClick(() => {
                        this.addToLibrary(item);
                      })
                  }
                }
              }, (item: MangaCatalogItem, index: number) => `${item.url}_${index}`)
            }
            .width('100%')
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)

          if (this.hasNextPage) {
            Button($r('app.string.source_load_more'))
              .type(ButtonType.Capsule)
              .width('100%')
              .height(40)
              .backgroundColor($r('app.color.surface_variant'))
              .fontColor($r('app.color.accent'))
              .enabled(!this.isLoading)
              .onClick(() => {
                this.loadPage(this.currentPage + 1, true);
              })
          }
        }
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar(
      this.sourceName.length > 0 ? this.sourceName : $r('app.string.tab_browse'),
      this.buildTitleMenuItems()
    ))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }

  private buildTitleMenuItems(): HdsNavigationBadgeIconOptions[] {
    const items: HdsNavigationBadgeIconOptions[] = [];
    if (this.sourceId === SourceIds.LOCAL) {
      items.push(HdsNavigationHelper.createMenuItem($r('sys.symbol.folder'), () => {
        router.pushUrl({ url: 'pages/local/LocalSourcePage' });
      }));
    }
    if (this.supportsFilters) {
      items.push(HdsNavigationHelper.createMenuItem($r('sys.symbol.gearshape'), () => {
        router.pushUrl({ url: 'pages/browse/CopyMangaSettingsPage' });
      }));
      items.push(HdsNavigationHelper.createMenuItem($r('sys.symbol.line_3_horizontal'), () => {
        this.showFilterPanel = !this.showFilterPanel;
      }));
    }
    return items;
  }
}
