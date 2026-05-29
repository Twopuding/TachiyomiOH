import router from '@ohos.router';
import { window } from '@kit.ArkUI';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { ReaderPreferences } from '../../common/ReaderPreferences';
import { WebtoonDetector } from '../../common/WebtoonDetector';
import { AppPreferences } from '../../common/AppPreferences';
import { MangaRepository } from '../../repository/MangaRepository';
import { Manga } from '../../model/Manga';
import { Chapter } from '../../model/Chapter';
import { SourceIds } from '../../source/SourceIds';
import { CopyMangaComments } from '../../source/copymanga/CopyMangaComments';
import { ReaderMangaImage } from '../../components/ReaderMangaImage';

interface ReaderParams {
  mangaId?: number;
  chapterId?: number;
}

@Entry
@Component
export struct ReaderPage {
  @State mangaId: number = 0;
  @State chapterId: number = 0;
  @State manga: Manga | null = null;
  @State chapter: Chapter | null = null;
  @State chapters: Chapter[] = [];
  @State pageUrls: string[] = [];
  @State currentPageIndex: number = 0;
  @State isLoading: boolean = true;
  @State errorMessage: string = '';
  @State showMenu: boolean = false;
  @State webtoonMode: boolean = false;
  @State autoscrollActive: boolean = false;
  @State roastCacheJson: string = '{}';
  private repository: MangaRepository = MangaRepository.getInstance();
  private readerPrefs: ReaderPreferences = ReaderPreferences.getInstance();
  private listScroller: ListScroller = new ListScroller();
  private hasRecordedProgress: boolean = false;
  private autoscrollTimerId: number = -1;

  aboutToAppear(): void {
    const params = router.getParams() as ReaderParams;
    if (params.mangaId !== undefined) {
      this.mangaId = params.mangaId;
    }
    if (params.chapterId !== undefined) {
      this.chapterId = params.chapterId;
    }
    this.loadChapter();
    this.applyScreenOn();
  }

  aboutToDisappear(): void {
    this.stopAutoscroll();
    this.saveProgress(true);
    this.releaseScreenOn();
  }

  private async applyScreenOn(): Promise<void> {
    if (!this.readerPrefs.keepScreenOn || !MaterialEffectHelper.isApi23OrAbove()) {
      return;
    }
    try {
      const win = await window.getLastWindow(getContext(this));
      await win.setWindowKeepScreenOn(true);
    } catch (_err) {
      // Ignore on unsupported environments
    }
  }

