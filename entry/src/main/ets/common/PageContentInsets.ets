import { MaterialEffectHelper } from './MaterialEffectHelper';

/**
 * Insets for tab-root pages under HdsTabs floating bar (API 23+).
 * Apply horizontal/top on fixed chrome; apply bottom only inside Scroll/List content so the
 * scroll viewport stays full-screen and list items can draw under the floating tab bar.
 * See HarmonyOS 6.1 HdsTabs.barFloatingStyle (barOverlap + barSideMargin + barBottomMargin + gradientMask).
 */
export class PageContentInsets {
  private static readonly HORIZONTAL_VP: number = 16;
  private static readonly CONTENT_TOP_VP: number = 12;
  /** Floating tab bar body height (matches Index barHeight). */
  private static readonly FLOATING_TAB_BAR_VP: number = 64;
  private static readonly FLOATING_TAB_SIDE_MARGIN_VP: number = 16;
  /** HdsTabs.barBottomMargin — HDS API 23 standard (official samples use 28vp; expandSafeArea already covers the nav indicator). */
  private static readonly FLOATING_TAB_BOTTOM_MARGIN_VP: number = 28;
  /** Extra scroll clearance above gradient mask (Index gradientMask.maskHeight 92). */
  private static readonly FLOATING_TAB_CONTENT_CLEARANCE_VP: number = 24;
  private static readonly LEGACY_TAB_BAR_VP: number = 16;

  static floatingTabBarHeightVp(): number {
    return PageContentInsets.FLOATING_TAB_BAR_VP;
  }

  static floatingTabBottomMarginVp(): number {
    return PageContentInsets.FLOATING_TAB_BOTTOM_MARGIN_VP;
  }

  static floatingTabSideMarginVp(): number {
    return PageContentInsets.FLOATING_TAB_SIDE_MARGIN_VP;
  }

  static tabPageBottomVp(navigationBarHeightVp: number): number {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return PageContentInsets.LEGACY_TAB_BAR_VP;
    }
    return PageContentInsets.FLOATING_TAB_BAR_VP +
      PageContentInsets.FLOATING_TAB_BOTTOM_MARGIN_VP +
      PageContentInsets.FLOATING_TAB_CONTENT_CLEARANCE_VP;
  }

  static tabPageHorizontalVp(): number {
    return PageContentInsets.HORIZONTAL_VP;
  }

  static tabPageTopVp(): number {
    return PageContentInsets.CONTENT_TOP_VP;
  }

  /** Top inset for scroll/list body under a transparent gradient title bar (API 23+). */
  static tabPageListContentTopVp(): number {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return PageContentInsets.CONTENT_TOP_VP;
    }
    return 0;
  }
}
