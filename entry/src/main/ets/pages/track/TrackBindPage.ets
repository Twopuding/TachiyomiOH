import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { MangaRepository } from '../../repository/MangaRepository';
import { TrackSearchResult } from '../../model/MangaTrack';
import { trackerDisplayName } from '../../model/TrackConstants';

interface TrackBindParams {
  mangaId?: number;
  mangaTitle?: string;
  syncId?: number;
}

@Entry
@Component
export struct TrackBindPage {
  @State mangaId: number = 0;
  @State mangaTitle: string = '';
  @State syncId: number = 0;
  @State query: string = '';
  @State results: TrackSearchResult[] = [];
  @State searching: boolean = false;
  @State errorMessage: string = '';
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    const params = router.getParams() as TrackBindParams;
    if (params.mangaId !== undefined) {
      this.mangaId = params.mangaId;
    }
    if (params.mangaTitle !== undefined) {
      this.mangaTitle = params.mangaTitle;
    }
    if (params.syncId !== undefined) {
      this.syncId = params.syncId;
    }
    this.query = this.mangaTitle;
    if (this.query.length > 0) {
      this.runSearch();
    }
  }

  private async runSearch(): Promise<void> {
    if (this.query.trim().length === 0) {
      return;
    }
    this.searching = true;
    this.errorMessage = '';
    try {
      this.results = await this.repository.searchTrack(this.syncId, this.query.trim());
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
      this.results = [];
    } finally {
      this.searching = false;
    }
  }

  private async bindResult(result: TrackSearchResult): Promise<void> {
    try {
      await this.repository.bindTrack(this.mangaId, this.mangaTitle, result);
      router.back();
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
    }
  }

  build() {
    HdsNavigation() {
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          TextInput({ text: this.query, placeholder: $r('app.string.track_search_hint') })
            .layoutWeight(1)
            .onChange((value: string) => {
              this.query = value;
            })
          Button($r('app.string.track_search_action'))
            .type(ButtonType.Capsule)
            .height(40)
            .backgroundColor($r('app.color.accent'))
            .fontColor(Color.White)
            .enabled(!this.searching)
            .onClick(() => {
              this.runSearch();
            })
        }
        .width('100%')

        if (this.errorMessage.length > 0) {
          Text(this.errorMessage)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }

        if (this.searching) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color($r('app.color.accent'))
        } else if (this.results.length === 0) {
          Text($r('app.string.track_search_empty'))
            .fontSize(13)
            .fontColor($r('app.color.text_tertiary'))
        } else {
          Scroll() {
            Column({ space: 8 }) {
              ForEach(this.results, (item: TrackSearchResult) => {
                Row({ space: 12 }) {
                  if (item.coverUrl.length > 0) {
                    Image(item.coverUrl)
                      .width(48)
                      .height(68)
                      .objectFit(ImageFit.Cover)
                      .borderRadius(6)
                  }
                  Column({ space: 4 }) {
                    Text(item.title)
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.text_primary'))
                      .maxLines(2)
                    Text(`${trackerDisplayName(item.syncId)} · ${item.totalChapters} 话`)
                      .fontSize(11)
                      .fontColor($r('app.color.text_tertiary'))
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                }
                .width('100%')
                .padding(10)
                .backgroundColor($r('app.color.surface'))
                .borderRadius(10)
                .onClick(() => {
                  this.bindResult(item);
                })
              }, (item: TrackSearchResult) => `${item.syncId}_${item.remoteId}`)
            }
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')
      .padding(16)
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.track_bind_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
