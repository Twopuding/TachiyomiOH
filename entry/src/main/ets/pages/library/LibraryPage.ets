import router from '@ohos.router';

import { HdsNavigation } from '@kit.UIDesignKit';

import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';

import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';

import { MangaRepository } from '../../repository/MangaRepository';

import { Manga } from '../../model/Manga';

import { LibraryCategory } from '../../model/LibraryCategory';

import { MangaCoverCard } from '../../components/MangaCoverCard';

import { EmptyStateView } from '../../components/EmptyStateView';

import { AppConstants } from '../../common/AppConstants';
import { PageContentInsets } from '../../common/PageContentInsets';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { LibraryTrackFilter, LibraryViewFilter } from '../../common/AppPreferences';
import { TrackIds } from '../../model/TrackConstants';
import { TrackService, TrackerLoginState } from '../../track/TrackService';
import { HistoryEntry } from '../../repository/MangaRepository';
import { LibrarySearchEngine } from '../../service/LibrarySearchEngine';
import { MangaTrack } from '../../model/MangaTrack';



@Component

export struct LibraryPage {

  @State mangaList: Manga[] = [];

  @State categories: LibraryCategory[] = [];

  @State selectedCategoryId: number = 0;

  @State searchQuery: string = '';

  @State loading: boolean = true;

  @State showCategoryManager: boolean = false;

  @State showFilterSheet: boolean = false;

  @State newCategoryName: string = '';

  @State continueEntry: HistoryEntry | null = null;

  @State libraryViewFilter: LibraryViewFilter = LibraryViewFilter.ALL;

  @State libraryTrackFilter: LibraryTrackFilter = LibraryTrackFilter.ALL;

  @State trackerLogins: TrackerLoginState[] = [];

  @StorageLink(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP) navigationBarHeightVp: number = 0;

  private repository: MangaRepository = MangaRepository.getInstance();
  private librarySearchEngine: LibrarySearchEngine = new LibrarySearchEngine();
  private tracksByMangaId: Map<number, MangaTrack[]> = new Map();

  private navEffect = MaterialEffectHelper.getNavigationEffect();
  private listScroller: Scroller = new Scroller();

  private static readonly FILTER_CHIP_HEIGHT: number = 32;

  private static readonly FILTER_ROW_HEIGHT: number = 40;

  private static readonly CATEGORY_TAB_ROW_HEIGHT: number = 48;

  private static readonly CATEGORY_TAB_INDICATOR_WIDTH: number = 28;



  aboutToAppear(): void {

    this.loadLibrary();

  }



  private async loadLibrary(): Promise<void> {

    this.loading = true;

    try {

      this.categories = await this.repository.getLibraryCategories();

      this.libraryViewFilter = this.repository.getLibraryViewFilter();

      this.libraryTrackFilter = this.repository.getLibraryTrackFilter();

      this.trackerLogins = await TrackService.getInstance().getLoginStates();

      this.mangaList = await this.repository.getLibraryManga(this.selectedCategoryId);
      this.tracksByMangaId = await this.repository.getAllTracksGroupedByMangaId();

      this.continueEntry = await this.repository.getContinueReadingEntry();

    } finally {

      this.loading = false;

    }

  }



  private async openContinueReading(manga: Manga): Promise<void> {

    const chapter = await this.repository.getContinueChapter(manga.id);

    if (chapter !== null) {

      router.pushUrl({

        url: 'pages/reader/ReaderPage',

        params: { mangaId: manga.id, chapterId: chapter.id }

      });

    } else {

      router.pushUrl({

        url: 'pages/manga/MangaDetailPage',

        params: { mangaId: manga.id }

      });

    }

  }



  private async selectCategory(categoryId: number): Promise<void> {

    this.selectedCategoryId = categoryId;

    await this.loadLibrary();

  }



  private async selectViewFilter(filter: LibraryViewFilter): Promise<void> {

    await this.repository.setLibraryViewFilter(filter);

    this.libraryViewFilter = filter;

    this.mangaList = await this.repository.getLibraryManga(this.selectedCategoryId);

  }



