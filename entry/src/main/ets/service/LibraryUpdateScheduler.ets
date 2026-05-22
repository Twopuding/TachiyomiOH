import { workScheduler } from '@kit.BackgroundTasksKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppPreferences } from '../common/AppPreferences';

const DOMAIN = 0x0000;
const TAG = 'LibraryUpdateScheduler';
export const LIBRARY_UPDATE_WORK_ID = 2001;
const MIN_REPEAT_MS = 2 * 60 * 60 * 1000;

export class LibraryUpdateScheduler {
  private static instance: LibraryUpdateScheduler | null = null;

  static getInstance(): LibraryUpdateScheduler {
    if (LibraryUpdateScheduler.instance === null) {
      LibraryUpdateScheduler.instance = new LibraryUpdateScheduler();
    }
    return LibraryUpdateScheduler.instance;
  }

  async applySchedule(context: common.Context): Promise<void> {
    const prefs = AppPreferences.getInstance();
    if (!prefs.autoUpdateEnabled) {
      await this.cancelSchedule(context);
      return;
    }
    try {
      const uiContext = context as common.UIAbilityContext;
      const intervalMs = Math.max(prefs.autoUpdateIntervalHours * 60 * 60 * 1000, MIN_REPEAT_MS);
      const workInfo: workScheduler.WorkInfo = {
        workId: LIBRARY_UPDATE_WORK_ID,
        batteryStatus: workScheduler.BatteryStatus.BATTERY_STATUS_LOW_OR_OKAY,
        networkType: workScheduler.NetworkType.NETWORK_TYPE_ANY,
        isRepeat: true,
        repeatCycleTime: intervalMs,
        isPersisted: true,
        abilityName: 'LibraryUpdateWorkExtension',
        bundleName: uiContext.abilityInfo.bundleName
      };
      await workScheduler.startWork(workInfo);
      hilog.info(DOMAIN, TAG, 'Scheduled library update every %{public}d ms', intervalMs);
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      hilog.error(DOMAIN, TAG, 'Failed to schedule: %{public}s', msg);
    }
  }

  async cancelSchedule(context: common.Context): Promise<void> {
    try {
      const uiContext = context as common.UIAbilityContext;
      const workInfo: workScheduler.WorkInfo = {
        workId: LIBRARY_UPDATE_WORK_ID,
        abilityName: 'LibraryUpdateWorkExtension',
        bundleName: uiContext.abilityInfo.bundleName
      };
      await workScheduler.stopWork(workInfo, true);
      hilog.info(DOMAIN, TAG, 'Cancelled library update work');
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      hilog.error(DOMAIN, TAG, 'Failed to cancel: %{public}s', msg);
    }
  }
}
