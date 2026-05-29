import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import { VomicPageQuery } from './VomicDto';

const IV_TEXT = 'k8tUyS$m';

/**
 * Page request encryption for vomic API v2.
 * @see keiyoushi/extensions-source .../vomic/Vomic.kt pageListRequest
 */
export class VomicCrypto {
  static async buildPageQuery(mangaId: string, chapterId: string): Promise<VomicPageQuery> {
    const key = VomicCrypto.randomKey(24);
    const time = Date.now().toString();
    const payload = `${key}${IV_TEXT}cid=${chapterId}&mid=${mangaId}${time}`;
    const encrypted = await VomicCrypto.encryptTripleDes(key, payload);
    const query = new VomicPageQuery();
    query.key = key;
    query.time = time;
    query.encrypted = encrypted;
    return query;
  }

  private static randomKey(length: number): string {
    const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
    let result = '';
    for (let i = 0; i < length; i++) {
      result += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    return result;
  }

  private static async encryptTripleDes(keyText: string, plainText: string): Promise<string> {
    const keyBytes = VomicCrypto.utf8Bytes(keyText);
    const ivBytes = VomicCrypto.utf8Bytes(IV_TEXT);
    const plainBytes = VomicCrypto.utf8Bytes(plainText);

    const symKeyGenerator = cryptoFramework.createSymKeyGenerator('3DES192');
    const keyBlob: cryptoFramework.DataBlob = { data: keyBytes };
    const symKey = await symKeyGenerator.convertKey(keyBlob);
    const ivBlob: cryptoFramework.DataBlob = { data: ivBytes };
    const ivParams: cryptoFramework.IvParamsSpec = {
      algName: 'IvParamsSpec',
      iv: ivBlob
    };

    const cipher = cryptoFramework.createCipher('3DES192|CBC|PKCS7');
    await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, symKey, ivParams);
    const plainBlob: cryptoFramework.DataBlob = { data: plainBytes };
    const out = await cipher.doFinal(plainBlob);
    const base64 = new util.Base64Helper();
    return base64.encodeToStringSync(out.data, util.Type.BASIC);
  }

  private static utf8Bytes(text: string): Uint8Array {
    const buffer: number[] = [];
    for (let i = 0; i < text.length; i++) {
      const code = text.charCodeAt(i);
      if (code < 0x80) {
        buffer.push(code);
      } else if (code < 0x800) {
        buffer.push(0xc0 | (code >> 6), 0x80 | (code & 0x3f));
      } else {
        buffer.push(0xe0 | (code >> 12), 0x80 | ((code >> 6) & 0x3f), 0x80 | (code & 0x3f));
      }
    }
    return new Uint8Array(buffer);
  }
}
