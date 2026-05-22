import { hilog } from '@kit.PerformanceAnalysisKit';
import { BackupExtensionAbility, BundleVersion } from '@kit.CoreFileKit';
import { BackupService } from '../backup/BackupService';
import { MangaRepository } from '../repository/MangaRepository';

const DOMAIN = 0x0000;
const TAG = 'EntryBackupAbility';

export default class EntryBackupAbility extends BackupExtensionAbility {
  async onBackup() {
    hilog.info(DOMAIN, TAG, 'onBackup start');
    try {
      await MangaRepository.getInstance().init(this.context);
      await BackupService.getInstance().writeAutoBackup(this.context);
      hilog.info(DOMAIN, TAG, 'onBackup ok');
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      hilog.error(DOMAIN, TAG, 'onBackup failed: %{public}s', message);
    }
  }

  async onRestore(bundleVersion: BundleVersion) {
    hilog.info(DOMAIN, TAG, 'onRestore start %{public}s', JSON.stringify(bundleVersion));
    try {
      await MangaRepository.getInstance().init(this.context);
      const restored = await BackupService.getInstance().restoreAutoBackup(this.context);
      hilog.info(DOMAIN, TAG, 'onRestore ok restored=%{public}s', String(restored));
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      hilog.error(DOMAIN, TAG, 'onRestore failed: %{public}s', message);
    }
  }
}