  private async releaseScreenOn(): Promise<void> {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return;
    }
    try {
      const win = await window.getLastWindow(getContext(this));
      await win.setWindowKeepScreenOn(false);
    } catch (_err) {
      // Ignore
    }
  }

  private async loadChapter(): Promise<void> {
    this.stopAutoscroll();
    this.isLoading = true;
    this.errorMessage = '';
    try {
      const manga = await this.repository.getMangaById(this.mangaId);
      const chapter = await this.repository.getChapterById(this.chapterId);
      if (manga === null || chapter === null) {
        this.errorMessage = '章节不存在';
        return;
      }
      this.manga = manga;
      this.chapter = chapter;
      this.applyWebtoonMode(manga);
      this.chapters = await this.repository.getChaptersForManga(this.mangaId);
      this.currentPageIndex = chapter.lastPageRead > 0 ? chapter.lastPageRead : 0;
      if (chapter.url.length === 0) {
        this.errorMessage = '章节缺少图源 URL';
        return;
      }
      const pageMangaId = chapter.mangaId > 0 ? chapter.mangaId : this.mangaId;
      let pageSourceId = manga.sourceId;
      if (manga.sourceId === SourceIds.MERGED || chapter.mangaId !== this.mangaId) {
        const chapterManga = await this.repository.getMangaById(pageMangaId);
        if (chapterManga !== null) {
          pageSourceId = chapterManga.sourceId;
        }
      }
      this.pageUrls = await this.repository.getReaderPageUrls(
        pageMangaId,
        this.chapterId,
        pageSourceId,
        chapter.url
      );
      if (this.pageUrls.length === 0) {
        this.errorMessage = '无法加载章节页面';
      } else if (this.currentPageIndex >= this.pageUrls.length) {
        this.currentPageIndex = 0;
      }
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.isLoading = false;
    }
  }

  private async saveProgress(markRead: boolean): Promise<void> {
    if (this.hasRecordedProgress && !markRead) {
      return;
    }
    if (this.mangaId <= 0 || this.chapterId <= 0 || this.pageUrls.length === 0) {
      return;
    }
    await this.repository.recordReadingProgress(
      this.mangaId,
      this.chapterId,
      this.currentPageIndex,
      this.pageUrls.length,
      markRead
    );
    this.hasRecordedProgress = true;
  }

  private getChapterIndex(): number {
    for (let i = 0; i < this.chapters.length; i++) {
      if (this.chapters[i].id === this.chapterId) {
        return i;
      }
    }
    return -1;
  }

  private async switchChapter(delta: number): Promise<void> {
    const idx = this.getChapterIndex();
    if (idx < 0) {
      return;
    }
    const nextIdx = idx + delta;
    if (nextIdx < 0 || nextIdx >= this.chapters.length) {
      return;
    }
    await this.saveProgress(true);
    const next = this.chapters[nextIdx];
    this.chapterId = next.id;
    this.currentPageIndex = 0;
    this.hasRecordedProgress = false;
    await this.loadChapter();
  }

  private applyWebtoonMode(manga: Manga): void {
    const auto = AppPreferences.getInstance().autoDetectWebtoon;
    this.webtoonMode = auto && WebtoonDetector.isWebtoonManga(manga);
  }

  private toggleWebtoonMode(): void {
    this.webtoonMode = !this.webtoonMode;
  }

  private pageObjectFit(): ImageFit {
    return this.webtoonMode ? ImageFit.Fill : ImageFit.Contain;
  }

  private toggleMenu(): void {
    this.showMenu = !this.showMenu;
  }

  private pageIndicator(): string {
    if (this.pageUrls.length === 0) {
      return '';
    }
    return `${this.currentPageIndex + 1} / ${this.pageUrls.length}`;
  }

  private isHorizontalMode(): boolean {
    return this.readerPrefs.isHorizontalMode();
  }

  private goToPage(delta: number): void {
    const next = this.currentPageIndex + delta;
    if (next < 0 || next >= this.pageUrls.length) {
      return;
    }
    this.currentPageIndex = next;
    if (!this.isHorizontalMode()) {
      this.listScroller.scrollToIndex(next, true);
    }
    this.saveProgress(next >= this.pageUrls.length - 1);
  }

  private toggleAutoscroll(): void {
    if (this.autoscrollActive) {
      this.stopAutoscroll();
      return;
    }
    if (this.readerPrefs.autoscrollIntervalSec <= 0 || this.isHorizontalMode()) {
      return;
    }
    this.autoscrollActive = true;
    const intervalMs = this.readerPrefs.autoscrollIntervalSec * 1000;
    this.autoscrollTimerId = setInterval(() => {
      if (this.currentPageIndex < this.pageUrls.length - 1) {
        this.goToPage(1);
      } else {
        this.stopAutoscroll();
      }
    }, intervalMs);
  }

  private stopAutoscroll(): void {
    if (this.autoscrollTimerId >= 0) {
      clearInterval(this.autoscrollTimerId);
      this.autoscrollTimerId = -1;
    }
    this.autoscrollActive = false;
  }

  private getRoastLines(chapterId: string): string[] {
    const cache = JSON.parse(this.roastCacheJson) as Record<string, string[]>;
    return cache[chapterId] ?? [];
  }

  private async loadRoasts(chapterId: string): Promise<void> {
    const cache = JSON.parse(this.roastCacheJson) as Record<string, string[]>;
    if (cache[chapterId] !== undefined) {
      return;
    }
    try {
      cache[chapterId] = await this.repository.fetchCopyMangaComments(chapterId);
    } catch (err) {
      cache[chapterId] = [err instanceof Error ? err.message : String(err)];
    }
    this.roastCacheJson = JSON.stringify(cache);
  }

  @Builder
  private readerPageContent(url: string, index: number) {
    if (CopyMangaComments.isCommentsPage(url)) {
      Column({ space: 10 }) {
        Text($r('app.string.copymanga_roast_title'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .width('100%')
        ForEach(this.getRoastLines(CopyMangaComments.parseChapterId(url) ?? ''), (line: string, lineIndex: number) => {
          Text(line)
            .fontSize(14)
            .fontColor('#EEEEEE')
            .width('100%')
        }, (line: string, lineIndex: number) => `roast_line_${lineIndex}`)
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#1A1A1A')
      .onAppear(() => {
        const chapterId = CopyMangaComments.parseChapterId(url);
        if (chapterId !== null && this.manga !== null && this.manga.sourceId === SourceIds.COPYMANGA) {
          this.loadRoasts(chapterId);
        }
      })
    } else {
      ReaderMangaImage({
        url: url,
        readerBackground: this.readerPrefs.backgroundColor,
        objectFit: this.pageObjectFit(),
        superResolution: this.readerPrefs.imageSuperResolution
      })
    }
  }

  private preloadIndices(): number[] {
    const indices: number[] = [];
    const size = this.readerPrefs.preloadSize;
    for (let i = 1; i <= size; i++) {
      const idx = this.currentPageIndex + i;
      if (idx < this.pageUrls.length) {
        indices.push(idx);
      }
    }
    return indices;
  }

  @Builder
  private verticalReader(): void {
    List({ scroller: this.listScroller, space: 0 }) {
      ForEach(this.pageUrls, (url: string, index: number) => {
        ListItem() {
          this.readerPageContent(url, index)
        }
        .onAppear(() => {
          this.currentPageIndex = index;
          this.saveProgress(index >= this.pageUrls.length - 1);
        })
      }, (url: string, index: number) => `${index}_${url}`)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.readerPrefs.backgroundColor)
    .scrollBar(BarState.Off)
    .onClick(() => {
      this.toggleMenu();
    })
  }

  @Builder
  private horizontalReader(): void {
    Swiper() {
      ForEach(this.pageUrls, (url: string, index: number) => {
        Column() {
          this.readerPageContent(url, index)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      }, (url: string, index: number) => `h_${index}_${url}`)
    }
    .index(this.currentPageIndex)
    .indicator(false)
    .loop(false)
    .width('100%')
    .height('100%')
    .backgroundColor(this.readerPrefs.backgroundColor)
    .onChange((index: number) => {
      this.currentPageIndex = index;
      this.saveProgress(index >= this.pageUrls.length - 1);
    })
    .onClick(() => {
      this.toggleMenu();
    })
  }

  @Builder
  private preloadImages(): void {
    Row() {
      ForEach(this.preloadIndices(), (idx: number) => {
        ReaderMangaImage({
          url: this.pageUrls[idx],
          readerBackground: this.readerPrefs.backgroundColor,
          objectFit: this.pageObjectFit(),
          superResolution: this.readerPrefs.imageSuperResolution,
          dimmed: true
        })
      }, (idx: number) => `preload_${idx}`)
    }
    .width(1)
    .height(1)
    .visibility(Visibility.None)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(48)
            .height(48)
            .color(Color.White)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.readerPrefs.backgroundColor)
      } else if (this.errorMessage.length > 0) {
        Column({ space: 12 }) {
          Text(this.errorMessage)
            .fontSize(14)
            .fontColor(Color.White)
          Button($r('app.string.reader_back'))
            .type(ButtonType.Capsule)
            .onClick(() => {
              router.back();
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.readerPrefs.backgroundColor)
      } else {
        if (this.isHorizontalMode()) {
          this.horizontalReader()
        } else {
          this.verticalReader()
        }
        this.preloadImages()
      }

      if (this.showMenu && !this.isLoading) {
        Column() {
          Row({ space: 12 }) {
            Button() {
              SymbolGlyph($r('sys.symbol.chevron_left'))
                .fontSize(20)
                .fontColor([Color.White])
            }
            .type(ButtonType.Circle)
            .width(40)
            .height(40)
            .backgroundColor('#66000000')
            .onClick(() => {
              router.back();
            })

            Column({ space: 2 }) {
              Text(this.manga?.title ?? '')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.chapter?.name ?? '')
                .fontSize(12)
                .fontColor('#CCFFFFFF')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Text(this.pageIndicator())
              .fontSize(12)
              .fontColor(Color.White)
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 48, bottom: 8 })

          Blank()

          Row({ space: 8 }) {
            Button(this.webtoonMode ? $r('app.string.reader_webtoon_on') : $r('app.string.reader_webtoon_off'))
              .type(ButtonType.Capsule)
              .layoutWeight(1)
              .backgroundColor('#66000000')
              .fontColor(Color.White)
              .fontSize(11)
              .onClick(() => {
                this.toggleWebtoonMode();
              })
            if (!this.isHorizontalMode() && this.readerPrefs.autoscrollIntervalSec > 0) {
              Button(this.autoscrollActive ?
                $r('app.string.reader_autoscroll_on') : $r('app.string.reader_autoscroll_off'))
                .type(ButtonType.Capsule)
                .layoutWeight(1)
                .backgroundColor('#66000000')
                .fontColor(Color.White)
                .fontSize(11)
                .onClick(() => {
                  this.toggleAutoscroll();
                })
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 8 })

          Row({ space: 16 }) {
            Button($r('app.string.reader_prev_chapter'))
              .type(ButtonType.Capsule)
              .layoutWeight(1)
              .backgroundColor('#66000000')
              .fontColor(Color.White)
              .enabled(this.getChapterIndex() > 0)
              .onClick(() => {
                this.switchChapter(-1);
              })

            Button($r('app.string.reader_next_chapter'))
              .type(ButtonType.Capsule)
              .layoutWeight(1)
              .backgroundColor('#66000000')
              .fontColor(Color.White)
              .enabled(this.getChapterIndex() >= 0 &&
                this.getChapterIndex() < this.chapters.length - 1)
              .onClick(() => {
                this.switchChapter(1);
              })
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 32 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.SpaceBetween)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.readerPrefs.backgroundColor)
  }
}
