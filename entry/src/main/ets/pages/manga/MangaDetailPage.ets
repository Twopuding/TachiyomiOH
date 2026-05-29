import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { HdsNavigation, HdsNavigationBadgeIconOptions } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { CoverShareHelper } from '../../common/CoverShareHelper';
import { ClipboardHelper } from '../../common/ClipboardHelper';
import { GenreTagHelper } from '../../common/GenreTagHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaRepository } from '../../repository/MangaRepository';
import { Manga } from '../../model/Manga';
import { Chapter } from '../../model/Chapter';
import { MangaCatalogItem } from '../../source/MangaCatalogItem';
import { LibraryCategory } from '../../model/LibraryCategory';
import { MangaTrack } from '../../model/MangaTrack';
import { trackerDisplayName } from '../../model/TrackConstants';
import { TrackService, TrackerLoginState } from '../../track/TrackService';
import { MergedMangaData } from '../../model/MergedMangaReference';
import { SourceIds } from '../../source/SourceIds';

interface MangaDetailParams {
  mangaId?: number;
  sourceId?: number;
  comicUrl?: string;
  title?: string;
  author?: string;
  coverUrl?: string;
}

@Entry
@Component
export struct MangaDetailPage {
  @State mangaId: number = 0;
  @State sourceId: number = 0;
  @State comicUrl: string = '';
  @State manga: Manga | null = null;
  @State catalogItem: MangaCatalogItem | null = null;
  @State chapters: Chapter[] = [];
  @State isLoading: boolean = true;
  @State isRefreshingChapters: boolean = false;
  @State errorMessage: string = '';
  @State inLibrary: boolean = false;
  @State libraryCategories: LibraryCategory[] = [];
  @State mangaCategoryIds: number[] = [];
  @State downloadedChapterIds: number[] = [];
  @State downloadingChapterId: number = 0;
  @State downloadProgress: string = '';
  @State mangaTracks: MangaTrack[] = [];
  @State trackerLogins: TrackerLoginState[] = [];
  @State showOverflowSheet: boolean = false;
  @State showTagActionSheet: boolean = false;
  @State selectedTag: string = '';
  @State displayTags: string[] = [];
  @State shareStatus: string = '';
  @State mergedData: MergedMangaData | null = null;
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();

  aboutToAppear(): void {
    SafeAreaInsets.refreshFromContext(getContext(this));
    const params = router.getParams() as MangaDetailParams;
    if (params.mangaId !== undefined && params.mangaId > 0) {
      this.mangaId = params.mangaId;
    }
    if (params.sourceId !== undefined) {
      this.sourceId = params.sourceId;
    }
    if (params.comicUrl !== undefined) {
      this.comicUrl = params.comicUrl;
    }
    this.loadDetail();
  }

  private async loadDetail(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    try {
      if (this.mangaId > 0) {
        const manga = await this.repository.getMangaById(this.mangaId);
        if (manga === null) {
          this.errorMessage = '漫画不存在';
          return;
        }
        this.manga = manga;
        this.sourceId = manga.sourceId;
        this.comicUrl = this.repository.resolveComicUrl(manga);
        this.inLibrary = manga.isFavorite;
        await this.loadMangaCategories();
        this.chapters = await this.repository.getChaptersForManga(manga.id);
        await this.loadDownloadedChapters();
        await this.loadTracks();
        await this.loadMergedData();
        if (this.chapters.length === 0 && this.comicUrl.length > 0) {
          await this.refreshChapters(false);
        }
      } else if (this.sourceId > 0 && this.comicUrl.length > 0) {
        const details = await this.repository.fetchCatalogDetails(this.sourceId, this.comicUrl);
        this.catalogItem = details;
        const existing = await this.repository.findMangaBySourceUrl(this.sourceId, this.comicUrl);
        if (existing !== null) {
          this.manga = existing;
          this.mangaId = existing.id;
          this.inLibrary = true;
          await this.loadMangaCategories();
          this.chapters = await this.repository.getChaptersForManga(existing.id);
          await this.loadDownloadedChapters();
          await this.loadTracks();
          await this.loadMergedData();
        }
      } else {
        this.errorMessage = '无效的漫画参数';
      }
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.isLoading = false;
      this.refreshDisplayTags();
    }
  }

