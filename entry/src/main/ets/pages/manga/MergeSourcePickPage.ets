import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaRepository } from '../../repository/MangaRepository';
import { Source } from '../../model/Source';
import { SourceIds } from '../../source/SourceIds';

interface MergeSourceParams {
  fromMangaId?: number;
  fromTitle?: string;
  excludeSourceId?: number;
}

@Entry
@Component
struct MergeSourcePickPage {
  @State fromMangaId: number = 0;
  @State fromTitle: string = '';
  @State excludeSourceId: number = 0;
  @State sources: Source[] = [];
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as MergeSourceParams;
    if (params.fromMangaId !== undefined) {
      this.fromMangaId = params.fromMangaId;
    }
    if (params.fromTitle !== undefined) {
      this.fromTitle = params.fromTitle;
    }
    if (params.excludeSourceId !== undefined) {
      this.excludeSourceId = params.excludeSourceId;
    }
    this.loadSources();
  }

  private async loadSources(): Promise<void> {
    const all = await this.repository.getSourcesForBrowse('all');
    this.sources = all.filter((s) =>
      s.id !== this.excludeSourceId &&
      s.id !== SourceIds.MERGED &&
      !this.repository.getSourceUnavailableMessage(s.id)
    );
  }

  private openSearch(source: Source): void {
    router.pushUrl({
      url: 'pages/manga/MergeSearchPage',
      params: {
        fromMangaId: this.fromMangaId,
        fromTitle: this.fromTitle,
        toSourceId: source.id,
        toSourceName: source.name
      }
    });
  }

  build() {
    HdsNavigation() {
      List() {
        ForEach(this.sources, (source: Source) => {
          ListItem() {
            Row() {
              Text(source.name)
                .fontSize(16)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(16)
                .fontColor([$r('app.color.text_tertiary')])
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 14, bottom: 14 })
            .onClick(() => {
              this.openSearch(source);
            })
          }
        }, (source: Source) => `${source.id}`)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.merge_pick_source')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
