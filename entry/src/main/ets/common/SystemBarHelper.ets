import { ConfigurationConstant } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

/** Light icons/text on dark backgrounds; dark icons/text on light backgrounds. */
const SYSTEM_BAR_CONTENT_DARK: string = '#FF1A1A1A';
const SYSTEM_BAR_CONTENT_LIGHT: string = '#FFF5F5F7';

/**
 * Applies immersive system bar colors that match the active color mode.
 * Fixes inverted status bar glyphs on dark theme (dark icons on dark background).
 */
export class SystemBarHelper {
  /** Resolves ability config color mode; defaults to dark when unset (dark-first UI). */
  static resolveColorMode(configColorMode?: ConfigurationConstant.ColorMode): ConfigurationConstant.ColorMode {
    if (configColorMode !== undefined &&
      configColorMode !== ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET) {
      return configColorMode;
    }
    return ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  }

  static isDarkColorMode(colorMode: ConfigurationConstant.ColorMode): boolean {
    return colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  }

  static contentColorForMode(colorMode: ConfigurationConstant.ColorMode): string {
    return SystemBarHelper.isDarkColorMode(colorMode) ?
      SYSTEM_BAR_CONTENT_LIGHT : SYSTEM_BAR_CONTENT_DARK;
  }

  static async applyForWindow(
    win: window.Window,
    configColorMode?: ConfigurationConstant.ColorMode
  ): Promise<void> {
    const resolved = SystemBarHelper.resolveColorMode(configColorMode);
    const contentColor = SystemBarHelper.contentColorForMode(resolved);
    await win.setWindowSystemBarProperties({
      statusBarColor: '#00000000',
      navigationBarColor: '#00000000',
      statusBarContentColor: contentColor,
      navigationBarContentColor: contentColor
    });
  }
}
