/** TachiyomiOH JSON backup format (`.tachibk` extension, not upstream protobuf). */
export const BACKUP_FORMAT_ID: string = 'tachiyomi-oh';
export const BACKUP_FORMAT_VERSION: number = 1;

export interface BackupSourcePrefs {
  enabled: BackupSourceFlag[];
  pinned: BackupSourceFlag[];
}

export interface BackupSourceFlag {
  id: number;
  value: boolean;
}

export interface BackupCategoryRecord {
  name: string;
  sort: number;
  flags: number;
}

export interface BackupMangaRecord {
  title: string;
  author: string;
  coverUrl: string;
  url: string;
  description: string;
  status: number;
  viewer: number;
  thumbnailUrl: string;
  genre: string;
  dateAdded: number;
  sourceId: number;
  sourceName: string;
  unreadCount: number;
  lastReadChapter: string;
  isFavorite: boolean;
  lastUpdated: number;
  categoryNames: string[];
}

export interface BackupChapterRecord {
  mangaSourceId: number;
  mangaUrl: string;
  name: string;
  url: string;
  scanlator: string;
  dateUpload: number;
  chapterNumber: number;
  isRead: boolean;
  isBookmarked: boolean;
  sourceOrder: number;
  readProgress: number;
  lastPageRead: number;
}

export interface BackupHistoryRecord {
  mangaSourceId: number;
  mangaUrl: string;
  chapterUrl: string;
  lastRead: number;
  lastPageRead: number;
}

export interface BackupMangaCategoryRecord {
  mangaSourceId: number;
  mangaUrl: string;
  categoryName: string;
}

export interface BackupSavedSearchRecord {
  sourceId: number;
  name: string;
  query: string;
  createdAt: number;
}

export interface BackupChapterDownloadRecord {
  mangaSourceId: number;
  mangaUrl: string;
  chapterUrl: string;
  pageCount: number;
  downloadedAt: number;
}

export interface BackupPayload {
  format: string;
  version: number;
  exportedAt: number;
  categories: BackupCategoryRecord[];
  mangas: BackupMangaRecord[];
  chapters: BackupChapterRecord[];
  history: BackupHistoryRecord[];
  mangaCategories: BackupMangaCategoryRecord[];
  savedSearches: BackupSavedSearchRecord[];
  chapterDownloads: BackupChapterDownloadRecord[];
  sourcePrefs: BackupSourcePrefs;
}

export function createEmptyBackupPayload(): BackupPayload {
  return {
    format: BACKUP_FORMAT_ID,
    version: BACKUP_FORMAT_VERSION,
    exportedAt: Date.now(),
    categories: [],
    mangas: [],
    chapters: [],
    history: [],
    mangaCategories: [],
    savedSearches: [],
    chapterDownloads: [],
    sourcePrefs: { enabled: [], pinned: [] }
  };
}
