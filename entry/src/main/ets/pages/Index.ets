import { HdsTabs, HdsTabsController } from '@kit.UIDesignKit';
import { SymbolGlyphModifier } from '@kit.ArkUI';
import { PageContentInsets } from '../common/PageContentInsets';
import { AppConstants } from '../common/AppConstants';
import { MaterialEffectHelper } from '../common/MaterialEffectHelper';
import { SafeAreaInsets } from '../common/SafeAreaInsets';
import { LatestTabRefreshSignal } from '../common/LatestTabRefreshSignal';
import { LibraryPage } from './library/LibraryPage';
import { LatestPage } from './latest/LatestPage';
import { BrowsePage } from './browse/BrowsePage';
import { HistoryPage } from './history/HistoryPage';
import { MorePage } from './more/MorePage';
@Entry
@Component
struct Index {
  @State currentTabIndex: number = AppConstants.TAB_LIBRARY;
  @State useApi23FloatingNav: boolean = false;
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private hdsTabController: HdsTabsController = new HdsTabsController();
  private tabEffect = MaterialEffectHelper.getAdaptiveEffect();
  /** Timestamp of last tap on the Latest tab bar item (for double-tap refresh). */
  private lastLatestTabTapMs: number = 0;

  aboutToAppear(): void {
    this.detectApi23FloatingNav();
    SafeAreaInsets.refreshFromContext(getContext(this));
  }

  private detectApi23FloatingNav(): void {
    this.useApi23FloatingNav = MaterialEffectHelper.isApi23OrAbove();
  }

  /** Double-tap the Latest tab to refresh feed / updates (aligned with SY tab reselect). */
  private handleTabBarClick(index: number): void {
    if (index !== AppConstants.TAB_LATEST) {
      this.lastLatestTabTapMs = 0;
      return;
    }
    const now = Date.now();
    if (this.lastLatestTabTapMs > 0 && now - this.lastLatestTabTapMs <= 400) {
      LatestTabRefreshSignal.requestRefresh();
      this.lastLatestTabTapMs = 0;
    } else {
      this.lastLatestTabTapMs = now;
    }
  }

  private getTabSymbol(index: number): Resource {
    switch (index) {
      case AppConstants.TAB_LIBRARY:
        return $r('sys.symbol.books_vertical_fill');
      case AppConstants.TAB_LATEST:
        return $r('sys.symbol.star_fill');
      case AppConstants.TAB_HISTORY:
        return $r('sys.symbol.clock_fill');
      case AppConstants.TAB_BROWSE:
        return $r('sys.symbol.square_grid_2x2');
      case AppConstants.TAB_MORE:
        return $r('sys.symbol.ellipsis_circle');
      default:
        return $r('sys.symbol.house_fill');
    }
  }

  private getTabLabel(index: number): Resource {
    switch (index) {
      case AppConstants.TAB_LIBRARY:
        return $r('app.string.tab_library');
      case AppConstants.TAB_LATEST:
        return $r('app.string.tab_latest');
      case AppConstants.TAB_HISTORY:
        return $r('app.string.tab_history');
      case AppConstants.TAB_BROWSE:
        return $r('app.string.tab_browse');
      case AppConstants.TAB_MORE:
        return $r('app.string.tab_more');
      default:
        return $r('app.string.tab_library');
    }
  }

  private buildTabSymbol(symbol: Resource, selected: boolean): SymbolGlyphModifier {
    return new SymbolGlyphModifier(symbol)
      .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      .fontWeight(FontWeight.Medium)
      .fontColor([selected ? $r('app.color.accent') : $r('app.color.tab_inactive')])
      .fontSize(22);
  }

  @Builder
  Api23FloatingMobileTabs() {
    HdsTabs({ controller: this.hdsTabController }) {
      TabContent() {
        LibraryPage()
      }
      .tabBar(new BottomTabBarStyle({
        normal: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_LIBRARY), false),
        selected: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_LIBRARY), true)
      }, this.getTabLabel(AppConstants.TAB_LIBRARY)))

      TabContent() {
        LatestPage()
      }
      .tabBar(new BottomTabBarStyle({
        normal: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_LATEST), false),
        selected: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_LATEST), true)
      }, this.getTabLabel(AppConstants.TAB_LATEST)))

      TabContent() {
        HistoryPage()
      }
      .tabBar(new BottomTabBarStyle({
        normal: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_HISTORY), false),
        selected: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_HISTORY), true)
      }, this.getTabLabel(AppConstants.TAB_HISTORY)))

      TabContent() {
        BrowsePage()
      }
      .tabBar(new BottomTabBarStyle({
        normal: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_BROWSE), false),
        selected: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_BROWSE), true)
      }, this.getTabLabel(AppConstants.TAB_BROWSE)))

      TabContent() {
        MorePage()
      }
      .tabBar(new BottomTabBarStyle({
        normal: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_MORE), false),
        selected: this.buildTabSymbol(this.getTabSymbol(AppConstants.TAB_MORE), true)
      }, this.getTabLabel(AppConstants.TAB_MORE)))
    }
    .width('100%')
    .height('100%')
    .barOverlap(true)
    .barPosition(BarPosition.End)
    .vertical(false)
    .barHeight(PageContentInsets.floatingTabBarHeightVp())
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .barFloatingStyle({
      barSideMargin: PageContentInsets.floatingTabSideMarginVp(),
      barBottomMargin: PageContentInsets.floatingTabBottomMarginVp(),
      gradientMask: {
        maskColor: $r('app.color.tab_gradient_mask'),
        maskHeight: 96
      },
      systemMaterialEffect: {
        materialType: this.tabEffect.materialType,
        materialLevel: this.tabEffect.materialLevel
      }
    })
    .onChange((index: number) => {
      this.currentTabIndex = index;
    })
    .onTabBarClick((index: number) => {
      this.handleTabBarClick(index);
    })
  }

  @Builder
  LegacyMobileTabs() {
    Tabs({ barPosition: BarPosition.End, index: this.currentTabIndex }) {
      TabContent() {
        LibraryPage()
      }.tabBar(this.getTabLabel(AppConstants.TAB_LIBRARY))

      TabContent() {
        LatestPage()
      }.tabBar(this.getTabLabel(AppConstants.TAB_LATEST))

      TabContent() {
        HistoryPage()
      }.tabBar(this.getTabLabel(AppConstants.TAB_HISTORY))

      TabContent() {
        BrowsePage()
      }.tabBar(this.getTabLabel(AppConstants.TAB_BROWSE))

      TabContent() {
        MorePage()
      }.tabBar(this.getTabLabel(AppConstants.TAB_MORE))
    }
    .width('100%')
    .height('100%')
    .barMode(BarMode.Fixed)
    .onChange((index: number) => {
      this.currentTabIndex = index;
    })
    .onTabBarClick((index: number) => {
      this.handleTabBarClick(index);
    })
  }

  build() {
    Column() {
      if (this.useApi23FloatingNav) {
        this.Api23FloatingMobileTabs()
      } else {
        this.LegacyMobileTabs()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
    .padding({
      top: this.useApi23FloatingNav ? 0 : SafeAreaInsets.topInsetVp(this.statusBarHeightVp)
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
