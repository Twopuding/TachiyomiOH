import { util } from '@kit.ArkTS';

/**
 * PKCE code verifier for MyAnimeList OAuth (matches upstream Tachiyomi).
 */
export class PkceUtil {
  static generateCodeVerifier(): string {
    const bytes = new Uint8Array(50);
    for (let i = 0; i < bytes.length; i++) {
      bytes[i] = Math.floor(Math.random() * 256);
    }
    const base64 = new util.Base64Helper();
    return base64.encodeToStringSync(bytes, util.Type.BASIC_URL_SAFE).replace(/=+$/, '');
  }
}