  private async selectTrackFilter(filter: LibraryTrackFilter): Promise<void> {

    await this.repository.setLibraryTrackFilter(filter);

    this.libraryTrackFilter = filter;

    this.mangaList = await this.repository.getLibraryManga(this.selectedCategoryId);

  }



  private hasActiveFilters(): boolean {

    return this.libraryViewFilter !== LibraryViewFilter.ALL ||

      this.libraryTrackFilter !== LibraryTrackFilter.ALL;

  }



  private isTrackerLoggedIn(syncId: number): boolean {

    for (let i = 0; i < this.trackerLogins.length; i++) {

      if (this.trackerLogins[i].syncId === syncId) {

        return this.trackerLogins[i].loggedIn;

      }

    }

    return false;

  }






  private async resumeContinueReading(): Promise<void> {

    if (this.continueEntry === null) {

      return;

    }

    router.pushUrl({

      url: 'pages/reader/ReaderPage',

      params: {

        mangaId: this.continueEntry.manga.id,

        chapterId: this.continueEntry.chapter.id

      }

    });

  }



  private continueProgressPercent(): number {

    if (this.continueEntry === null) {

      return -1;

    }

    const p = this.continueEntry.chapter.readProgress;

    if (p <= 0) {

      return 0;

    }

    return Math.min(100, Math.round(p * 100));

  }



  private async addCategory(): Promise<void> {

    const name = this.newCategoryName.trim();

    if (name.length === 0) {

      return;

    }

    await this.repository.addLibraryCategory(name);

    this.newCategoryName = '';

    this.categories = await this.repository.getLibraryCategories();

  }



  private async removeCategory(category: LibraryCategory): Promise<void> {

    await this.repository.deleteLibraryCategory(category.id);

    if (this.selectedCategoryId === category.id) {

      this.selectedCategoryId = 0;

    }

    await this.loadLibrary();

  }



  private getFilteredManga(): Manga[] {
    if (this.searchQuery.trim().length === 0) {
      return this.mangaList;
    }
    return this.librarySearchEngine.filterMangaList(
      this.mangaList,
      this.searchQuery,
      this.tracksByMangaId,
      this.trackerLogins
    );
  }



  @Builder

  ViewFilterChip(label: Resource, filter: LibraryViewFilter) {

    Button() {

      Text(label)

    }

      .type(ButtonType.Capsule)

      .height(LibraryPage.FILTER_CHIP_HEIGHT)

      .fontSize(13)

      .fontColor(this.libraryViewFilter === filter ? Color.White : $r('app.color.text_primary'))

      .backgroundColor(this.libraryViewFilter === filter ? $r('app.color.accent') : $r('app.color.surface_variant'))

      .onClick(() => {

        this.selectViewFilter(filter);

      })

  }



  @Builder

  TrackFilterChip(label: Resource, filter: LibraryTrackFilter) {

    Button() {

      Text(label)

    }

      .type(ButtonType.Capsule)

      .height(LibraryPage.FILTER_CHIP_HEIGHT)

      .fontSize(13)

      .fontColor(this.libraryTrackFilter === filter ? Color.White : $r('app.color.text_primary'))

      .backgroundColor(this.libraryTrackFilter === filter ? $r('app.color.accent') : $r('app.color.surface_variant'))

      .onClick(() => {

        this.selectTrackFilter(filter);

      })

  }



  @Builder