  private async loadDownloadedChapters(): Promise<void> {
    const ids: number[] = [];
    for (let i = 0; i < this.chapters.length; i++) {
      const ch = this.chapters[i];
      if (ch.id > 0 && await this.repository.isChapterDownloaded(ch.id)) {
        ids.push(ch.id);
      }
    }
    this.downloadedChapterIds = ids;
  }

  private async downloadChapter(chapter: Chapter): Promise<void> {
    if (this.mangaId <= 0 || chapter.id <= 0 || this.downloadingChapterId > 0) {
      return;
    }
    this.downloadingChapterId = chapter.id;
    this.downloadProgress = '';
    try {
      const dlMangaId = chapter.mangaId > 0 ? chapter.mangaId : this.mangaId;
      await this.repository.downloadChapter(dlMangaId, chapter.id, (progress) => {
        this.downloadProgress = `${progress.current}/${progress.total}`;
      });
      if (this.downloadedChapterIds.indexOf(chapter.id) < 0) {
        this.downloadedChapterIds = [...this.downloadedChapterIds, chapter.id];
      }
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.downloadingChapterId = 0;
      this.downloadProgress = '';
    }
  }

  private isChapterDownloaded(chapterId: number): boolean {
    return this.downloadedChapterIds.indexOf(chapterId) >= 0;
  }

  private async loadTracks(): Promise<void> {
    if (this.mangaId <= 0) {
      this.mangaTracks = [];
      return;
    }
    this.mangaTracks = await this.repository.getTracksForManga(this.mangaId);
    this.trackerLogins = await TrackService.getInstance().getLoginStates();
  }

  private openTrackBind(syncId: number): void {
    router.pushUrl({
      url: 'pages/track/TrackBindPage',
      params: {
        mangaId: this.mangaId,
        mangaTitle: this.getDisplayTitle(),
        syncId
      }
    });
  }

  private async removeTrack(syncId: number): Promise<void> {
    await this.repository.removeTrack(this.mangaId, syncId);
    await this.loadTracks();
  }

  private hasTrackFor(syncId: number): boolean {
    for (let i = 0; i < this.mangaTracks.length; i++) {
      if (this.mangaTracks[i].syncId === syncId) {
        return true;
      }
    }
    return false;
  }

  private async loadMangaCategories(): Promise<void> {
    if (this.mangaId <= 0) {
      this.libraryCategories = [];
      this.mangaCategoryIds = [];
      return;
    }
    this.libraryCategories = await this.repository.getLibraryCategories();
    this.mangaCategoryIds = await this.repository.getCategoryIdsForManga(this.mangaId);
  }

  private async toggleCategory(categoryId: number): Promise<void> {
    if (this.mangaId <= 0) {
      return;
    }
    await this.repository.toggleMangaCategory(this.mangaId, categoryId);
    this.mangaCategoryIds = await this.repository.getCategoryIdsForManga(this.mangaId);
  }

  private isCategorySelected(categoryId: number): boolean {
    return this.mangaCategoryIds.indexOf(categoryId) >= 0;
  }

  private async refreshChapters(showSpinner: boolean): Promise<void> {
    if (this.mangaId <= 0) {
      return;
    }
    if (showSpinner) {
      this.isRefreshingChapters = true;
    }
    try {
      this.chapters = await this.repository.syncChaptersFromSource(this.mangaId, true);
      await this.loadMergedData();
      await this.loadDownloadedChapters();
      const updated = await this.repository.getMangaById(this.mangaId);
      if (updated !== null) {
        this.manga = updated;
      }
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.isRefreshingChapters = false;
    }
  }

