import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

const CJK_START = 0x4e00;
const CJK_END = 0x9fa5;

/**
 * Simplified Chinese conversion (copymanga-copy20 / luhuiguo chinese-utils dictionaries).
 */
export class CopyMangaChineseConverter {
  private static instance: CopyMangaChineseConverter | null = null;
  private charMap: string[] = [];
  private phraseRules: Array<[string, string]> = [];
  private ready: boolean = false;

  static getInstance(): CopyMangaChineseConverter {
    if (CopyMangaChineseConverter.instance === null) {
      CopyMangaChineseConverter.instance = new CopyMangaChineseConverter();
    }
    return CopyMangaChineseConverter.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.ready) {
      return;
    }
    const rm = context.resourceManager;
    const decoder = util.TextDecoder.create('utf-8');
    const simpBuf = await rm.getRawFileContent('copymanga_simp.txt');
    const simpText = decoder.decodeToString(new Uint8Array(simpBuf.buffer));
    this.charMap = simpText.split(/\r?\n/);
    const lexBuf = await rm.getRawFileContent('copymanga_simplified.txt');
    const lexText = decoder.decodeToString(new Uint8Array(lexBuf.buffer));
    const rules: Array<[string, string]> = [];
    const lines = lexText.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i].trim();
      if (line.length === 0 || line.startsWith('#')) {
        continue;
      }
      const eq = line.indexOf('=');
      if (eq > 0) {
        rules.push([line.substring(0, eq), line.substring(eq + 1)]);
      }
    }
    rules.sort((a, b) => b[0].length - a[0].length);
    this.phraseRules = rules;
    this.ready = true;
  }

  toSimplified(text: string): string {
    if (!this.ready || text.length === 0) {
      return text;
    }
    let result = text;
    for (let i = 0; i < this.phraseRules.length; i++) {
      const rule = this.phraseRules[i];
      if (result.indexOf(rule[0]) >= 0) {
        result = result.split(rule[0]).join(rule[1]);
      }
    }
    const chars: string[] = [];
    for (let i = 0; i < result.length; i++) {
      const code = result.charCodeAt(i);
      if (code >= CJK_START && code <= CJK_END) {
        const mapped = this.charMap[code - CJK_START];
        chars.push(mapped !== undefined && mapped.length > 0 ? mapped : result.charAt(i));
      } else {
        chars.push(result.charAt(i));
      }
    }
    return chars.join('');
  }
}
