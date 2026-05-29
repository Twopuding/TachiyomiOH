import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { migrationFlagLabel } from '../../common/MigrationFlagLabels';
import { EmptyStateView } from '../../components/EmptyStateView';
import { MangaRepository } from '../../repository/MangaRepository';
import { SourcePreferencesRepository } from '../../repository/SourcePreferencesRepository';
import { SourceLibraryCount } from '../../model/SourceLibraryCount';
import { MigrationFlag, allMigrationFlagValues } from '../../model/MigrationFlag';

/** @see TachiyomiSY MigrateSourceScreen + MigrationConfigScreenSheet */
@Entry
@Component
struct MigrateSourceListPage {
  @State items: SourceLibraryCount[] = [];
  @State loading: boolean = true;
  @State showConfigSheet: boolean = false;
  @State migrationFlags: Set<MigrationFlag> = new Set();
  @State configChipFlags: MigrationFlag[] = [];
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  private sourcePrefs: SourcePreferencesRepository = SourcePreferencesRepository.getInstance();

  aboutToAppear(): void {
    this.configChipFlags = this.buildConfigChipFlags();
    this.load();
    this.loadMigrationFlags();
  }

  private buildConfigChipFlags(): MigrationFlag[] {
    const all = allMigrationFlagValues();
    const chips: MigrationFlag[] = [];
    for (let i = 0; i < all.length; i++) {
      if (all[i] !== MigrationFlag.REMOVE_DOWNLOAD) {
        chips.push(all[i]);
      }
    }
    return chips;
  }

  private async load(): Promise<void> {
    this.loading = true;
    try {
      this.items = await this.repository.getSourcesWithLibraryCount();
    } finally {
      this.loading = false;
    }
  }

  private async loadMigrationFlags(): Promise<void> {
    this.migrationFlags = await this.sourcePrefs.getMigrationFlags();
  }

  private async toggleConfigFlag(flag: MigrationFlag): Promise<void> {
    this.migrationFlags = await this.sourcePrefs.toggleMigrationFlag(flag);
  }

  private isConfigFlagSelected(flag: MigrationFlag): boolean {
    return this.migrationFlags.has(flag);
  }

  private openSource(item: SourceLibraryCount): void {
    router.pushUrl({
      url: 'pages/migration/MigrateMangaListPage',
      params: { sourceId: item.source.id, sourceName: item.source.name }
    });
  }

  @Builder
  ConfigSheet() {
    Column({ space: 12 }) {
      Text($r('app.string.migration_config_data_header'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .width('100%')
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        ForEach(this.configChipFlags, (flag: MigrationFlag) => {
          Button(migrationFlagLabel(flag), { type: ButtonType.Capsule })
            .fontSize(12)
            .margin({ right: 8, bottom: 8 })
            .backgroundColor(this.isConfigFlagSelected(flag) ?
              $r('app.color.accent') : $r('app.color.surface_variant'))
            .fontColor(this.isConfigFlagSelected(flag) ? Color.White : $r('app.color.text_primary'))
            .onClick(() => {
              this.toggleConfigFlag(flag);
            })
        }, (flag: MigrationFlag) => `cfg_${flag}`)
      }
      .width('100%')

      Row({ space: 8 }) {
        Text($r('app.string.migration_flag_remove_downloads'))
          .fontSize(14)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.isConfigFlagSelected(MigrationFlag.REMOVE_DOWNLOAD) })
          .onChange((on: boolean) => {
            const has = this.isConfigFlagSelected(MigrationFlag.REMOVE_DOWNLOAD);
            if (on !== has) {
              this.toggleConfigFlag(MigrationFlag.REMOVE_DOWNLOAD);
            }
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
  }

  build() {
    HdsNavigation() {
      Column() {
        Row() {
          Blank().layoutWeight(1)
          Button($r('app.string.migration_config'))
            .type(ButtonType.Capsule)
            .fontSize(12)
            .height(32)
            .backgroundColor($r('app.color.surface_variant'))
            .fontColor($r('app.color.text_primary'))
            .margin({ right: 16, top: 8 })
            .onClick(() => {
              this.showConfigSheet = true;
            })
        }
        .width('100%')

        if (this.loading) {
          Column() {
            LoadingProgress()
              .width(48)
              .height(48)
              .color($r('app.color.accent'))
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.items.length === 0) {
          EmptyStateView({
            title: $r('app.string.migrate_empty_title'),
            description: $r('app.string.migrate_empty_desc')
          })
            .layoutWeight(1)
        } else {
          List() {
            ForEach(this.items, (item: SourceLibraryCount) => {
              ListItem() {
                Row({ space: 12 }) {
                  Column({ space: 2 }) {
                    Text(item.source.name)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.text_primary'))
                    Text(`${item.count}`)
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'))
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  SymbolGlyph($r('sys.symbol.chevron_right'))
                    .fontSize(14)
                    .fontColor([$r('app.color.text_tertiary')])
                }
                .width('100%')
                .padding(14)
                .backgroundColor($r('app.color.surface'))
                .borderRadius(12)
                .onClick(() => {
                  this.openSource(item);
                })
              }
              .padding({ left: 16, right: 16, bottom: 8 })
            }, (item: SourceLibraryCount) => `migrate_src_${item.source.id}`)
          }
          .width('100%')
          .layoutWeight(1)
          .edgeEffect(EdgeEffect.Spring)
        }
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.action_migrate')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
    .bindSheet(this.showConfigSheet, this.ConfigSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      onDisappear: () => {
        this.showConfigSheet = false;
      }
    })
  }
}