  private async toggleLibrary(): Promise<void> {
    if (this.inLibrary && this.manga !== null) {
      await this.repository.removeFromLibrary(this.manga.id);
      this.inLibrary = false;
      this.mangaId = 0;
      this.manga = null;
      return;
    }
    const item = this.catalogItem ?? this.mangaToCatalogItem();
    if (item === null) {
      return;
    }
    const manga = await this.repository.ensureMangaInLibraryFromCatalog(item);
    this.manga = manga;
    this.mangaId = manga.id;
    this.inLibrary = true;
    await this.loadMangaCategories();
    await this.refreshChapters(false);
  }

  private mangaToCatalogItem(): MangaCatalogItem | null {
    if (this.manga === null) {
      return null;
    }
    const item = new MangaCatalogItem();
    item.title = this.manga.title;
    item.author = this.manga.author;
    item.coverUrl = this.manga.coverUrl;
    item.url = this.repository.resolveComicUrl(this.manga);
    item.sourceId = this.manga.sourceId;
    item.sourceName = this.manga.sourceName;
    item.description = this.manga.description;
    item.genre = this.manga.genre;
    return item;
  }

  private getDisplayTitle(): string {
    if (this.manga !== null) {
      return this.manga.title;
    }
    if (this.catalogItem !== null) {
      return this.catalogItem.title;
    }
    return '';
  }

  private getDisplayAuthor(): string {
    if (this.manga !== null) {
      if (this.manga.artist.length > 0 && this.manga.author.length > 0) {
        return `${this.manga.author} / ${this.manga.artist}`;
      }
      if (this.manga.artist.length > 0) {
        return this.manga.artist;
      }
      return this.manga.author;
    }
    if (this.catalogItem !== null) {
      return this.catalogItem.author;
    }
    return '';
  }

  private openEditInfo(): void {
    if (this.mangaId <= 0) {
      return;
    }
    this.showOverflowSheet = false;
    router.pushUrl({
      url: 'pages/manga/MangaEditInfoPage',
      params: { mangaId: this.mangaId }
    });
  }

  private openRecommends(): void {
    if (this.mangaId <= 0) {
      return;
    }
    this.showOverflowSheet = false;
    router.pushUrl({
      url: 'pages/manga/MangaRecommendsPage',
      params: { mangaId: this.mangaId }
    });
  }

  private async loadMergedData(): Promise<void> {
    if (this.mangaId <= 0) {
      this.mergedData = null;
      return;
    }
    this.mergedData = await this.repository.getMergedMangaData(this.mangaId);
  }

  private hasMergedSources(): boolean {
    return this.mergedData !== null && this.mergedData.references.length > 0;
  }

  private isMergedShell(): boolean {
    return this.manga !== null && this.manga.sourceId === SourceIds.MERGED;
  }

  private openMerge(): void {
    if (this.mangaId <= 0 || this.manga === null) {
      return;
    }
    this.showOverflowSheet = false;
    router.pushUrl({
      url: 'pages/manga/MergeSourcePickPage',
      params: {
        fromMangaId: this.mangaId,
        fromTitle: this.manga.title,
        excludeSourceId: this.manga.sourceId
      }
    });
  }

  private openMergeSettings(): void {
    if (this.mangaId <= 0) {
      return;
    }
    this.showOverflowSheet = false;
    router.pushUrl({
      url: 'pages/manga/MergedMangaSettingsPage',
      params: { mangaId: this.mangaId }
    });
  }

  private openMigrate(): void {
    if (this.mangaId <= 0 || this.manga === null) {
      return;
    }
    this.showOverflowSheet = false;
    router.pushUrl({
      url: 'pages/migration/MigrateMangaListPage',
      params: {
        sourceId: this.manga.sourceId,
        sourceName: this.manga.sourceName,
        focusMangaId: this.mangaId
      }
    });
  }