  ContinueReadingBanner() {

    if (this.continueEntry !== null) {

      Row({ space: 12 }) {

        if (this.continueEntry.manga.coverUrl.length > 0) {

          Image(this.continueEntry.manga.coverUrl)

            .width(56)

            .height(80)

            .borderRadius(8)

            .objectFit(ImageFit.Cover)

        } else {

          Column() {

            SymbolGlyph($r('sys.symbol.text_book_closed'))

              .fontSize(24)

              .fontColor([$r('app.color.text_tertiary')])

          }

          .width(56)

          .height(80)

          .justifyContent(FlexAlign.Center)

          .backgroundColor($r('app.color.surface_variant'))

          .borderRadius(8)

        }

        Column({ space: 4 }) {

          Text($r('app.string.library_continue_banner'))

            .fontSize(11)

            .fontColor($r('app.color.text_secondary'))

          Text(this.continueEntry.manga.title)

            .fontSize(15)

            .fontWeight(FontWeight.Medium)

            .fontColor($r('app.color.text_primary'))

            .maxLines(1)

            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Text(this.continueEntry.chapter.name)

            .fontSize(12)

            .fontColor($r('app.color.text_secondary'))

            .maxLines(1)

            .textOverflow({ overflow: TextOverflow.Ellipsis })

          if (this.continueProgressPercent() >= 0) {

            Progress({

              value: this.continueProgressPercent(),

              total: 100,

              type: ProgressType.Linear

            })

              .width('100%')

              .height(4)

              .color($r('app.color.accent'))

          }

        }

        .alignItems(HorizontalAlign.Start)

        .layoutWeight(1)

        Button($r('app.string.library_continue_read'))

          .type(ButtonType.Capsule)

          .height(36)

          .fontSize(12)

          .backgroundColor($r('app.color.accent'))

          .fontColor(Color.White)

          .onClick(() => {

            this.resumeContinueReading();

          })

      }

      .width('100%')

      .padding(12)

      .backgroundColor($r('app.color.surface'))

      .borderRadius(12)

      .margin({ bottom: 12 })

      .onClick(() => {

        this.resumeContinueReading();

      })

    }

  }



  @Builder

  ViewFilterScrollRow() {

    Scroll() {

      Row({ space: 8 }) {

        this.ViewFilterChip($r('app.string.library_filter_all'), LibraryViewFilter.ALL)

        this.ViewFilterChip($r('app.string.library_filter_unread'), LibraryViewFilter.UNREAD)

        this.ViewFilterChip($r('app.string.library_filter_reading'), LibraryViewFilter.READING)

        this.ViewFilterChip($r('app.string.library_filter_completed'), LibraryViewFilter.COMPLETED)

      }

      .alignItems(VerticalAlign.Center)

      .height(LibraryPage.FILTER_ROW_HEIGHT)

    }

    .scrollable(ScrollDirection.Horizontal)

    .scrollBar(BarState.Off)

    .width('100%')

    .height(LibraryPage.FILTER_ROW_HEIGHT)

  }



  @Builder

  TrackFilterScrollRow() {

    Scroll() {

      Row({ space: 8 }) {

        this.TrackFilterChip($r('app.string.library_track_filter_all'), LibraryTrackFilter.ALL)

        this.TrackFilterChip($r('app.string.library_track_filter_tracked'), LibraryTrackFilter.TRACKED)

        this.TrackFilterChip($r('app.string.library_track_filter_untracked'), LibraryTrackFilter.UNTRACKED)

        if (this.isTrackerLoggedIn(TrackIds.MYANIMELIST)) {

          this.TrackFilterChip($r('app.string.library_track_filter_mal'), LibraryTrackFilter.MAL)

        }

        if (this.isTrackerLoggedIn(TrackIds.ANILIST)) {

          this.TrackFilterChip($r('app.string.library_track_filter_anilist'), LibraryTrackFilter.ANILIST)

        }

      }

      .alignItems(VerticalAlign.Center)

      .height(LibraryPage.FILTER_ROW_HEIGHT)

    }

    .scrollable(ScrollDirection.Horizontal)

    .scrollBar(BarState.Off)

    .width('100%')

    .height(LibraryPage.FILTER_ROW_HEIGHT)

  }



  @Builder

  CategoryTabItem(label: string | Resource, categoryId: number, selected: boolean) {

    Column({ space: 6 }) {

      Text(label)

        .fontSize(14)

        .fontWeight(selected ? FontWeight.Medium : FontWeight.Regular)

        .fontColor(selected ? $r('app.color.accent') : $r('app.color.text_secondary'))

        .maxLines(1)

        .textOverflow({ overflow: TextOverflow.Ellipsis })



      Row()

        .width(selected ? LibraryPage.CATEGORY_TAB_INDICATOR_WIDTH : 0)

        .height(2)

        .backgroundColor($r('app.color.accent'))

        .borderRadius(1)

    }

    .alignItems(HorizontalAlign.Center)

    .padding({ left: 16, right: 16, top: 8, bottom: 4 })

    .onClick(() => {

      this.selectCategory(categoryId);

    })

  }



