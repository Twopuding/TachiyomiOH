import { window } from '@kit.ArkUI';
import { MaterialEffectHelper } from './MaterialEffectHelper';

/**
 * Persists system bar avoid-area heights (vp) for immersive fullscreen layout.
 * Call initFromWindow after setWindowLayoutFullScreen in EntryAbility.
 */
export class SafeAreaInsets {
  static readonly STATUS_BAR_HEIGHT_VP: string = 'statusBarHeightVp';
  static readonly NAVIGATION_BAR_HEIGHT_VP: string = 'navigationBarHeightVp';

  static initFromWindow(win: window.Window): void {
    SafeAreaInsets.updateFromWindow(win);
    win.on('avoidAreaChange', (_data: window.AvoidAreaOptions) => {
      SafeAreaInsets.updateFromWindow(win);
    });
  }

  static updateFromWindow(win: window.Window): void {
    const systemArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
    AppStorage.setOrCreate(SafeAreaInsets.STATUS_BAR_HEIGHT_VP, px2vp(systemArea.topRect.height));

    const navArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
    AppStorage.setOrCreate(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP, px2vp(navArea.bottomRect.height));
  }

  static async refreshFromContext(context: Context): Promise<void> {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      AppStorage.setOrCreate(SafeAreaInsets.STATUS_BAR_HEIGHT_VP, 0);
      AppStorage.setOrCreate(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP, 0);
      return;
    }
    try {
      const win = await window.getLastWindow(context);
      SafeAreaInsets.updateFromWindow(win);
    } catch (_err) {
      // Window not ready yet
    }
  }

  /** Fallback 32vp until getWindowAvoidArea returns a value after first layout. */
  private static readonly STATUS_BAR_FALLBACK_VP: number = 32;

  static topInsetVp(storedHeightVp: number, extraVp: number = 0): number {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return extraVp;
    }
    const top = storedHeightVp > 0 ? storedHeightVp : SafeAreaInsets.STATUS_BAR_FALLBACK_VP;
    return top + extraVp;
  }
}
