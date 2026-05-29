import { deviceInfo } from '@kit.BasicServicesKit';
import { hdsMaterial } from '@kit.UIDesignKit';
import { AppConstants } from './AppConstants';

export interface SystemMaterialEffectConfig {
  materialType: hdsMaterial.MaterialType;
  materialLevel: hdsMaterial.MaterialLevel;
}

export class MaterialEffectHelper {
  private static immersiveSupported: boolean | null = null;

  static isApi23OrAbove(): boolean {
    try {
      return deviceInfo.sdkApiVersion >= AppConstants.MIN_API_FOR_HDS_MATERIAL;
    } catch (_error) {
      return false;
    }
  }

  static supportsImmersiveMaterial(): boolean {
    if (MaterialEffectHelper.immersiveSupported !== null) {
      return MaterialEffectHelper.immersiveSupported;
    }

    try {
      const supportedTypes: hdsMaterial.MaterialType[] = hdsMaterial.getSystemMaterialTypes();
      MaterialEffectHelper.immersiveSupported =
        supportedTypes.includes(hdsMaterial.MaterialType.IMMERSIVE);
    } catch (_error) {
      MaterialEffectHelper.immersiveSupported = false;
    }

    return MaterialEffectHelper.immersiveSupported;
  }

  static getAdaptiveEffect(): SystemMaterialEffectConfig {
    return {
      materialType: hdsMaterial.MaterialType.ADAPTIVE,
      materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
    };
  }

  /** Tab-root list pages: IMMERSIVE title bar with gradient scroll scrim (API 23+). */
  static getNavigationEffect(): SystemMaterialEffectConfig {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return MaterialEffectHelper.getAdaptiveEffect();
    }

    if (MaterialEffectHelper.supportsImmersiveMaterial()) {
      return {
        materialType: hdsMaterial.MaterialType.IMMERSIVE,
        materialLevel: hdsMaterial.MaterialLevel.EXQUISITE
      };
    }

    return {
      materialType: hdsMaterial.MaterialType.ADAPTIVE,
      materialLevel: hdsMaterial.MaterialLevel.SMOOTH
    };
  }

  /** Router stack (secondary) pages: opaque adaptive title bar — no IMMERSIVE transparency. */
  static getSecondaryPageEffect(): SystemMaterialEffectConfig {
    if (!MaterialEffectHelper.isApi23OrAbove()) {
      return MaterialEffectHelper.getAdaptiveEffect();
    }
    return {
      materialType: hdsMaterial.MaterialType.ADAPTIVE,
      materialLevel: hdsMaterial.MaterialLevel.SMOOTH
    };
  }
}