  @Builder

  CategoryTabsRow() {

    Column() {

      Scroll() {

        Row({ space: 0 }) {

          this.CategoryTabItem($r('app.string.library_category_all'), 0, this.selectedCategoryId === 0)



          ForEach(this.categories, (category: LibraryCategory) => {

            this.CategoryTabItem(category.name, category.id, this.selectedCategoryId === category.id)

          }, (category: LibraryCategory) => `tab_${category.id}`)



          Button({ type: ButtonType.Circle }) {

            SymbolGlyph($r('sys.symbol.plus'))

              .fontSize(14)

              .fontColor([$r('app.color.accent')])

          }

          .width(32)

          .height(32)

          .margin({ left: 8, right: 4 })

          .backgroundColor($r('app.color.surface_variant'))

          .onClick(() => {

            this.showCategoryManager = true;

          })

        }

        .justifyContent(FlexAlign.Start)

        .alignItems(VerticalAlign.Center)

        .height(LibraryPage.CATEGORY_TAB_ROW_HEIGHT)

      }

      .scrollable(ScrollDirection.Horizontal)

      .scrollBar(BarState.Off)

      .width('100%')

      .height(LibraryPage.CATEGORY_TAB_ROW_HEIGHT)

      .align(Alignment.Start)



      Divider()

        .width('100%')

        .height(1)

        .color($r('app.color.surface_variant'))

    }

    .width('100%')

    .margin({ bottom: 8 })

  }



  @Builder

  FilterSheetPanel() {

    Column({ space: 16 }) {

      Text($r('app.string.library_filter_sheet_title'))

        .fontSize(16)

        .fontWeight(FontWeight.Medium)

        .fontColor($r('app.color.text_primary'))

        .width('100%')



      Column({ space: 8 }) {

        Text($r('app.string.library_filter_dynamic'))

          .fontSize(13)

          .fontColor($r('app.color.text_secondary'))

          .width('100%')



        this.ViewFilterScrollRow()

      }

      .width('100%')

      .alignItems(HorizontalAlign.Start)



      Column({ space: 8 }) {

        Text($r('app.string.library_filter_tracking'))

          .fontSize(13)

          .fontColor($r('app.color.text_secondary'))

          .width('100%')



        this.TrackFilterScrollRow()

      }

      .width('100%')

      .alignItems(HorizontalAlign.Start)



      Button($r('app.string.action_close'))

        .type(ButtonType.Capsule)

        .width('100%')

        .backgroundColor($r('app.color.surface_variant'))

        .fontColor($r('app.color.text_primary'))

        .onClick(() => {

          this.showFilterSheet = false;

        })

    }

    .width('100%')

    .padding(16)

    .backgroundColor($r('app.color.surface'))

    .borderRadius({ topLeft: 16, topRight: 16 })

  }



  @Builder

  LibrarySheetPanel() {

    if (this.showCategoryManager) {

      this.CategoryManagerPanel()

    } else {

      this.FilterSheetPanel()

    }

  }



  @Builder

  CategoryManagerPanel() {

    Column({ space: 12 }) {

      Text($r('app.string.library_manage_categories'))

        .fontSize(16)

        .fontWeight(FontWeight.Medium)

        .fontColor($r('app.color.text_primary'))

        .width('100%')



      Row({ space: 8 }) {

        TextInput({ text: this.newCategoryName, placeholder: $r('app.string.library_category_name_hint') })

          .layoutWeight(1)

          .height(40)

          .onChange((value: string) => {

            this.newCategoryName = value;

          })

        Button($r('app.string.library_category_add'))

          .type(ButtonType.Capsule)

          .height(40)

          .backgroundColor($r('app.color.accent'))

          .fontColor(Color.White)

          .onClick(() => {

            this.addCategory();

          })

      }

      .width('100%')



      ForEach(this.categories, (category: LibraryCategory) => {

        Row() {

          Text(category.name)

            .fontSize(14)

            .fontColor($r('app.color.text_primary'))

            .layoutWeight(1)

          Button($r('app.string.library_category_delete'))

            .type(ButtonType.Capsule)

            .height(28)

            .fontSize(12)

            .backgroundColor($r('app.color.surface_variant'))

            .fontColor($r('app.color.text_secondary'))

            .onClick(() => {

              this.removeCategory(category);

            })

        }

        .width('100%')

        .padding({ top: 4, bottom: 4 })

      }, (category: LibraryCategory) => `${category.id}`)



      Button($r('app.string.action_close'))

        .type(ButtonType.Capsule)

        .width('100%')

        .backgroundColor($r('app.color.surface_variant'))

        .fontColor($r('app.color.text_primary'))

        .onClick(() => {

          this.showCategoryManager = false;

        })

    }

    .width('100%')

    .padding(16)

    .backgroundColor($r('app.color.surface'))

    .borderRadius({ topLeft: 16, topRight: 16 })

  }



