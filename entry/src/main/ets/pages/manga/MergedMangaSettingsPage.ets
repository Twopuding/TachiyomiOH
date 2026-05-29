import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { Manga } from '../../model/Manga';
import { MergedMangaReference } from '../../model/MergedMangaReference';
import { MangaRepository } from '../../repository/MangaRepository';
import { MangaMergeService } from '../../service/MangaMergeService';
import { SourceIds } from '../../source/SourceIds';

interface MergedSettingsParams {
  mangaId?: number;
}

/** @see TachiyomiSY EditMergedSettingsDialog.kt */
@Entry
@Component
struct MergedMangaSettingsPage {
  @State mangaId: number = 0;
  @State mergeShell: Manga | null = null;
  @State references: MergedMangaReference[] = [];
  @State mangaTitles: Map<number, string> = new Map();
  @State saving: boolean = false;
  @State statusMessage: string = '';
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  private mergeService: MangaMergeService = MangaMergeService.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as MergedSettingsParams;
    if (params.mangaId !== undefined) {
      this.mangaId = params.mangaId;
    }
    this.load();
  }

  private async load(): Promise<void> {
    if (this.mangaId <= 0) {
      return;
    }
    const manga = await this.repository.getMangaById(this.mangaId);
    if (manga === null) {
      this.statusMessage = '漫画不存在';
      return;
    }
    this.mergeShell = manga;
    const data = await this.repository.getMergedMangaData(this.mangaId);
    if (data === null) {
      this.statusMessage = '无合并配置';
      return;
    }
    this.references = data.references.slice();
    const titles = new Map<number, string>();
    data.mangaById.forEach((m, id) => {
      titles.set(id, m.title);
    });
    this.mangaTitles = titles;
  }

  private getShellReference(): MergedMangaReference | null {
    return this.references.find((r) => r.mangaSourceId === SourceIds.MERGED) ?? null;
  }

  private getMemberReferences(): MergedMangaReference[] {
    return this.references.filter((r) => r.mangaSourceId !== SourceIds.MERGED);
  }

  private getTitleForRef(ref: MergedMangaReference): string {
    if (ref.mangaSourceId === SourceIds.MERGED) {
      return '合并设置';
    }
    return this.mangaTitles.get(ref.mangaId) ?? ref.mangaUrl;
  }

  private async save(): Promise<void> {
    if (this.saving) {
      return;
    }
    this.saving = true;
    this.statusMessage = '';
    try {
      await this.mergeService.updateMergeSettings(this.references);
      router.back();
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.saving = false;
    }
  }

  private async removeRef(ref: MergedMangaReference): Promise<void> {
    if (ref.mangaSourceId === SourceIds.MERGED) {
      return;
    }
    await this.mergeService.deleteMergeReference(ref);
    await this.load();
  }

  private setInfoManga(ref: MergedMangaReference): void {
    for (let i = 0; i < this.references.length; i++) {
      this.references[i].isInfoManga = this.references[i].id === ref.id;
    }
    this.references = this.references.slice();
  }

  private toggleChapterUpdates(ref: MergedMangaReference, value: boolean): void {
    ref.getChapterUpdates = value;
    this.references = this.references.slice();
  }

  private toggleDownload(ref: MergedMangaReference, value: boolean): void {
    ref.downloadChapters = value;
    this.references = this.references.slice();
  }

  private setChapterSortMode(mode: number): void {
    const shell = this.getShellReference();
    if (shell !== null) {
      shell.chapterSortMode = mode;
      this.references = this.references.slice();
    }
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 12 }) {
          if (this.statusMessage.length > 0) {
            Text(this.statusMessage)
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
          }

          if (this.getShellReference() !== null) {
            Text($r('app.string.merge_chapter_sort'))
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
            Row({ space: 8 }) {
              Button($r('app.string.merge_sort_none'))
                .type(this.getShellReference()!.chapterSortMode === MergedMangaReference.CHAPTER_SORT_NONE ?
                  ButtonType.Capsule : ButtonType.Normal)
                .onClick(() => {
                  this.setChapterSortMode(MergedMangaReference.CHAPTER_SORT_NONE);
                })
              Button($r('app.string.merge_sort_priority'))
                .type(this.getShellReference()!.chapterSortMode === MergedMangaReference.CHAPTER_SORT_PRIORITY ?
                  ButtonType.Capsule : ButtonType.Normal)
                .onClick(() => {
                  this.setChapterSortMode(MergedMangaReference.CHAPTER_SORT_PRIORITY);
                })
            }
            .width('100%')
          }

          ForEach(this.getMemberReferences(), (ref: MergedMangaReference) => {
            Column({ space: 8 }) {
              Text(this.getTitleForRef(ref))
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
              Row() {
                Text($r('app.string.merge_info_manga'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_secondary'))
                  .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: ref.isInfoManga })
                  .onChange((on: boolean) => {
                    if (on) {
                      this.setInfoManga(ref);
                    }
                  })
              }
              .width('100%')
              Row() {
                Text($r('app.string.merge_chapter_updates'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_secondary'))
                  .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: ref.getChapterUpdates })
                  .onChange((on: boolean) => {
                    this.toggleChapterUpdates(ref, on);
                  })
              }
              .width('100%')
              Row() {
                Text($r('app.string.merge_download_chapters'))
                  .fontSize(13)
                  .fontColor($r('app.color.text_secondary'))
                  .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: ref.downloadChapters })
                  .onChange((on: boolean) => {
                    this.toggleDownload(ref, on);
                  })
              }
              .width('100%')
              Button($r('app.string.merge_remove_source'))
                .type(ButtonType.Normal)
                .width('100%')
                .backgroundColor(Color.Transparent)
                .fontColor($r('app.color.text_secondary'))
                .onClick(() => {
                  this.removeRef(ref);
                })
            }
            .width('100%')
            .padding(12)
            .backgroundColor($r('app.color.surface_variant'))
            .borderRadius(8)
          }, (ref: MergedMangaReference) => `${ref.id}`)

          Button(this.saving ? $r('app.string.action_saving') : $r('app.string.action_save'))
            .width('100%')
            .enabled(!this.saving)
            .onClick(() => {
              this.save();
            })
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.merge_settings_title')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
