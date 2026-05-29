import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaCoverCard } from '../../components/MangaCoverCard';
import { MangaRepository } from '../../repository/MangaRepository';
import { Manga } from '../../model/Manga';
import { Source } from '../../model/Source';

interface MigrateMangaListParams {
  sourceId?: number;
  sourceName?: string;
  focusMangaId?: number;
}

/** @see TachiyomiSY MigrateMangaScreen */
@Entry
@Component
struct MigrateMangaListPage {
  @State sourceId: number = 0;
  @State sourceName: string = '';
  @State mangaList: Manga[] = [];
  @State targetSources: Source[] = [];
  @State loading: boolean = true;
  @State showTargetPicker: boolean = false;
  @State selectedManga: Manga | null = null;
  @State focusMangaId: number = 0;
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as MigrateMangaListParams;
    if (params.sourceId !== undefined) {
      this.sourceId = params.sourceId;
    }
    if (params.sourceName !== undefined) {
      this.sourceName = params.sourceName;
    }
    if (params.focusMangaId !== undefined && params.focusMangaId > 0) {
      this.focusMangaId = params.focusMangaId;
    }
    this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    try {
      this.mangaList = await this.repository.getLibraryMangaBySourceId(this.sourceId);
      if (this.focusMangaId > 0) {
        for (let i = 0; i < this.mangaList.length; i++) {
          if (this.mangaList[i].id === this.focusMangaId) {
            this.pickTarget(this.mangaList[i]);
            break;
          }
        }
      }
      const all = await this.repository.getSourcesForBrowse('all');
      this.targetSources = [];
      for (let i = 0; i < all.length; i++) {
        if (all[i].id !== this.sourceId && all[i].isEnabled) {
          this.targetSources.push(all[i]);
        }
      }
    } finally {
      this.loading = false;
    }
  }

  private pickTarget(manga: Manga): void {
    this.selectedManga = manga;
    this.showTargetPicker = true;
  }

  private openMigrateSearch(target: Source): void {
    if (this.selectedManga === null) {
      return;
    }
    this.showTargetPicker = false;
    router.pushUrl({
      url: 'pages/migration/MigrateSearchPage',
      params: {
        fromMangaId: this.selectedManga.id,
        fromTitle: this.selectedManga.title,
        toSourceId: target.id,
        toSourceName: target.name
      }
    });
  }

  @Builder
  TargetPickerSheet() {
    Column({ space: 12 }) {
      Text($r('app.string.migrate_pick_target'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .width('100%')
      ForEach(this.targetSources, (source: Source) => {
        Button(source.name)
          .type(ButtonType.Capsule)
          .width('100%')
          .backgroundColor($r('app.color.surface_variant'))
          .fontColor($r('app.color.text_primary'))
          .onClick(() => {
            this.openMigrateSearch(source);
          })
      }, (source: Source) => `target_${source.id}`)
    }
    .width('100%')
    .padding(16)
  }

  build() {
    HdsNavigation() {
      if (this.loading) {
        Column() {
          LoadingProgress()
            .width(48)
            .height(48)
            .color($r('app.color.accent'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Grid() {
          ForEach(this.mangaList, (manga: Manga) => {
            GridItem() {
              MangaCoverCard({
                manga: manga,
                onItemClick: () => {
                  this.pickTarget(manga);
                }
              })
            }
          }, (manga: Manga) => `migrate_manga_${manga.id}`)
        }
        .columnsTemplate('1fr 1fr 1fr')
        .columnsGap(10)
        .rowsGap(10)
        .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar(
      this.sourceName.length > 0 ? this.sourceName : $r('app.string.action_migrate')
    ))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
    .bindSheet(this.showTargetPicker, this.TargetPickerSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      onDisappear: () => {
        this.showTargetPicker = false;
      }
    })
  }
}
