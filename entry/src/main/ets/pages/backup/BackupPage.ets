import { common } from '@kit.AbilityKit';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { MangaRepository } from '../../repository/MangaRepository';

@Entry
@Component
export struct BackupPage {
  @State statusMessage: string = '';
  @State autoBackupLabel: string = '';
  @State busy: boolean = false;
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    SafeAreaInsets.refreshFromContext(getContext(this));
    this.refreshAutoBackupInfo();
  }

  private getUiContext(): common.UIAbilityContext {
    return getContext(this) as common.UIAbilityContext;
  }

  private async refreshAutoBackupInfo(): Promise<void> {
    const info = await this.repository.getAutoBackupInfo(this.getUiContext());
    if (info === null) {
      this.autoBackupLabel = '';
      return;
    }
    const date = new Date(info.modifiedAt);
    const sizeKb = (info.sizeBytes / 1024).toFixed(1);
    this.autoBackupLabel = `${date.toLocaleString()} · ${sizeKb} KB`;
  }

  private async exportBackup(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.statusMessage = '';
    try {
      const path = await this.repository.exportBackupToFile(this.getUiContext());
      this.statusMessage = `已导出：${path}`;
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.busy = false;
    }
  }

  private async importBackup(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.statusMessage = '';
    try {
      const count = await this.repository.importBackupFromFile(this.getUiContext());
      this.statusMessage = `已恢复 ${count} 部漫画`;
      await this.refreshAutoBackupInfo();
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.busy = false;
    }
  }

  private async createAutoBackup(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    try {
      await this.repository.writeAutoBackup(this.getUiContext());
      this.statusMessage = '本地自动备份已更新';
      await this.refreshAutoBackupInfo();
    } catch (err) {
      this.statusMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.busy = false;
    }
  }

  private async restoreAutoBackup(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    try {
      const ok = await this.repository.restoreAutoBackup(this.getUiContext());
      this.statusMessage = ok ? '已从本地自动备份恢复' : '未找到本地自动备份';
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
          Text($r('app.string.backup_desc'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          Column({ space: 8 }) {
            Button($r('app.string.backup_export'))
              .type(ButtonType.Capsule)
              .width('100%')
              .height(44)
              .backgroundColor($r('app.color.accent'))
              .fontColor(Color.White)
              .enabled(!this.busy)
              .onClick(() => {
                this.exportBackup();
              })

            Button($r('app.string.backup_import'))
              .type(ButtonType.Capsule)
              .width('100%')
              .height(44)
              .backgroundColor($r('app.color.surface_variant'))
              .fontColor($r('app.color.accent'))
              .enabled(!this.busy)
              .onClick(() => {
                this.importBackup();
              })
          }
          .width('100%')

          Column({ space: 8 }) {
            Text($r('app.string.backup_auto_title'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')

            if (this.autoBackupLabel.length > 0) {
              Text(this.autoBackupLabel)
                .fontSize(12)
                .fontColor($r('app.color.text_tertiary'))
                .width('100%')
            }

            Button($r('app.string.backup_auto_create'))
              .type(ButtonType.Capsule)
              .width('100%')
              .height(40)
              .backgroundColor($r('app.color.surface_variant'))
              .fontColor($r('app.color.text_primary'))
              .enabled(!this.busy)
              .onClick(() => {
                this.createAutoBackup();
              })

            Button($r('app.string.backup_auto_restore'))
              .type(ButtonType.Capsule)
              .width('100%')
              .height(40)
              .backgroundColor($r('app.color.surface_variant'))
              .fontColor($r('app.color.accent'))
              .enabled(!this.busy)
              .onClick(() => {
                this.restoreAutoBackup();
              })

            Text($r('app.string.backup_auto_hint'))
              .fontSize(11)
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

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
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.backup_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
