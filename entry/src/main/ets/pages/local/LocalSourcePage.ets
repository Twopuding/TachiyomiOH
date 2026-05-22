import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaRepository } from '../../repository/MangaRepository';
import { LocalMangaScanner } from '../../source/local/LocalMangaScanner';

@Entry
@Component
export struct LocalSourcePage {
  @State rootPath: string = '';
  @State statusMessage: string = '';
  @State mangaCount: number = 0;
  @State busy: boolean = false;
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    SafeAreaInsets.refreshFromContext(getContext(this));
    this.refresh();
  }

  private getUiContext(): common.UIAbilityContext {
    return getContext(this) as common.UIAbilityContext;
  }

  private async refresh(): Promise<void> {
    const localRepo = this.repository.getLocalSourceRepository();
    this.rootPath = localRepo.getRootPath();
    this.repository.invalidateLocalScan();
    if (localRepo.isRootConfigured()) {
      const all = await LocalMangaScanner.scanAll();
      this.mangaCount = all.length;
    } else {
      this.mangaCount = 0;
    }
  }

  private async resetDefault(): Promise<void> {
    this.busy = true;
    try {
      await this.repository.getLocalSourceRepository().resetToDefault(this.getUiContext());
      this.repository.invalidateLocalScan();
      this.statusMessage = '已重置为应用内目录';
      await this.refresh();
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.busy = false;
    }
  }

  private async pickRoot(): Promise<void> {
    this.busy = true;
    try {
      const root = await this.repository.getLocalSourceRepository().pickRootFromDocument(this.getUiContext());
      this.repository.invalidateLocalScan();
      this.statusMessage = `目录已设置：${root}`;
      await this.refresh();
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.busy = false;
    }
  }

  private async importCbz(): Promise<void> {
    this.busy = true;
    try {
      const dest = await this.repository.getLocalSourceRepository().importCbzFile(this.getUiContext());
      this.repository.invalidateLocalScan();
      this.statusMessage = `已导入：${dest}`;
      await this.refresh();
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.busy = false;
    }
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 16 }) {
          Text($r('app.string.local_source_desc'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          Column({ space: 8 }) {
            Text($r('app.string.local_source_root'))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Text(this.rootPath)
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
            if (this.mangaCount > 0) {
              Text(`${this.mangaCount} 部本地漫画`)
                .fontSize(12)
                .fontColor($r('app.color.accent'))
                .width('100%')
            }
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          Button($r('app.string.local_source_reset'))
            .type(ButtonType.Capsule)
            .width('100%')
            .backgroundColor($r('app.color.surface_variant'))
            .fontColor($r('app.color.text_primary'))
            .enabled(!this.busy)
            .onClick(() => {
              this.resetDefault();
            })

          Button($r('app.string.local_source_pick'))
            .type(ButtonType.Capsule)
            .width('100%')
            .backgroundColor($r('app.color.accent'))
            .fontColor(Color.White)
            .enabled(!this.busy)
            .onClick(() => {
              this.pickRoot();
            })

          Button($r('app.string.local_source_import_cbz'))
            .type(ButtonType.Capsule)
            .width('100%')
            .backgroundColor($r('app.color.surface_variant'))
            .fontColor($r('app.color.accent'))
            .enabled(!this.busy)
            .onClick(() => {
              this.importCbz();
            })

          Text($r('app.string.local_source_hint'))
            .fontSize(11)
            .fontColor($r('app.color.text_tertiary'))
            .width('100%')

          if (this.busy) {
            LoadingProgress()
              .width(32)
              .height(32)
              .color($r('app.color.accent'))
          }

          if (this.statusMessage.length > 0) {
            Text(this.statusMessage)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
      .scrollBar(BarState.Off)
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.local_source_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
