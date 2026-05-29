import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { EmptyStateView } from '../../components/EmptyStateView';
import { MangaRepository } from '../../repository/MangaRepository';
import { RecommendationSection, RecommendationService } from '../../service/RecommendationService';
import { RecommendItem } from '../../model/RecommendItem';

interface RecommendsParams {
  mangaId?: number;
}

/** @see TachiyomiSY exh/recs/RecommendsScreen.kt */
@Entry
@Component
struct MangaRecommendsPage {
  @State mangaId: number = 0;
  @State mangaTitle: string = '';
  @State sections: RecommendationSection[] = [];
  @State loading: boolean = true;
  @State errorMessage: string = '';
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as RecommendsParams;
    if (params.mangaId !== undefined) {
      this.mangaId = params.mangaId;
    }
    this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    try {
      const manga = await this.repository.getMangaById(this.mangaId);
      if (manga === null) {
        this.errorMessage = '漫画不存在';
        return;
      }
      this.mangaTitle = manga.title;
      const tracks = await this.repository.getTracksForManga(this.mangaId);
      this.sections = await RecommendationService.getInstance().fetchSections(manga, tracks);
      if (this.sections.length === 0) {
        this.errorMessage = '请使用 MangaDex 图源，或登录 AniList / MyAnimeList 以查看推荐';
      }
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.loading = false;
    }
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
      } else if (this.sections.length === 0) {
        Column() {
          EmptyStateView({
            title: $r('app.string.recommends_empty_title'),
            description: $r('app.string.recommends_empty_desc')
          })
          if (this.errorMessage.length > 0) {
            Text(this.errorMessage)
              .fontSize(13)
              .fontColor($r('app.color.text_tertiary'))
              .padding({ left: 24, right: 24, top: 8 })
          }
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 20 }) {
            ForEach(this.sections, (section: RecommendationSection) => {
              Column({ space: 10 }) {
                Text(section.name)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                  .width('100%')
                if (section.error.length > 0) {
                  Text(section.error)
                    .fontSize(12)
                    .fontColor($r('app.color.text_tertiary'))
                } else if (section.items.length === 0) {
                  Text($r('app.string.recommends_section_empty'))
                    .fontSize(12)
                    .fontColor($r('app.color.text_tertiary'))
                } else {
                  ForEach(section.items, (item: RecommendItem) => {
                    Row({ space: 12 }) {
                      if (item.coverUrl.length > 0) {
                        Image(item.coverUrl)
                          .width(48)
                          .height(64)
                          .objectFit(ImageFit.Cover)
                          .borderRadius(6)
                      }
                      Column({ space: 4 }) {
                        Text(item.title)
                          .fontSize(14)
                          .fontColor($r('app.color.text_primary'))
                          .maxLines(2)
                        if (item.sourceName.length > 0) {
                          Text(item.sourceName)
                            .fontSize(11)
                            .fontColor($r('app.color.text_tertiary'))
                        }
                      }
                      .alignItems(HorizontalAlign.Start)
                      .layoutWeight(1)
                    }
                    .width('100%')
                    .padding(10)
                    .backgroundColor($r('app.color.surface_variant'))
                    .borderRadius(10)
                  }, (item: RecommendItem, index: number) => `${section.name}_${index}_${item.title}`)
                }
              }
              .width('100%')
            }, (section: RecommendationSection) => section.name)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 24 })
        }
        .layoutWeight(1)
      }
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar(
      this.mangaTitle.length > 0 ? this.mangaTitle : $r('app.string.az_recommends')
    ))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
