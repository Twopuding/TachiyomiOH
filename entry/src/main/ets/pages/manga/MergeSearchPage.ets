import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaRepository } from '../../repository/MangaRepository';
import { MangaCatalogItem } from '../../source/MangaCatalogItem';
import { MangaMergeService } from '../../service/MangaMergeService';

interface MergeSearchParams {
  fromMangaId?: number;
  fromTitle?: string;
  toSourceId?: number;
  toSourceName?: string;
}

/** @see TachiyomiSY smart search merge flow (MangaScreen.mergeWithAnother) */
@Entry
@Component
struct MergeSearchPage {
  @State fromMangaId: number = 0;
  @State fromTitle: string = '';
  @State toSourceId: number = 0;
  @State toSourceName: string = '';
  @State query: string = '';
  @State results: MangaCatalogItem[] = [];
  @State searching: boolean = false;
  @State merging: boolean = false;
  @State statusMessage: string = '';
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  private mergeService: MangaMergeService = MangaMergeService.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as MergeSearchParams;
    if (params.fromMangaId !== undefined) {
      this.fromMangaId = params.fromMangaId;
    }
    if (params.fromTitle !== undefined) {
      this.fromTitle = params.fromTitle;
      this.query = params.fromTitle;
    }
    if (params.toSourceId !== undefined) {
      this.toSourceId = params.toSourceId;
    }
    if (params.toSourceName !== undefined) {
      this.toSourceName = params.toSourceName;
    }
    if (this.query.length > 0) {
      this.search();
    }
  }

  private async search(): Promise<void> {
    if (this.toSourceId <= 0 || this.query.trim().length === 0) {
      return;
    }
    this.searching = true;
    this.statusMessage = '';
    try {
      const page = await this.repository.searchSource(this.toSourceId, this.query.trim(), 1);
      this.results = page.items;
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
      this.results = [];
    } finally {
      this.searching = false;
    }
  }

  private async mergeWith(item: MangaCatalogItem): Promise<void> {
    if (this.fromMangaId <= 0 || this.merging) {
      return;
    }
    this.merging = true;
    this.statusMessage = '';
    try {
      const merged = await this.mergeService.mergeWithCatalogItem(this.fromMangaId, item);
      router.replaceUrl({
        url: 'pages/manga/MangaDetailPage',
        params: { mangaId: merged.id }
      });
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.merging = false;
    }
  }

  build() {
    HdsNavigation() {
      Column() {
        Row({ space: 8 }) {
          TextInput({ text: this.query, placeholder: $r('app.string.action_search') })
            .layoutWeight(1)
            .onChange((v: string) => {
              this.query = v;
            })
          Button($r('app.string.action_search'))
            .enabled(!this.searching && this.query.trim().length > 0)
            .onClick(() => {
              this.search();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8 })

        if (this.statusMessage.length > 0) {
          Text(this.statusMessage)
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .padding(16)
        }

        if (this.searching || this.merging) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color($r('app.color.accent'))
            .margin({ top: 24 })
        } else if (this.results.length === 0) {
          Text($r('app.string.global_search_empty_desc'))
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .margin({ top: 24 })
        } else {
          List({ space: 0 }) {
            ForEach(this.results, (item: MangaCatalogItem) => {
              ListItem() {
                Row({ space: 12 }) {
                  if (item.coverUrl.length > 0) {
                    Image(item.coverUrl)
                      .width(48)
                      .height(64)
                      .objectFit(ImageFit.Cover)
                      .borderRadius(4)
                  }
                  Column({ space: 4 }) {
                    Text(item.title)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.text_primary'))
                      .maxLines(2)
                    if (item.author.length > 0) {
                      Text(item.author)
                        .fontSize(12)
                        .fontColor($r('app.color.text_secondary'))
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                }
                .width('100%')
                .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                .onClick(() => {
                  this.mergeWith(item);
                })
              }
            }, (item: MangaCatalogItem) => item.url)
          }
          .layoutWeight(1)
          .width('100%')
        }
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar(
      `${$r('app.string.action_merge')} · ${this.toSourceName}`
    ))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
