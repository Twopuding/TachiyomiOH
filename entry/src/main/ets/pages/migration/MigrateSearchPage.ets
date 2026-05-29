import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { migrationFlagLabel } from '../../common/MigrationFlagLabels';
import { MangaRepository } from '../../repository/MangaRepository';
import { MangaCatalogItem } from '../../source/MangaCatalogItem';
import { MigrationFlag } from '../../model/MigrationFlag';
import { MangaMigrationService } from '../../service/MangaMigrationService';

interface MigrateSearchParams {
  fromMangaId?: number;
  fromTitle?: string;
  toSourceId?: number;
  toSourceName?: string;
}

/** @see TachiyomiSY MigrateSourceSearchScreen + MigrateMangaDialog */
@Entry
@Component
struct MigrateSearchPage {
  @State fromMangaId: number = 0;
  @State fromTitle: string = '';
  @State toSourceId: number = 0;
  @State toSourceName: string = '';
  @State query: string = '';
  @State results: MangaCatalogItem[] = [];
  @State searching: boolean = false;
  @State migrating: boolean = false;
  @State statusMessage: string = '';
  @State showMigrateDialog: boolean = false;
  @State pendingTarget: MangaCatalogItem | null = null;
  @State applicableFlags: MigrationFlag[] = [];
  @State selectedFlags: Set<MigrationFlag> = new Set();
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  private migrationService: MangaMigrationService = MangaMigrationService.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as MigrateSearchParams;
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

  private async openMigrateDialog(item: MangaCatalogItem): Promise<void> {
    if (this.fromMangaId <= 0 || this.migrating) {
      return;
    }
    this.pendingTarget = item;
    this.applicableFlags = await this.migrationService.getApplicableFlags(this.fromMangaId);
    const defaults = await this.migrationService.getDefaultFlags();
    const selected = new Set<MigrationFlag>();
    for (let i = 0; i < this.applicableFlags.length; i++) {
      const flag = this.applicableFlags[i];
      if (defaults.has(flag)) {
        selected.add(flag);
      }
    }
    this.selectedFlags = selected;
    this.showMigrateDialog = true;
  }

  private toggleFlag(flag: MigrationFlag): void {
    const next = new Set<MigrationFlag>(this.selectedFlags);
    if (next.has(flag)) {
      next.delete(flag);
    } else {
      next.add(flag);
    }
    this.selectedFlags = next;
  }

  private isFlagSelected(flag: MigrationFlag): boolean {
    return this.selectedFlags.has(flag);
  }

  private async runMigration(replace: boolean): Promise<void> {
    if (this.pendingTarget === null || this.fromMangaId <= 0 || this.migrating) {
      return;
    }
    this.showMigrateDialog = false;
    this.migrating = true;
    this.statusMessage = '';
    try {
      const newId = await this.migrationService.migrate(
        this.fromMangaId,
        this.pendingTarget,
        { flags: this.selectedFlags, replace: replace }
      );
      router.replaceUrl({
        url: 'pages/manga/MangaDetailPage',
        params: { mangaId: newId }
      });
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.migrating = false;
      this.pendingTarget = null;
    }
  }

  @Builder
  MigrateDialogSheet() {
    Column({ space: 12 }) {
      Text($r('app.string.migration_dialog_title'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .width('100%')
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        ForEach(this.applicableFlags, (flag: MigrationFlag) => {
          Button(migrationFlagLabel(flag), { type: ButtonType.Capsule })
            .fontSize(12)
            .margin({ right: 8, bottom: 8 })
            .backgroundColor(this.isFlagSelected(flag) ?
              $r('app.color.accent') : $r('app.color.surface_variant'))
            .fontColor(this.isFlagSelected(flag) ? Color.White : $r('app.color.text_primary'))
            .onClick(() => {
              this.toggleFlag(flag);
            })
        }, (flag: MigrationFlag) => `flag_${flag}`)
      }
      .width('100%')

      Row({ space: 8 }) {
        Button($r('app.string.migration_copy'))
          .type(ButtonType.Capsule)
          .layoutWeight(1)
          .backgroundColor($r('app.color.surface_variant'))
          .fontColor($r('app.color.text_primary'))
          .enabled(!this.migrating)
          .onClick(() => {
            this.runMigration(false);
          })
        Button($r('app.string.migration_replace'))
          .type(ButtonType.Capsule)
          .layoutWeight(1)
          .backgroundColor($r('app.color.accent'))
          .fontColor(Color.White)
          .enabled(!this.migrating)
          .onClick(() => {
            this.runMigration(true);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
  }

  build() {
    HdsNavigation() {
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          TextInput({ text: this.query, placeholder: $r('app.string.migrate_search_hint') })
            .layoutWeight(1)
            .onChange((value: string) => {
              this.query = value;
            })
          Button($r('app.string.action_search'))
            .type(ButtonType.Capsule)
            .backgroundColor($r('app.color.accent'))
            .fontColor(Color.White)
            .enabled(!this.searching)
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
            .padding({ left: 16, right: 16 })
        }

        if (this.searching || this.migrating) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color($r('app.color.accent'))
        }

        List() {
          ForEach(this.results, (item: MangaCatalogItem) => {
            ListItem() {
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
                  if (item.author.length > 0) {
                    Text(item.author)
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'))
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
              }
              .width('100%')
              .padding(12)
              .backgroundColor($r('app.color.surface_variant'))
              .borderRadius(10)
              .onClick(() => {
                this.openMigrateDialog(item);
              })
            }
            .padding({ left: 16, right: 16, bottom: 8 })
          }, (item: MangaCatalogItem) => `${item.sourceId}_${item.url}`)
        }
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar(
      this.toSourceName.length > 0 ? this.toSourceName : $r('app.string.action_migrate')
    ))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
    .bindSheet(this.showMigrateDialog, this.MigrateDialogSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      onDisappear: () => {
        this.showMigrateDialog = false;
      }
    })
  }
}
