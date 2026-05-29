export class AppConstants {
  static readonly DB_NAME: string = 'tachiyomi_oh.db';
  static readonly DB_VERSION: number = 9;
  static readonly READER_PREFS_NAME: string = 'reader_prefs';
  static readonly HISTORY_LIMIT: number = 50;

  static readonly TAB_LIBRARY: number = 0;
  static readonly TAB_LATEST: number = 1;
  static readonly TAB_HISTORY: number = 2;
  static readonly TAB_BROWSE: number = 3;
  static readonly TAB_MORE: number = 4;

  static readonly TAB_COUNT: number = 5;

  /** Sub-sections inside the Latest tab (updates merged into latest). */
  static readonly LATEST_SECTION_FEED: number = 0;
  static readonly LATEST_SECTION_UPDATES: number = 1;
  static readonly MIN_API_FOR_HDS_MATERIAL: number = 23;

  static readonly GRID_COLUMNS_PHONE: number = 3;
  static readonly GRID_COLUMNS_TABLET: number = 5;
}