  build() {

    HdsNavigation() {

      Column() {

        Column({ space: 12 }) {

          Search({ value: this.searchQuery, placeholder: $r('app.string.library_search_hint') })

            .width('100%')

            .height(40)

            .onChange((value: string) => {

              this.searchQuery = value;

            })



          this.ContinueReadingBanner()

        }

        .width('100%')

        .padding({

          left: PageContentInsets.tabPageHorizontalVp(),

          right: PageContentInsets.tabPageHorizontalVp(),

          top: PageContentInsets.tabPageTopVp()

        })



        this.CategoryTabsRow()



        if (this.loading) {

          Column() {

            LoadingProgress()

              .width(48)

              .height(48)

              .color($r('app.color.accent'))

          }

          .layoutWeight(1)

          .width('100%')

          .justifyContent(FlexAlign.Center)

        } else if (this.getFilteredManga().length === 0) {

          Column() {

            EmptyStateView({

              title: $r('app.string.library_empty_title'),

              description: $r('app.string.library_empty_desc'),

              symbol: $r('sys.symbol.bookshelf')

            })

          }

          .layoutWeight(1)

          .width('100%')

          .padding({

            left: PageContentInsets.tabPageHorizontalVp(),

            right: PageContentInsets.tabPageHorizontalVp()

          })

          .justifyContent(FlexAlign.Center)

        } else {

          Scroll(this.listScroller) {

            GridRow({

              columns: { sm: AppConstants.GRID_COLUMNS_PHONE, md: AppConstants.GRID_COLUMNS_TABLET },

              gutter: { x: 12, y: 16 }

            }) {

              ForEach(this.getFilteredManga(), (manga: Manga) => {

                GridCol() {

                  MangaCoverCard({

                    manga: manga,

                    showContinue: true,

                    progressPercent: -1,

                    onItemClick: (item: Manga) => {

                      router.pushUrl({

                        url: 'pages/manga/MangaDetailPage',

                        params: { mangaId: item.id }

                      });

                    },

                    onContinueClick: (item: Manga) => {

                      this.openContinueReading(item);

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

          .edgeEffect(EdgeEffect.Spring)

          .clip(false)

        }

      }

      .width('100%')

      .height('100%')

      .clip(false)

      .bindSheet(this.showCategoryManager || this.showFilterSheet, this.LibrarySheetPanel(), {

        height: SheetSize.FIT_CONTENT,

        dragBar: true,

        showClose: true,

        onDisappear: () => {

          this.showCategoryManager = false;

          this.showFilterSheet = false;

        }

      })

      .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean) => {

        if (isVisible) {

          this.loadLibrary();

        }

      })

    }

    .titleBar(HdsNavigationHelper.createTabListTitleBar(

      $r('app.string.tab_library'),

      this.navEffect,

      [

        HdsNavigationHelper.createMenuItem($r('sys.symbol.line_3_horizontal'), () => {

          this.showCategoryManager = false;

          this.showFilterSheet = true;

        }),

        HdsNavigationHelper.createMenuItem($r('sys.symbol.folder'), () => {

          this.showFilterSheet = false;

          this.showCategoryManager = true;

        })

      ]

    ))

    .titleMode(HdsNavigationHelper.tabTitleMode())

    .hideBackButton(true)

    .bindToScrollable(HdsNavigationHelper.tabListScrollTargets(this.listScroller))

    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])

  }

}