  private async shareCover(): Promise<void> {
    const cover = this.getDisplayCover();
    if (cover.length === 0) {
      this.shareStatus = '无封面可分享';
      return;
    }
    this.showOverflowSheet = false;
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      await CoverShareHelper.shareCoverUrl(ctx, cover, this.getDisplayTitle());
    } catch (err) {
      this.shareStatus = CoverShareHelper.formatShareError(err as Error);
    }
  }

  @Builder
  OverflowSheet() {
    Column({ space: 4 }) {
      if (this.inLibrary && this.mangaId > 0) {
        Button($r('app.string.action_edit_info'))
          .type(ButtonType.Normal)
          .width('100%')
          .backgroundColor(Color.Transparent)
          .fontColor($r('app.color.text_primary'))
          .onClick(() => {
            this.openEditInfo();
          })
        Button($r('app.string.az_recommends'))
          .type(ButtonType.Normal)
          .width('100%')
          .backgroundColor(Color.Transparent)
          .fontColor($r('app.color.text_primary'))
          .onClick(() => {
            this.openRecommends();
          })
        Button($r('app.string.action_migrate'))
          .type(ButtonType.Normal)
          .width('100%')
          .backgroundColor(Color.Transparent)
          .fontColor($r('app.color.text_primary'))
          .onClick(() => {
            this.openMigrate();
          })
        Button($r('app.string.action_merge'))
          .type(ButtonType.Normal)
          .width('100%')
          .backgroundColor(Color.Transparent)
          .fontColor($r('app.color.text_primary'))
          .onClick(() => {
            this.openMerge();
          })
        if (this.hasMergedSources() || this.isMergedShell()) {
          Button($r('app.string.action_merge_settings'))
            .type(ButtonType.Normal)
            .width('100%')
            .backgroundColor(Color.Transparent)
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              this.openMergeSettings();
            })
        }
      }
      Button($r('app.string.action_share'))
        .type(ButtonType.Normal)
        .width('100%')
        .backgroundColor(Color.Transparent)
        .fontColor($r('app.color.text_primary'))
        .onClick(() => {
          this.shareCover();
        })
      Button($r('app.string.action_refresh'))
        .type(ButtonType.Normal)
        .width('100%')
        .backgroundColor(Color.Transparent)
        .fontColor($r('app.color.text_primary'))
        .enabled(this.inLibrary && this.mangaId > 0)
        .onClick(() => {
          this.showOverflowSheet = false;
          this.refreshChapters(true);
        })
    }
    .width('100%')
    .padding(16)
  }

  private buildTitleMenuItems(): HdsNavigationBadgeIconOptions[] {
    return [
      HdsNavigationHelper.createMenuItem($r('sys.symbol.ellipsis_circle'), () => {
        this.showOverflowSheet = true;
      })
    ];
  }

  private getDisplayCover(): string {
    if (this.manga !== null && this.manga.coverUrl.length > 0) {
      return this.manga.coverUrl;
    }
    if (this.catalogItem !== null) {
      return this.catalogItem.coverUrl;
    }
    return '';
  }

  private getDisplayDescription(): string {
    if (this.manga !== null && this.manga.description.length > 0) {
      return this.manga.description;
    }
    if (this.catalogItem !== null) {
      return this.catalogItem.description;
    }
    return '';
  }

  private getDisplayGenre(): string {
    if (this.manga !== null && this.manga.genre.length > 0) {
      return this.manga.genre;
    }
    if (this.catalogItem !== null && this.catalogItem.genre.length > 0) {
      return this.catalogItem.genre;
    }
    return '';
  }

  private refreshDisplayTags(): void {
    this.displayTags = GenreTagHelper.parse(this.getDisplayGenre());
  }

  private openTagActions(tag: string): void {
    this.selectedTag = tag;
    this.showTagActionSheet = true;
  }

  private searchTagOnSource(): void {
    const tag = this.selectedTag;
    this.showTagActionSheet = false;
    if (tag.length === 0 || this.sourceId <= 0) {
      return;
    }
    const sourceName = this.manga?.sourceName ?? this.catalogItem?.sourceName ?? '';
    router.pushUrl({
      url: 'pages/browse/SourceBrowsePage',
      params: {
        sourceId: this.sourceId,
        sourceName: sourceName,
        genreSearch: tag
      }
    });
  }

  private searchTagGlobally(): void {
    const tag = this.selectedTag;
    this.showTagActionSheet = false;
    if (tag.length === 0) {
      return;
    }
    router.pushUrl({
      url: 'pages/browse/GlobalSearchPage',
      params: { initialQuery: tag }
    });
  }

  private copySelectedTag(): void {
    if (this.selectedTag.length > 0) {
      ClipboardHelper.copyText(this.selectedTag);
      this.shareStatus = '已复制标签';
    }
    this.showTagActionSheet = false;
  }

  @Builder
  TagActionSheet() {
    Column({ space: 4 }) {
      Text(this.selectedTag)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ bottom: 8 })
      Button($r('app.string.action_search'))
        .type(ButtonType.Normal)
        .width('100%')
        .backgroundColor(Color.Transparent)
        .fontColor($r('app.color.text_primary'))
        .onClick(() => {
          this.searchTagOnSource();
        })
      Button($r('app.string.browse_global_search'))
        .type(ButtonType.Normal)
        .width('100%')
        .backgroundColor(Color.Transparent)
        .fontColor($r('app.color.text_primary'))
        .onClick(() => {
          this.searchTagGlobally();
        })
      Button($r('app.string.action_copy'))
        .type(ButtonType.Normal)
        .width('100%')
        .backgroundColor(Color.Transparent)
        .fontColor($r('app.color.text_primary'))
        .onClick(() => {
          this.copySelectedTag();
        })
    }
    .width('100%')
    .padding(16)
  }

  private openReader(chapter: Chapter): void {
    const navMangaId = (this.isMergedShell() || this.hasMergedSources()) ? this.mangaId : chapter.mangaId;
    router.pushUrl({
      url: 'pages/reader/ReaderPage',
      params: {
        mangaId: navMangaId,
        chapterId: chapter.id
      }
    });
  }

  private async startReading(): Promise<void> {
    if (!this.inLibrary || this.mangaId <= 0) {
      await this.toggleLibrary();
    }
    if (this.mangaId <= 0) {
      return;
    }
    if (this.chapters.length === 0) {
      await this.refreshChapters(true);
    }
    const chapter = await this.repository.getContinueChapter(this.mangaId);
    if (chapter !== null) {
      this.openReader(chapter);
    }
  }

  build() {
    HdsNavigation() {
      Column() {
        if (this.isLoading) {
          Column() {
            LoadingProgress()
              .width(48)
              .height(48)
              .color($r('app.color.accent'))
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.errorMessage.length > 0 && this.manga === null && this.catalogItem === null) {
          Text(this.errorMessage)
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .padding(16)
        } else {
          Scroll() {
            Column({ space: 16 }) {
              Row({ space: 16 }) {
                if (this.getDisplayCover().length > 0) {
                  Image(this.getDisplayCover())
                    .width(100)
                    .height(140)
                    .objectFit(ImageFit.Cover)
                    .borderRadius(8)
                } else {
                  Column() {
                    SymbolGlyph($r('sys.symbol.text_book_closed'))
                      .fontSize(32)
                      .fontColor([$r('app.color.text_tertiary')])
                  }
                  .width(100)
                  .height(140)
                  .justifyContent(FlexAlign.Center)
                  .backgroundColor($r('app.color.surface_variant'))
                  .borderRadius(8)
                }

                Column({ space: 6 }) {
                  Text(this.getDisplayTitle())
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  if (this.getDisplayAuthor().length > 0) {
                    Text(this.getDisplayAuthor())
                      .fontSize(13)
                      .fontColor($r('app.color.text_secondary'))
                  }
                  if (this.hasMergedSources() || this.isMergedShell()) {
                    Text($r('app.string.merge_merged_label'))
                      .fontSize(12)
                      .fontColor($r('app.color.accent'))
                  }
                  if (this.manga !== null && this.manga.unreadCount > 0) {
                    Text(`${this.manga.unreadCount} 未读`)
                      .fontSize(12)
                      .fontColor($r('app.color.accent'))
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
              }
              .width('100%')

              Row({ space: 8 }) {
                Button(this.inLibrary ? $r('app.string.detail_remove_library') : $r('app.string.detail_add_library'))
                  .type(ButtonType.Capsule)
                  .layoutWeight(1)
                  .backgroundColor($r('app.color.surface_variant'))
                  .fontColor($r('app.color.accent'))
                  .onClick(() => {
                    this.toggleLibrary();
                  })

                Button($r('app.string.detail_start_read'))
                  .type(ButtonType.Capsule)
                  .layoutWeight(1)
                  .backgroundColor($r('app.color.accent'))
                  .fontColor(Color.White)
                  .enabled(this.inLibrary || this.catalogItem !== null || this.manga !== null)
                  .onClick(() => {
                    this.startReading();
                  })
              }
              .width('100%')

              if (this.inLibrary && this.libraryCategories.length > 0) {
                Column({ space: 8 }) {
                  Text($r('app.string.detail_categories'))
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                    .width('100%')
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.libraryCategories, (category: LibraryCategory) => {
                      Button() {
                        Text(category.name)
                      }
                        .type(ButtonType.Capsule)
                        .height(30)
                        .fontSize(12)
                        .margin({ right: 8, bottom: 8 })
                        .fontColor(this.isCategorySelected(category.id) ?
                          Color.White : $r('app.color.text_primary'))
                        .backgroundColor(this.isCategorySelected(category.id) ?
                          $r('app.color.accent') : $r('app.color.surface_variant'))
                        .onClick(() => {
                          this.toggleCategory(category.id);
                        })
                    }, (category: LibraryCategory) => `detail_cat_${category.id}`)
                  }
                  .width('100%')
                }
                .width('100%')
              }

              if (this.inLibrary && this.mangaId > 0) {
                Column({ space: 8 }) {
                  Text($r('app.string.detail_tracking'))
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                    .width('100%')

                  ForEach(this.mangaTracks, (track: MangaTrack) => {
                    Row() {
                      Column({ space: 2 }) {
                        Text(`${trackerDisplayName(track.syncId)} · ${track.title}`)
                          .fontSize(13)
                          .fontColor($r('app.color.text_primary'))
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                        Text(`已读至第 ${Math.floor(track.lastChapterRead)} 话`)
                          .fontSize(11)
                          .fontColor($r('app.color.text_tertiary'))
                      }
                      .alignItems(HorizontalAlign.Start)
                      .layoutWeight(1)
                      Button($r('app.string.library_category_delete'))
                        .type(ButtonType.Capsule)
                        .height(28)
                        .fontSize(11)
                        .backgroundColor($r('app.color.surface_variant'))
                        .onClick(() => {
                          this.removeTrack(track.syncId);
                        })
                    }
                    .width('100%')
                    .padding(10)
                    .backgroundColor($r('app.color.surface_variant'))
                    .borderRadius(8)
                  }, (track: MangaTrack) => `track_${track.syncId}`)

                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.trackerLogins, (login: TrackerLoginState) => {
                      if (login.loggedIn && !this.hasTrackFor(login.syncId)) {
                        Button() {
                          Text(`添加 ${login.name}`)
                            .fontSize(11)
                            .fontColor(Color.White)
                        }
                          .type(ButtonType.Capsule)
                          .height(30)
                          .margin({ right: 8, bottom: 8 })
                          .backgroundColor($r('app.color.accent'))
                          .onClick(() => {
                            this.openTrackBind(login.syncId);
                          })
                      }
                    }, (login: TrackerLoginState) => `add_${login.syncId}`)
                  }
                  .width('100%')
                }
                .width('100%')
                .onVisibleAreaChange([0.0, 1.0], (visible: boolean) => {
                  if (visible) {
                    this.loadTracks();
                  }
                })
              }

              if (this.shareStatus.length > 0) {
                Text(this.shareStatus)
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
                  .width('100%')
              }

              if (this.getDisplayDescription().length > 0) {
                Text(this.getDisplayDescription())
                  .fontSize(13)
                  .fontColor($r('app.color.text_secondary'))
                  .width('100%')
              }

              if (this.displayTags.length > 0) {
                Column({ space: 8 }) {
                  Text($r('app.string.detail_tags'))
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                    .width('100%')
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.displayTags, (tag: string) => {
                      Button() {
                        Text(tag)
                          .fontSize(11)
                          .fontColor($r('app.color.accent'))
                      }
                      .type(ButtonType.Capsule)
                      .height(28)
                      .margin({ right: 8, bottom: 8 })
                      .backgroundColor($r('app.color.surface_variant'))
                      .onClick(() => {
                        this.openTagActions(tag);
                      })
                    }, (tag: string) => `tag_${tag}`)
                  }
                  .width('100%')
                }
                .width('100%')
              }

              Row() {
                Text($r('app.string.detail_chapters'))
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1)

                if (this.isRefreshingChapters) {
                  LoadingProgress()
                    .width(20)
                    .height(20)
                    .color($r('app.color.accent'))
                } else {
                  Button($r('app.string.action_refresh'))
                    .type(ButtonType.Capsule)
                    .height(32)
                    .fontSize(12)
                    .backgroundColor($r('app.color.surface_variant'))
                    .fontColor($r('app.color.accent'))
                    .enabled(this.inLibrary && this.mangaId > 0)
                    .onClick(() => {
                      this.refreshChapters(true);
                    })
                }
              }
              .width('100%')

              if (this.chapters.length === 0) {
                Text($r('app.string.detail_no_chapters'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_tertiary'))
              } else {
                ForEach(this.chapters, (chapter: Chapter) => {
                  Row({ space: 8 }) {
                    Column() {
                      SymbolGlyph(chapter.isRead ?
                        $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.circle'))
                        .fontSize(18)
                        .fontColor([chapter.isRead ?
                          $r('app.color.text_tertiary') : $r('app.color.accent')])
                    }
                    .width(28)

                    Column({ space: 2 }) {
                      Text(chapter.name)
                        .fontSize(14)
                        .fontColor($r('app.color.text_primary'))
                        .maxLines(2)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      if (chapter.lastPageRead > 0 && !chapter.isRead) {
                        Text($r('app.string.detail_continue_page'))
                          .fontSize(11)
                          .fontColor($r('app.color.text_tertiary'))
                      }
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    if (this.inLibrary && chapter.id > 0) {
                      if (this.downloadingChapterId === chapter.id) {
                        LoadingProgress()
                          .width(22)
                          .height(22)
                          .color($r('app.color.accent'))
                      } else {
                        Button() {
                          SymbolGlyph(this.isChapterDownloaded(chapter.id) ?
                            $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.arrow_down_circle'))
                            .fontSize(18)
                            .fontColor([this.isChapterDownloaded(chapter.id) ?
                              $r('app.color.accent') : $r('app.color.text_tertiary')])
                        }
                        .type(ButtonType.Circle)
                        .width(36)
                        .height(36)
                        .backgroundColor($r('app.color.surface_variant'))
                        .onClick(() => {
                          if (!this.isChapterDownloaded(chapter.id)) {
                            this.downloadChapter(chapter);
                          }
                        })
                      }
                    }
                  }
                  .width('100%')
                  .padding({ top: 10, bottom: 10 })
                  .onClick(() => {
                    if (this.inLibrary && chapter.id > 0) {
                      this.openReader(chapter);
                    } else {
                      this.startReading();
                    }
                  })
                }, (chapter: Chapter) => `${chapter.id}_${chapter.url}`)
              }
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 24 })
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar(
      this.getDisplayTitle().length > 0 ? this.getDisplayTitle() : $r('app.string.detail_title'),
      this.buildTitleMenuItems()
    ))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
    .bindSheet(this.showOverflowSheet, this.OverflowSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      onDisappear: () => {
        this.showOverflowSheet = false;
      }
    })
    .bindSheet(this.showTagActionSheet, this.TagActionSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      onDisappear: () => {
        this.showTagActionSheet = false;
      }
    })
  }
}
