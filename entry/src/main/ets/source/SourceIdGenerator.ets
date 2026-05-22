/**
 * Aligns with upstream HttpSource.generateId(name, lang, versionId).
 * @see TachiyomiSY source-api HttpSource.kt
 */
export class SourceIdGenerator {
  /**
   * MD5 key: "${name.lowercase()}/$lang/$versionId", first 8 bytes as unsigned long, sign bit cleared.
   */
  static generateId(name: string, lang: string, versionId: number): number {
    const key = `${name.toLowerCase()}/${lang}/${versionId}`;
    const digest = Md5.digestUtf8(key);
    let id = 0n;
    for (let i = 0; i < 8; i++) {
      id = (id << 8n) | BigInt(digest[i] & 0xff);
    }
    const masked = id & 0x7FFFFFFFFFFFFFFFn;
    return Number(masked);
  }
}

/** Minimal MD5 for source ID generation (UTF-8 input). */
class Md5 {
  static digestUtf8(text: string): Uint8Array {
    const bytes = Md5.encodeUtf8(text);
    return Md5.digest(bytes);
  }

  private static encodeUtf8(text: string): Uint8Array {
    const codeUnits: number[] = [];
    for (let i = 0; i < text.length; i++) {
      let c = text.charCodeAt(i);
      if (c < 0x80) {
        codeUnits.push(c);
      } else if (c < 0x800) {
        codeUnits.push(0xc0 | (c >> 6), 0x80 | (c & 0x3f));
      } else if (c >= 0xd800 && c < 0xdc00 && i + 1 < text.length) {
        const c2 = text.charCodeAt(++i);
        const cp = 0x10000 + ((c & 0x3ff) << 10) + (c2 & 0x3ff);
        codeUnits.push(
          0xf0 | (cp >> 18),
          0x80 | ((cp >> 12) & 0x3f),
          0x80 | ((cp >> 6) & 0x3f),
          0x80 | (cp & 0x3f)
        );
      } else {
        codeUnits.push(0xe0 | (c >> 12), 0x80 | ((c >> 6) & 0x3f), 0x80 | (c & 0x3f));
      }
    }
    return new Uint8Array(codeUnits);
  }

  private static digest(input: Uint8Array): Uint8Array {
    const originalLength = input.length;
    const bitLen = originalLength * 8;
    const padLen = ((56 - (originalLength + 1) % 64) + 64) % 64;
    const totalLen = originalLength + 1 + padLen + 8;
    const buffer = new Uint8Array(totalLen);
    buffer.set(input);
    buffer[originalLength] = 0x80;
    const view = new DataView(buffer.buffer);
    view.setUint32(totalLen - 8, bitLen >>> 0, true);
    view.setUint32(totalLen - 4, Math.floor(bitLen / 0x100000000), true);

    let a0 = 0x67452301;
    let b0 = 0xefcdab89;
    let c0 = 0x98badcfe;
    let d0 = 0x10325476;

    const blocks = totalLen / 64;
    for (let block = 0; block < blocks; block++) {
      const w = new Uint32Array(80);
      for (let i = 0; i < 16; i++) {
        w[i] = view.getUint32(block * 64 + i * 4, true);
      }
      for (let i = 16; i < 80; i++) {
        w[i] = Md5.rotateLeft(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
      }
      let a = a0;
      let b = b0;
      let c = c0;
      let d = d0;
      for (let i = 0; i < 80; i++) {
        let f = 0;
        let g = 0;
        if (i < 16) {
          f = (b & c) | (~b & d);
          g = i;
        } else if (i < 32) {
          f = (d & b) | (~d & c);
          g = (5 * i + 1) % 16;
        } else if (i < 48) {
          f = b ^ c ^ d;
          g = (3 * i + 5) % 16;
        } else {
          f = c ^ (b | ~d);
          g = (7 * i) % 16;
        }
        const temp = d;
        d = c;
        c = b;
        const sum = (a + f + w[g] + Md5.K[i]) >>> 0;
        b = (b + Md5.rotateLeft(sum, Md5.S[i])) >>> 0;
        a = temp;
      }
      a0 = (a0 + a) >>> 0;
      b0 = (b0 + b) >>> 0;
      c0 = (c0 + c) >>> 0;
      d0 = (d0 + d) >>> 0;
    }

    const out = new Uint8Array(16);
    const outView = new DataView(out.buffer);
    outView.setUint32(0, a0, true);
    outView.setUint32(4, b0, true);
    outView.setUint32(8, c0, true);
    outView.setUint32(12, d0, true);
    return out;
  }

  private static rotateLeft(value: number, shift: number): number {
    return ((value << shift) | (value >>> (32 - shift))) >>> 0;
  }

  private static readonly S: number[] = [
    7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
    5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
    4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
    6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21
  ];

  private static readonly K: number[] = [
    0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501,
    0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be, 0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821,
    0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
    0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a,
    0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c, 0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70,
    0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
    0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1,
    0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1, 0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391
  ];
}
