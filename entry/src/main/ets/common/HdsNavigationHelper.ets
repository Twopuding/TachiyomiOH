import {
  HdsNavigationBadgeIconOptions,
  HdsNavigationIconOptions,
  HdsNavigationMenuContentOptions,
  HdsNavigationTitle,
  HdsNavigationTitleBarOptions,
  HdsNavigationTitleMode,
  ScrollEffectOptions,
  ScrollEffectType,
  SystemMaterialParams,
  TitleBarContentOptions,
  TitleBarStyleOptions
} from '@kit.UIDesignKit';
import { MaterialEffectHelper } from './MaterialEffectHelper';
import { SystemMaterialEffectConfig } from './MaterialEffectHelper';

export class HdsNavigationHelper {
  static tabTitleMode(): HdsNavigationTitleMode {
    return HdsNavigationTitleMode.MINI;
  }

  /** API 23+ list tab title bar: transparent gradient scrim over scrollable content (GRADIENT_BLUR). */
  private static listScrollEffectOpts(): ScrollEffectOptions {
    return {
      enableScrollEffect: false,
      scrollEffectType: ScrollEffectType.GRADIENT_BLUR
    };
  }

  static createTabListTitleBar(
    mainTitle: ResourceStr,
    navEffect?: SystemMaterialEffectConfig,
    menuItems?: Array<HdsNavigationBadgeIconOptions>
  ): HdsNavigationTitleBarOptions {
    const options = HdsNavigationHelper.createTitleBar(mainTitle, navEffect, menuItems);
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return options;
    }
    const scrollEffect = HdsNavigationHelper.listScrollEffectOpts();
    if (options.style !== undefined) {
      options.style.scrollEffectOpts = scrollEffect;
    } else {
      options.style = { scrollEffectOpts: scrollEffect };
    }
    return options;
  }

  static tabListScrollTargets(scroller: Scroller): Array<Scroller> {
    return MaterialEffectHelper.isApi23OrAbove() ? [scroller] : [];
  }

  static createTitleBar(
    mainTitle: ResourceStr,
    navEffect?: SystemMaterialEffectConfig,
    menuItems?: Array<HdsNavigationBadgeIconOptions>
  ): HdsNavigationTitleBarOptions {
    const title: HdsNavigationTitle = { mainTitle: mainTitle };
    let content: TitleBarContentOptions = { title: title };

    if (menuItems !== undefined && menuItems.length > 0) {
      const menu: HdsNavigationMenuContentOptions = { value: menuItems };
      content = { title: title, menu: menu };
    }

    const avoidSafeArea = MaterialEffectHelper.isApi23OrAbove();
    const enableComponentSafeArea = MaterialEffectHelper.isApi23OrAbove();

    if (navEffect !== undefined) {
      const material: SystemMaterialParams = {
        materialType: navEffect.materialType,
        materialLevel: navEffect.materialLevel
      };
      const style: TitleBarStyleOptions = { systemMaterialEffect: material };
      const options: HdsNavigationTitleBarOptions = {
        content: content,
        style: style,
        avoidLayoutSafeArea: avoidSafeArea,
        enableComponentSafeArea: enableComponentSafeArea
      };
      return options;
    }

    const options: HdsNavigationTitleBarOptions = {
      content: content,
      avoidLayoutSafeArea: avoidSafeArea,
      enableComponentSafeArea: enableComponentSafeArea
    };
    return options;
  }

  static createMenuItem(icon: Resource, action: () => void): HdsNavigationBadgeIconOptions {
    const iconOptions: HdsNavigationIconOptions = {
      icon: icon,
      label: '',
      action: action
    };
    const menuItem: HdsNavigationBadgeIconOptions = { content: iconOptions };
    return menuItem;
  }
}
