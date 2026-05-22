/** Source category for browse tab grouping. */
export type SourceCategory = 'chinese' | 'multilang' | 'other';

export class Source {
  id: number = 0;
  name: string = '';
  lang: string = '';
  versionId: number = 1;
  isEnabled: boolean = true;
  isPinned: boolean = false;
  mangaCount: number = 0;
  supportsLatest: boolean = false;
  isNsfw: boolean = false;
  /** Built-in ArkTS source (Phase 5 builtin repo). */
  isInternal: boolean = false;
  baseUrl: string = '';
  packageName: string = '';
  browseCategory: SourceCategory = 'other';
}

export function createSource(
  id: number,
  name: string,
  lang: string,
  versionId: number,
  mangaCount: number,
  supportsLatest: boolean,
  isEnabled: boolean = true,
  isInternal: boolean = false,
  baseUrl: string = '',
  packageName: string = '',
  isNsfw: boolean = false,
  isPinned: boolean = false,
  browseCategory?: SourceCategory
): Source {
  const source = new Source();
  source.id = id;
  source.name = name;
  source.lang = lang;
  source.versionId = versionId;
  source.mangaCount = mangaCount;
  source.supportsLatest = supportsLatest;
  source.isEnabled = isEnabled;
  source.isInternal = isInternal;
  source.baseUrl = baseUrl;
  source.packageName = packageName;
  source.isNsfw = isNsfw;
  source.isPinned = isPinned;
  source.browseCategory = browseCategory ?? Source.inferCategory(lang);
  return source;
}

export namespace Source {
  export function inferCategory(lang: string): SourceCategory {
    if (lang === 'zh' || lang === 'zh-Hans' || lang === 'zh-Hant') {
      return 'chinese';
    }
    if (lang === 'all' || lang === 'en' || lang === 'ja' || lang === 'ko') {
      return 'multilang';
    }
    return 'other';
  }
}
