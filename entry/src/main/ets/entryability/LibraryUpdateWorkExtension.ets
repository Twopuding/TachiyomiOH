import { WorkSchedulerExtensionAbility, workScheduler } from '@kit.BackgroundTasksKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { MangaRepository } from '../repository/MangaRepository';
import { AppPreferences } from '../common/AppPreferences';

const DOMAIN = 0x0000;
const TAG = 'LibraryUpdateWork';

export default class LibraryUpdateWorkExtension extends WorkSchedulerExtensionAbility {
  onWorkStart(work: workScheduler.WorkInfo): void {
    hilog.info(DOMAIN, TAG, 'onWorkStart workId=%{public}d', work.workId);
    const prefs = AppPreferences.getInstance();
    if (!prefs.autoUpdateEnabled) {
      hilog.info(DOMAIN, TAG, 'Auto update disabled, skipping');
      return;
    }
    MangaRepository.getInstance().init(this.context).then(() => {
      return MangaRepository.getInstance().checkLibraryUpdates();
    }).then((result) => {
      hilog.info(DOMAIN, TAG,
        'Background update done: checked=%{public}d updated=%{public}d failed=%{public}d',
        result.checked, result.updated, result.failed);
    }).catch((err: Error) => {
      hilog.error(DOMAIN, TAG, 'Background update failed: %{public}s', err.message);
    });
  }

  onWorkStop(work: workScheduler.WorkInfo): void {
    hilog.info(DOMAIN, TAG, 'onWorkStop workId=%{public}d', work.workId);
  }
}
