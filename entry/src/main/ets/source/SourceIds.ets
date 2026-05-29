import { SourceIdGenerator } from './SourceIdGenerator';

/**
 * Built-in source IDs. Existing IDs are kept for DB compatibility;
 * new sources use {@link SourceIdGenerator} aligned with upstream HttpSource.
 */
export class SourceIds {
  /** @see TachiyomiSY exh.source.MERGED_SOURCE_ID (LEWD_SOURCE_SERIES + 69) */
  static readonly MERGED: number = 6969;
  static readonly MERGED_NAME = 'Merged';

  static readonly COPYMANGA_NAME = '拷贝漫画';
  static readonly COPYMANGA_LANG = 'zh';
  /** Matches copymanga-copy20 extension code 80. */
  static readonly COPYMANGA_VERSION = 80;

  static readonly MANGADEX_NAME = 'MangaDex';
  static readonly MANGADEX_LANG = 'all';
  static readonly MANGADEX_VERSION = 14;

  /** Matches copymanga-copy20 / Tachiyomi extension id */
  static readonly COPYMANGA: number = 6696312508930833206;

  static readonly VOMIC: number = 3001986353;
  static readonly BAOZI: number = 4654438345013653772;

  static readonly MANGADEX: number = SourceIdGenerator.generateId(
    SourceIds.MANGADEX_NAME,
    SourceIds.MANGADEX_LANG,
    SourceIds.MANGADEX_VERSION
  );

  static readonly LOCAL_NAME = '本地';
  static readonly LOCAL_LANG = 'local';
  static readonly LOCAL_VERSION = 0;

  static readonly LOCAL: number = SourceIdGenerator.generateId(
    SourceIds.LOCAL_NAME,
    SourceIds.LOCAL_LANG,
    SourceIds.LOCAL_VERSION
  );
}
