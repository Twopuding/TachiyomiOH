import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaRepository } from '../../repository/MangaRepository';
import { ChapterDownloadEntry } from '../../model/ChapterDownload';
import { EmptyStateView } from '../../components/EmptyStateView';

@Entry
@Component
export struct DownloadsPage {
  @State entries: ChapterDownloadEntry[] = [];
  @State totalSizeLabel: string = '';
  @State loading: boolean = true;
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    SafeAreaInsets.refreshFromContext(getContext(this));
    this.loadDownloads();
  }

  private async loadDownloads(): Promise<void> {
    this.loading = true;
    try {
      this.entries = await this.repository.getDownloadEntries();
      const bytes = await this.repository.getTotalDownloadSizeBytes();
      this.totalSizeLabel = this.formatSize(bytes);
    } finally {
      this.loading = false;
    }
  }

  private formatSize(bytes: number): string {
    if (bytes < 1024) {
      return `${bytes} B`;
    }
    if (bytes < 1024 * 1024) {
      return `${(bytes / 1024).toFixed(1)} KB`;
    }
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  private async deleteEntry(entry: ChapterDownloadEntry): Promise<void> {
    await this.repository.deleteChapterDownload(entry.chapterId);
    await this.loadDownloads();
  }

  build() {
    HdsNavigation() {
      Column() {
        if (this.totalSizeLabel.length > 0 && this.entries.length > 0) {
          Row({ space: 6 }) {
            Text($r('app.string.downloads_total_size'))
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
            Text(this.totalSizeLabel)
              .fontSize(13)
              .fontColor($r('app.color.text_tertiary'))
          }
          .width('100%')
          .margin({ bottom: 12 })
        }

        if (this.loading) {
          Column() {
            LoadingProgress()
              .width(48)
              .height(48)
              .color($r('app.color.accent'))
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.entries.length === 0) {
          Column() {
            EmptyStateView({
              title: $r('app.string.downloads_empty_title'),
              description: $r('app.string.downloads_empty_desc'),
              symbol: $r('sys.symbol.arrow_down_circle')
            })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 8 }) {
            ForEach(this.entries, (entry: ChapterDownloadEntry) => {
              ListItem() {
                Row({ space: 12 }) {
                  Column({ space: 4 }) {
                    Text(entry.mangaTitle)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.text_primary'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(entry.chapterName)
                      .fontSize(13)
                      .fontColor($r('app.color.text_secondary'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(`${entry.pageCount} 页 · ${this.formatSize(entry.sizeBytes)}`)
                      .fontSize(11)
                      .fontColor($r('app.color.text_tertiary'))
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Button($r('app.string.downloads_delete'))
                    .type(ButtonType.Capsule)
                    .height(32)
                    .fontSize(12)
                    .backgroundColor($r('app.color.surface_variant'))
                    .fontColor($r('app.color.text_secondary'))
                    .onClick(() => {
                      this.deleteEntry(entry);
                    })
                }
                .width('100%')
                .padding(12)
                .backgroundColor($r('app.color.surface'))
                .borderRadius(12)
              }
              .onClick(() => {
                router.pushUrl({
                  url: 'pages/reader/ReaderPage',
                  params: { mangaId: entry.mangaId, chapterId: entry.chapterId }
                });
              })
            }, (entry: ChapterDownloadEntry) => `${entry.chapterId}`)
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.downloads_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
