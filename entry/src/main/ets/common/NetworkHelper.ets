import { connection } from '@kit.NetworkKit';

/**
 * Network capability helpers for download restrictions (Phase 8).
 */
export class NetworkHelper {
  static isOnWifi(): boolean {
    try {
      const handle = connection.getDefaultNetSync();
      const caps = connection.getNetCapabilitiesSync(handle);
      return caps.bearerTypes.indexOf(connection.NetBearType.BEARER_WIFI) >= 0;
    } catch (_err) {
      return true;
    }
  }
}
