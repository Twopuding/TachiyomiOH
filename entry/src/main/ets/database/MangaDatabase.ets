import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppConstants } from '../common/AppConstants';
import { Manga, createManga, extractRemoteUrl, captureMangaOgFields } from '../model/Manga';
import { Chapter, createChapter } from '../model/Chapter';
import { History, createHistory } from '../model/History';
import { SavedSearch, createSavedSearch } from '../model/SavedSearch';
import {
  LibraryCategory,
  createLibraryCategory,
  DEFAULT_LIBRARY_CATEGORIES,
  LEGACY_CATEGORY_LABELS
} from '../model/LibraryCategory';
import { ChapterDownload, createChapterDownload } from '../model/ChapterDownload';
import {
  BackupChapterDownloadRecord,
  BackupHistoryRecord,
  BackupMangaCategoryRecord
} from '../model/BackupPayload';
import { MangaTrack } from '../model/MangaTrack';
import { MergeMangaSettingsUpdate, MergedMangaReference } from '../model/MergedMangaReference';

const DOMAIN = 0x0000;
const TAG = 'MangaDatabase';

const SQL_CREATE_MANGA: string = `CREATE TABLE IF NOT EXISTS manga (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  author TEXT NOT NULL DEFAULT '',
  artist TEXT NOT NULL DEFAULT '',
  cover_url TEXT NOT NULL DEFAULT '',
  url TEXT NOT NULL DEFAULT '',
  description TEXT NOT NULL DEFAULT '',
  status INTEGER NOT NULL DEFAULT 0,
  viewer INTEGER NOT NULL DEFAULT 0,
  thumbnail_url TEXT NOT NULL DEFAULT '',
  genre TEXT NOT NULL DEFAULT '',
  date_added INTEGER NOT NULL DEFAULT 0,
  source_id INTEGER NOT NULL,
  source_name TEXT NOT NULL DEFAULT '',
  unread_count INTEGER NOT NULL DEFAULT 0,
  last_read_chapter TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT '',
  is_favorite INTEGER NOT NULL DEFAULT 1,
  last_updated INTEGER NOT NULL DEFAULT 0,
  notes TEXT NOT NULL DEFAULT ''
)`;

const SQL_CREATE_CHAPTER: string = `CREATE TABLE IF NOT EXISTS chapter (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  manga_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  url TEXT NOT NULL DEFAULT '',
  scanlator TEXT NOT NULL DEFAULT '',
  date_upload INTEGER NOT NULL DEFAULT 0,
  chapter_number REAL NOT NULL DEFAULT 0,
  is_read INTEGER NOT NULL DEFAULT 0,
  is_bookmarked INTEGER NOT NULL DEFAULT 0,
  source_order INTEGER NOT NULL DEFAULT 0,
  read_progress REAL NOT NULL DEFAULT 0,
  last_page_read INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY(manga_id) REFERENCES manga(id) ON DELETE CASCADE
)`;

const SQL_CREATE_HISTORY: string = `CREATE TABLE IF NOT EXISTS history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  manga_id INTEGER NOT NULL,
  chapter_id INTEGER NOT NULL,
  last_read INTEGER NOT NULL DEFAULT 0,
  last_page_read INTEGER NOT NULL DEFAULT 0,
  UNIQUE(manga_id, chapter_id)
)`;

const SQL_CREATE_META: string = `CREATE TABLE IF NOT EXISTS db_meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
)`;

const SQL_CREATE_SAVED_SEARCH: string = `CREATE TABLE IF NOT EXISTS saved_search (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  query TEXT NOT NULL,
  created_at INTEGER NOT NULL DEFAULT 0
)`;

const SQL_CREATE_LIBRARY_CATEGORY: string = `CREATE TABLE IF NOT EXISTS library_category (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  sort INTEGER NOT NULL DEFAULT 0,
  flags INTEGER NOT NULL DEFAULT 0
)`;

const SQL_CREATE_CHAPTER_DOWNLOAD: string = `CREATE TABLE IF NOT EXISTS chapter_download (
  chapter_id INTEGER PRIMARY KEY,
  manga_id INTEGER NOT NULL,
  page_count INTEGER NOT NULL DEFAULT 0,
  downloaded_at INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY(chapter_id) REFERENCES chapter(id) ON DELETE CASCADE,
  FOREIGN KEY(manga_id) REFERENCES manga(id) ON DELETE CASCADE
)`;

const SQL_CREATE_MERGED: string = `CREATE TABLE IF NOT EXISTS merged (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  info_manga INTEGER NOT NULL DEFAULT 0,
  get_chapter_updates INTEGER NOT NULL DEFAULT 1,
  chapter_sort_mode INTEGER NOT NULL DEFAULT 0,
  chapter_priority INTEGER NOT NULL DEFAULT 0,
  download_chapters INTEGER NOT NULL DEFAULT 1,
  merge_id INTEGER NOT NULL,
  merge_url TEXT NOT NULL,
  manga_id INTEGER,
  manga_url TEXT NOT NULL,
  manga_source INTEGER NOT NULL,
  FOREIGN KEY(manga_id) REFERENCES manga(id) ON DELETE SET NULL,
  FOREIGN KEY(merge_id) REFERENCES manga(id) ON DELETE CASCADE
)`;

const SQL_CREATE_MANGA_SYNC: string = `CREATE TABLE IF NOT EXISTS manga_sync (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  manga_id INTEGER NOT NULL,
  sync_id INTEGER NOT NULL,
  remote_id INTEGER NOT NULL,
  library_id INTEGER NOT NULL DEFAULT 0,
  title TEXT NOT NULL,
  last_chapter_read REAL NOT NULL DEFAULT 0,
  total_chapters INTEGER NOT NULL DEFAULT 0,
  status INTEGER NOT NULL DEFAULT 0,
  score REAL NOT NULL DEFAULT 0,
  remote_url TEXT NOT NULL DEFAULT '',
  start_date INTEGER NOT NULL DEFAULT 0,
  finish_date INTEGER NOT NULL DEFAULT 0,
  private INTEGER NOT NULL DEFAULT 0,
  UNIQUE(manga_id, sync_id),
  FOREIGN KEY(manga_id) REFERENCES manga(id) ON DELETE CASCADE
)`;

const SQL_CREATE_MANGA_LIBRARY_CATEGORY: string = `CREATE TABLE IF NOT EXISTS manga_library_category (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  manga_id INTEGER NOT NULL,
  category_id INTEGER NOT NULL,
  UNIQUE(manga_id, category_id),
  FOREIGN KEY(manga_id) REFERENCES manga(id) ON DELETE CASCADE,
  FOREIGN KEY(category_id) REFERENCES library_category(id) ON DELETE CASCADE
)`;

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: AppConstants.DB_NAME,
  securityLevel: relationalStore.SecurityLevel.S1
};

const MANGA_V2_COLUMNS: string[] = [
  'url TEXT NOT NULL DEFAULT \'\'',
  'description TEXT NOT NULL DEFAULT \'\'',
  'status INTEGER NOT NULL DEFAULT 0',
  'viewer INTEGER NOT NULL DEFAULT 0',
  'thumbnail_url TEXT NOT NULL DEFAULT \'\'',
  'genre TEXT NOT NULL DEFAULT \'\'',
  'date_added INTEGER NOT NULL DEFAULT 0'
];

const CHAPTER_V2_COLUMNS: string[] = [
  'url TEXT NOT NULL DEFAULT \'\'',
  'source_order INTEGER NOT NULL DEFAULT 0',
  'read_progress REAL NOT NULL DEFAULT 0',
  'last_page_read INTEGER NOT NULL DEFAULT 0'
];

/**
 * RelationalStore wrapper for library, chapters, and reading history persistence.
 */
export class MangaDatabase {
  private static instance: MangaDatabase | null = null;
  private store: relationalStore.RdbStore | null = null;

  static getInstance(): MangaDatabase {
    if (MangaDatabase.instance === null) {
      MangaDatabase.instance = new MangaDatabase();
    }
    return MangaDatabase.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.store !== null) {
      return;
    }
    this.store = await relationalStore.getRdbStore(context, STORE_CONFIG);
    await this.store.executeSql(SQL_CREATE_META);
    await this.store.executeSql(SQL_CREATE_MANGA);
    await this.store.executeSql(SQL_CREATE_CHAPTER);
    await this.store.executeSql(SQL_CREATE_HISTORY);
    await this.store.executeSql(SQL_CREATE_SAVED_SEARCH);
    await this.store.executeSql(SQL_CREATE_LIBRARY_CATEGORY);
    await this.store.executeSql(SQL_CREATE_MANGA_LIBRARY_CATEGORY);
    await this.store.executeSql(SQL_CREATE_CHAPTER_DOWNLOAD);
    await this.store.executeSql(SQL_CREATE_MANGA_SYNC);
    await this.store.executeSql(SQL_CREATE_MERGED);
    await this.runMigrations();
    hilog.info(DOMAIN, TAG, 'Database initialized (v%{public}d)', AppConstants.DB_VERSION);
  }

  private async runMigrations(): Promise<void> {
    const current = await this.getSchemaVersion();
    if (current >= AppConstants.DB_VERSION) {
      return;
    }
    if (current < 2) {
      await this.migrateToV2();
    }
    if (current < 3) {
      await this.migrateToV3();
    }
    if (current < 4) {
      await this.migrateToV4();
    }
    if (current < 5) {
      await this.migrateToV5();
    }
    if (current < 6) {
      await this.migrateToV6();
    }
    if (current < 7) {
      await this.migrateToV7();
    }
    if (current < 8) {
      await this.migrateToV8();
    }
    if (current < 9) {
      await this.migrateToV9();
    }
    await this.setSchemaVersion(AppConstants.DB_VERSION);
  }

  private async migrateToV3(): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(SQL_CREATE_SAVED_SEARCH);
    hilog.info(DOMAIN, TAG, 'Migrated schema to v3');
  }

  private async migrateToV4(): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(SQL_CREATE_LIBRARY_CATEGORY);
    await s.executeSql(SQL_CREATE_MANGA_LIBRARY_CATEGORY);
    const categoryIds: number[] = [];
    for (let i = 0; i < DEFAULT_LIBRARY_CATEGORIES.length; i++) {
      await s.executeSql(
        'INSERT INTO library_category (name, sort, flags) VALUES (?, ?, 0)',
        [DEFAULT_LIBRARY_CATEGORIES[i], i]
      );
      categoryIds.push(await this.getLastInsertId());
    }
    const rs = await s.querySql('SELECT id, category FROM manga WHERE is_favorite = 1');
    if (rs.goToFirstRow()) {
      do {
        const mangaId = rs.getLong(rs.getColumnIndex('id'));
        const label = rs.getString(rs.getColumnIndex('category'));
        if (extractRemoteUrl(label).length > 0) {
          continue;
        }
        const legacyIndex = LEGACY_CATEGORY_LABELS.indexOf(label);
        if (legacyIndex >= 0 && legacyIndex < categoryIds.length) {
          await this.linkMangaToCategory(mangaId, categoryIds[legacyIndex]);
          await s.executeSql('UPDATE manga SET category = ? WHERE id = ?', ['', mangaId]);
        }
      } while (rs.goToNextRow());
    }
    rs.close();
    hilog.info(DOMAIN, TAG, 'Migrated schema to v4');
  }

  private async migrateToV5(): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(SQL_CREATE_CHAPTER_DOWNLOAD);
    hilog.info(DOMAIN, TAG, 'Migrated schema to v5');
  }

  private async migrateToV6(): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(SQL_CREATE_MANGA_SYNC);
    hilog.info(DOMAIN, TAG, 'Migrated schema to v6');
  }

  private async migrateToV7(): Promise<void> {
    const s = this.requireStore();
    try {
      await s.executeSql(`ALTER TABLE manga ADD COLUMN artist TEXT NOT NULL DEFAULT ''`);
    } catch (_err) {
      // Column may already exist on fresh schema
    }
    hilog.info(DOMAIN, TAG, 'Migrated schema to v7');
  }

  private async migrateToV8(): Promise<void> {
    const s = this.requireStore();
    try {
      await s.executeSql(`ALTER TABLE manga ADD COLUMN notes TEXT NOT NULL DEFAULT ''`);
    } catch (_err) {
      // Column may already exist on fresh schema
    }
    hilog.info(DOMAIN, TAG, 'Migrated schema to v8');
  }

  private async migrateToV9(): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(SQL_CREATE_MERGED);
    try {
      await s.executeSql('CREATE INDEX IF NOT EXISTS merged_merge_id_index ON merged(merge_id)');
    } catch (_err) {
      // Index may already exist
    }
    hilog.info(DOMAIN, TAG, 'Migrated schema to v9');
  }

  private async migrateToV2(): Promise<void> {
    const s = this.requireStore();
    for (let i = 0; i < MANGA_V2_COLUMNS.length; i++) {
      try {
        await s.executeSql(`ALTER TABLE manga ADD COLUMN ${MANGA_V2_COLUMNS[i]}`);
      } catch (_err) {
        // Column may already exist on fresh schema
      }
    }
    for (let i = 0; i < CHAPTER_V2_COLUMNS.length; i++) {
      try {
        await s.executeSql(`ALTER TABLE chapter ADD COLUMN ${CHAPTER_V2_COLUMNS[i]}`);
      } catch (_err) {
        // Column may already exist on fresh schema
      }
    }
    const rs = await s.querySql('SELECT id, category, cover_url, last_updated FROM manga');
    if (rs.goToFirstRow()) {
      do {
        const id = rs.getLong(rs.getColumnIndex('id'));
        const category = rs.getString(rs.getColumnIndex('category'));
        const remoteUrl = extractRemoteUrl(category);
        if (remoteUrl.length > 0) {
          const cover = rs.getString(rs.getColumnIndex('cover_url'));
          const updated = rs.getLong(rs.getColumnIndex('last_updated'));
          await s.executeSql(
            'UPDATE manga SET url = ?, thumbnail_url = ?, date_added = ? WHERE id = ?',
            [remoteUrl, cover, updated > 0 ? updated : Date.now(), id]
          );
        }
      } while (rs.goToNextRow());
    }
    rs.close();
    hilog.info(DOMAIN, TAG, 'Migrated schema to v2');
  }

  private async getSchemaVersion(): Promise<number> {
    const s = this.requireStore();
    try {
      const rs = await s.querySql(
        'SELECT value FROM db_meta WHERE key = ?',
        ['schema_version']
      );
      let version = 0;
      if (rs.goToFirstRow()) {
        version = parseInt(rs.getString(rs.getColumnIndex('value')), 10);
      }
      rs.close();
      return isNaN(version) ? 0 : version;
    } catch (_err) {
      return 0;
    }
  }

  private async setSchemaVersion(version: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(
      'INSERT OR REPLACE INTO db_meta (key, value) VALUES (?, ?)',
      ['schema_version', String(version)]
    );
  }

  async getAllManga(categoryId: number = 0): Promise<Manga[]> {
    const s = this.requireStore();
    let rs: relationalStore.ResultSet;
    if (categoryId > 0) {
      rs = await s.querySql(
        `SELECT m.* FROM manga m
         INNER JOIN manga_library_category mlc ON m.id = mlc.manga_id
         WHERE m.is_favorite = 1 AND mlc.category_id = ?
         ORDER BY m.last_updated DESC`,
        [categoryId]
      );
    } else {
      rs = await s.querySql(
        'SELECT * FROM manga WHERE is_favorite = 1 ORDER BY last_updated DESC'
      );
    }
    const list: Manga[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToManga(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getMangaById(id: number): Promise<Manga | null> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT * FROM manga WHERE id = ?', [id]);
    let manga: Manga | null = null;
    if (rs.goToFirstRow()) {
      manga = this.rowToManga(rs);
    }
    rs.close();
    return manga;
  }

  async findMangaBySourceUrl(sourceId: number, url: string): Promise<Manga | null> {
    if (url.length === 0) {
      return null;
    }
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM manga WHERE source_id = ? AND url = ? LIMIT 1',
      [sourceId, url]
    );
    let manga: Manga | null = null;
    if (rs.goToFirstRow()) {
      manga = this.rowToManga(rs);
    }
    rs.close();
    return manga;
  }

  async getLibraryMangaBySourceId(sourceId: number): Promise<Manga[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM manga WHERE is_favorite = 1 AND source_id = ? ORDER BY title ASC',
      [sourceId]
    );
    const list: Manga[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToManga(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async countLibraryMangaBySource(): Promise<Map<number, number>> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT source_id, COUNT(*) AS cnt FROM manga WHERE is_favorite = 1 GROUP BY source_id'
    );
    const map = new Map<number, number>();
    if (rs.goToFirstRow()) {
      do {
        map.set(rs.getLong(rs.getColumnIndex('source_id')), rs.getLong(rs.getColumnIndex('cnt')));
      } while (rs.goToNextRow());
    }
    rs.close();
    return map;
  }

  async getMangaWithUnread(): Promise<Manga[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM manga WHERE is_favorite = 1 AND unread_count > 0 ORDER BY last_updated DESC'
    );
    const list: Manga[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToManga(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getChaptersByMangaId(mangaId: number): Promise<Chapter[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM chapter WHERE manga_id = ? ORDER BY source_order ASC, chapter_number ASC',
      [mangaId]
    );
    const list: Chapter[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToChapter(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getChapterById(id: number): Promise<Chapter | null> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT * FROM chapter WHERE id = ?', [id]);
    let chapter: Chapter | null = null;
    if (rs.goToFirstRow()) {
      chapter = this.rowToChapter(rs);
    }
    rs.close();
    return chapter;
  }

  async getRecentHistory(limit: number): Promise<History[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      `SELECT h.* FROM history h
       INNER JOIN chapter c ON c.id = h.chapter_id
       ORDER BY h.last_read DESC LIMIT ?`,
      [limit]
    );
    const list: History[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToHistory(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getLastHistoryForManga(mangaId: number): Promise<History | null> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM history WHERE manga_id = ? ORDER BY last_read DESC LIMIT 1',
      [mangaId]
    );
    let history: History | null = null;
    if (rs.goToFirstRow()) {
      history = this.rowToHistory(rs);
    }
    rs.close();
    return history;
  }

  async insertManga(manga: Manga): Promise<number> {
    MangaDatabase.ensureOgFields(manga);
    const s = this.requireStore();
    const now = Date.now();
    if (manga.dateAdded === 0) {
      manga.dateAdded = now;
    }
    if (manga.lastUpdated === 0) {
      manga.lastUpdated = now;
    }
    if (manga.thumbnailUrl.length === 0 && manga.coverUrl.length > 0) {
      manga.thumbnailUrl = manga.coverUrl;
    }
    await s.executeSql(
      `INSERT INTO manga (title, author, artist, cover_url, url, description, status, viewer,
        thumbnail_url, genre, date_added, source_id, source_name, unread_count,
        last_read_chapter, category, is_favorite, last_updated, notes)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        MangaDatabase.dbTitle(manga),
        MangaDatabase.dbAuthor(manga),
        MangaDatabase.dbArtist(manga),
        MangaDatabase.dbCoverUrl(manga),
        manga.url,
        MangaDatabase.dbDescription(manga),
        MangaDatabase.dbStatus(manga),
        manga.viewer,
        MangaDatabase.dbThumbnailUrl(manga),
        MangaDatabase.dbGenre(manga),
        manga.dateAdded,
        manga.sourceId,
        manga.sourceName,
        manga.unreadCount,
        manga.lastReadChapter,
        manga.category,
        manga.isFavorite ? 1 : 0,
        manga.lastUpdated,
        manga.notes
      ]
    );
    return await this.getLastInsertId();
  }

  async updateManga(manga: Manga): Promise<void> {
    MangaDatabase.ensureOgFields(manga);
    const s = this.requireStore();
    await s.executeSql(
      `UPDATE manga SET title = ?, author = ?, artist = ?, cover_url = ?, url = ?, description = ?,
        status = ?, viewer = ?, thumbnail_url = ?, genre = ?, date_added = ?,
        source_id = ?, source_name = ?, unread_count = ?, last_read_chapter = ?,
        category = ?, is_favorite = ?, last_updated = ?, notes = ?
       WHERE id = ?`,
      [
        MangaDatabase.dbTitle(manga),
        MangaDatabase.dbAuthor(manga),
        MangaDatabase.dbArtist(manga),
        MangaDatabase.dbCoverUrl(manga),
        manga.url,
        MangaDatabase.dbDescription(manga),
        MangaDatabase.dbStatus(manga),
        manga.viewer,
        MangaDatabase.dbThumbnailUrl(manga),
        MangaDatabase.dbGenre(manga),
        manga.dateAdded,
        manga.sourceId,
        manga.sourceName,
        manga.unreadCount,
        manga.lastReadChapter,
        manga.category,
        manga.isFavorite ? 1 : 0,
        manga.lastUpdated,
        manga.notes,
        manga.id
      ]
    );
  }

  private static ensureOgFields(manga: Manga): void {
    if (manga.ogTitle.length === 0 && manga.title.length > 0) {
      captureMangaOgFields(manga);
    }
  }

  private static dbTitle(manga: Manga): string {
    return manga.ogTitle;
  }

  private static dbAuthor(manga: Manga): string {
    return manga.ogAuthor;
  }

  private static dbArtist(manga: Manga): string {
    return manga.ogArtist;
  }

  private static dbThumbnailUrl(manga: Manga): string {
    return manga.ogThumbnailUrl;
  }

  private static dbCoverUrl(manga: Manga): string {
    if (manga.ogThumbnailUrl.length > 0) {
      return manga.ogThumbnailUrl;
    }
    return manga.coverUrl;
  }

  private static dbDescription(manga: Manga): string {
    return manga.ogDescription;
  }

  private static dbGenre(manga: Manga): string {
    return manga.ogGenre;
  }

  private static dbStatus(manga: Manga): number {
    return manga.ogStatus;
  }

  async getChapterDownload(chapterId: number): Promise<ChapterDownload | null> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM chapter_download WHERE chapter_id = ?',
      [chapterId]
    );
    let record: ChapterDownload | null = null;
    if (rs.goToFirstRow()) {
      record = this.rowToChapterDownload(rs);
    }
    rs.close();
    return record;
  }

  async getAllChapterDownloads(): Promise<ChapterDownload[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM chapter_download ORDER BY downloaded_at DESC'
    );
    const list: ChapterDownload[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToChapterDownload(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async upsertChapterDownload(record: ChapterDownload): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(
      `INSERT INTO chapter_download (chapter_id, manga_id, page_count, downloaded_at)
       VALUES (?, ?, ?, ?)
       ON CONFLICT(chapter_id) DO UPDATE SET
         page_count = excluded.page_count,
         downloaded_at = excluded.downloaded_at`,
      [record.chapterId, record.mangaId, record.pageCount, record.downloadedAt]
    );
  }

  async deleteChapterDownload(chapterId: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM chapter_download WHERE chapter_id = ?', [chapterId]);
  }

  async countChapterDownloadsForManga(mangaId: number): Promise<number> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT COUNT(*) AS cnt FROM chapter_download WHERE manga_id = ?',
      [mangaId]
    );
    let count = 0;
    if (rs.goToFirstRow()) {
      count = rs.getLong(rs.getColumnIndex('cnt'));
    }
    rs.close();
    return count;
  }

  /** Distinct library manga ids that have at least one track; optional syncId scopes to one service. */
  async getTrackedMangaIds(syncId: number = 0): Promise<number[]> {
    const s = this.requireStore();
    let sql = 'SELECT DISTINCT manga_id FROM manga_sync';
    const args: number[] = [];
    if (syncId > 0) {
      sql += ' WHERE sync_id = ?';
      args.push(syncId);
    }
    const rs = await s.querySql(sql, args);
    const ids: number[] = [];
    if (rs.goToFirstRow()) {
      do {
        ids.push(rs.getLong(rs.getColumnIndex('manga_id')));
      } while (rs.goToNextRow());
    }
    rs.close();
    return ids;
  }

  async getTracksByMangaId(mangaId: number): Promise<MangaTrack[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM manga_sync WHERE manga_id = ? ORDER BY sync_id ASC',
      [mangaId]
    );
    const list: MangaTrack[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToTrack(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getAllTracksGroupedByMangaId(): Promise<Map<number, MangaTrack[]>> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT * FROM manga_sync ORDER BY manga_id ASC, sync_id ASC');
    const map = new Map<number, MangaTrack[]>();
    if (rs.goToFirstRow()) {
      do {
        const track = this.rowToTrack(rs);
        const existing = map.get(track.mangaId);
        if (existing === undefined) {
          map.set(track.mangaId, [track]);
        } else {
          existing.push(track);
        }
      } while (rs.goToNextRow());
    }
    rs.close();
    return map;
  }

  async upsertTrack(track: MangaTrack): Promise<MangaTrack> {
    const s = this.requireStore();
    if (track.id > 0) {
      await s.executeSql(
        `UPDATE manga_sync SET remote_id = ?, library_id = ?, title = ?,
          last_chapter_read = ?, total_chapters = ?, status = ?, score = ?,
          remote_url = ?, start_date = ?, finish_date = ?, private = ?
         WHERE id = ?`,
        [
          track.remoteId, track.libraryId, track.title, track.lastChapterRead,
          track.totalChapters, track.status, track.score, track.remoteUrl,
          track.startDate, track.finishDate, track.isPrivate ? 1 : 0, track.id
        ]
      );
      return track;
    }
    await s.executeSql(
      `INSERT INTO manga_sync (manga_id, sync_id, remote_id, library_id, title,
        last_chapter_read, total_chapters, status, score, remote_url, start_date, finish_date, private)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        track.mangaId, track.syncId, track.remoteId, track.libraryId, track.title,
        track.lastChapterRead, track.totalChapters, track.status, track.score,
        track.remoteUrl, track.startDate, track.finishDate, track.isPrivate ? 1 : 0
      ]
    );
    track.id = await this.getLastInsertId();
    return track;
  }

  async deleteTrack(mangaId: number, syncId: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM manga_sync WHERE manga_id = ? AND sync_id = ?', [mangaId, syncId]);
  }

  async deleteManga(id: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM manga_sync WHERE manga_id = ?', [id]);
    await s.executeSql('DELETE FROM chapter_download WHERE manga_id = ?', [id]);
    await s.executeSql('DELETE FROM manga_library_category WHERE manga_id = ?', [id]);
    await s.executeSql('DELETE FROM history WHERE manga_id = ?', [id]);
    await s.executeSql('DELETE FROM chapter WHERE manga_id = ?', [id]);
    await s.executeSql('DELETE FROM manga WHERE id = ?', [id]);
  }

  async getLibraryCategories(): Promise<LibraryCategory[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM library_category ORDER BY sort ASC, id ASC'
    );
    const list: LibraryCategory[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToLibraryCategory(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async insertLibraryCategoryRecord(category: LibraryCategory): Promise<number> {
    const s = this.requireStore();
    await s.executeSql(
      'INSERT INTO library_category (name, sort, flags) VALUES (?, ?, ?)',
      [category.name, category.sort, category.flags]
    );
    return await this.getLastInsertId();
  }

  async insertLibraryCategory(name: string): Promise<number> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT MAX(sort) AS max_sort FROM library_category');
    let sort = 0;
    if (rs.goToFirstRow()) {
      sort = rs.getLong(rs.getColumnIndex('max_sort')) + 1;
    }
    rs.close();
    await s.executeSql(
      'INSERT INTO library_category (name, sort, flags) VALUES (?, ?, 0)',
      [name, sort]
    );
    return await this.getLastInsertId();
  }

  async updateLibraryCategory(category: LibraryCategory): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(
      'UPDATE library_category SET name = ?, sort = ?, flags = ? WHERE id = ?',
      [category.name, category.sort, category.flags, category.id]
    );
  }

  async deleteLibraryCategory(categoryId: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM manga_library_category WHERE category_id = ?', [categoryId]);
    await s.executeSql('DELETE FROM library_category WHERE id = ?', [categoryId]);
  }

  async getCategoryIdsForManga(mangaId: number): Promise<number[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT category_id FROM manga_library_category WHERE manga_id = ?',
      [mangaId]
    );
    const ids: number[] = [];
    if (rs.goToFirstRow()) {
      do {
        ids.push(rs.getLong(rs.getColumnIndex('category_id')));
      } while (rs.goToNextRow());
    }
    rs.close();
    return ids;
  }

  async getCategoriesForManga(mangaId: number): Promise<LibraryCategory[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      `SELECT c.* FROM library_category c
       INNER JOIN manga_library_category mlc ON c.id = mlc.category_id
       WHERE mlc.manga_id = ?
       ORDER BY c.sort ASC`,
      [mangaId]
    );
    const list: LibraryCategory[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToLibraryCategory(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async setMangaCategories(mangaId: number, categoryIds: number[]): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM manga_library_category WHERE manga_id = ?', [mangaId]);
    for (let i = 0; i < categoryIds.length; i++) {
      await this.linkMangaToCategory(mangaId, categoryIds[i]);
    }
  }

  async toggleMangaCategory(mangaId: number, categoryId: number): Promise<boolean> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT id FROM manga_library_category WHERE manga_id = ? AND category_id = ?',
      [mangaId, categoryId]
    );
    let linked = false;
    if (rs.goToFirstRow()) {
      const linkId = rs.getLong(rs.getColumnIndex('id'));
      rs.close();
      await s.executeSql('DELETE FROM manga_library_category WHERE id = ?', [linkId]);
      return false;
    }
    rs.close();
    await this.linkMangaToCategory(mangaId, categoryId);
    return true;
  }

  async linkMangaToCategory(mangaId: number, categoryId: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(
      'INSERT OR IGNORE INTO manga_library_category (manga_id, category_id) VALUES (?, ?)',
      [mangaId, categoryId]
    );
  }

  async ensureDefaultCategories(): Promise<void> {
    const count = await this.getLibraryCategoryCount();
    if (count > 0) {
      return;
    }
    for (let i = 0; i < DEFAULT_LIBRARY_CATEGORIES.length; i++) {
      await this.insertLibraryCategory(DEFAULT_LIBRARY_CATEGORIES[i]);
    }
  }

  private async getLibraryCategoryCount(): Promise<number> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT COUNT(*) AS cnt FROM library_category');
    let count = 0;
    if (rs.goToFirstRow()) {
      count = rs.getLong(rs.getColumnIndex('cnt'));
    }
    rs.close();
    return count;
  }

  async insertChapter(chapter: Chapter): Promise<number> {
    const s = this.requireStore();
    await s.executeSql(
      `INSERT INTO chapter (manga_id, name, url, scanlator, date_upload, chapter_number,
        is_read, is_bookmarked, source_order, read_progress, last_page_read)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        chapter.mangaId,
        chapter.name,
        chapter.url,
        chapter.scanlator,
        chapter.dateUpload,
        chapter.chapterNumber,
        chapter.isRead ? 1 : 0,
        chapter.isBookmarked ? 1 : 0,
        chapter.sourceOrder,
        chapter.readProgress,
        chapter.lastPageRead
      ]
    );
    return await this.getLastInsertId();
  }

  async updateChapter(chapter: Chapter): Promise<void> {
    const s = this.requireStore();
    await s.executeSql(
      `UPDATE chapter SET name = ?, url = ?, scanlator = ?, date_upload = ?,
        chapter_number = ?, is_read = ?, is_bookmarked = ?, source_order = ?,
        read_progress = ?, last_page_read = ? WHERE id = ?`,
      [
        chapter.name,
        chapter.url,
        chapter.scanlator,
        chapter.dateUpload,
        chapter.chapterNumber,
        chapter.isRead ? 1 : 0,
        chapter.isBookmarked ? 1 : 0,
        chapter.sourceOrder,
        chapter.readProgress,
        chapter.lastPageRead,
        chapter.id
      ]
    );
  }

  async replaceChaptersForManga(mangaId: number, chapters: Chapter[]): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM chapter WHERE manga_id = ?', [mangaId]);
    for (let i = 0; i < chapters.length; i++) {
      chapters[i].mangaId = mangaId;
      await this.insertChapter(chapters[i]);
    }
  }

  async mergeChaptersFromSource(mangaId: number, incoming: Chapter[]): Promise<void> {
    const existing = await this.getChaptersByMangaId(mangaId);
    const byUrl: Map<string, Chapter> = new Map();
    for (let i = 0; i < existing.length; i++) {
      const ch = existing[i];
      if (ch.url.length > 0) {
        byUrl.set(ch.url, ch);
      }
    }
    const merged: Chapter[] = [];
    for (let i = 0; i < incoming.length; i++) {
      const inc = incoming[i];
      inc.mangaId = mangaId;
      const prev = byUrl.get(inc.url);
      if (prev !== undefined) {
        inc.id = prev.id;
        inc.isRead = prev.isRead;
        inc.isBookmarked = prev.isBookmarked;
        inc.readProgress = prev.readProgress;
        inc.lastPageRead = prev.lastPageRead;
      }
      merged.push(inc);
    }
    await this.replaceChaptersForManga(mangaId, merged);
  }

  async upsertHistory(mangaId: number, chapterId: number, lastPageRead: number, lastRead?: number): Promise<void> {
    const s = this.requireStore();
    const readTime = lastRead !== undefined && lastRead > 0 ? lastRead : Date.now();
    await s.executeSql(
      `INSERT INTO history (manga_id, chapter_id, last_read, last_page_read)
       VALUES (?, ?, ?, ?)
       ON CONFLICT(manga_id, chapter_id) DO UPDATE SET
         last_read = excluded.last_read,
         last_page_read = excluded.last_page_read`,
      [mangaId, chapterId, readTime, lastPageRead]
    );
  }

  async getSavedSearches(sourceId: number): Promise<SavedSearch[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT * FROM saved_search WHERE source_id = ? ORDER BY created_at DESC',
      [sourceId]
    );
    const list: SavedSearch[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(createSavedSearch(
          rs.getLong(rs.getColumnIndex('id')),
          rs.getLong(rs.getColumnIndex('source_id')),
          rs.getString(rs.getColumnIndex('name')),
          rs.getString(rs.getColumnIndex('query')),
          rs.getLong(rs.getColumnIndex('created_at'))
        ));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async insertSavedSearch(sourceId: number, name: string, query: string): Promise<number> {
    const s = this.requireStore();
    const now = Date.now();
    await s.executeSql(
      'INSERT INTO saved_search (source_id, name, query, created_at) VALUES (?, ?, ?, ?)',
      [sourceId, name, query, now]
    );
    return await this.getLastInsertId();
  }

  async deleteSavedSearch(id: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM saved_search WHERE id = ?', [id]);
  }

  async countUnreadChapters(mangaId: number): Promise<number> {
    const s = this.requireStore();
    const rs = await s.querySql(
      'SELECT COUNT(*) AS cnt FROM chapter WHERE manga_id = ? AND is_read = 0',
      [mangaId]
    );
    let count = 0;
    if (rs.goToFirstRow()) {
      count = rs.getLong(rs.getColumnIndex('cnt'));
    }
    rs.close();
    return count;
  }

  async getAllChaptersRaw(): Promise<Chapter[]> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT * FROM chapter ORDER BY manga_id ASC, source_order ASC');
    const list: Chapter[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToChapter(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getAllHistoryRaw(): Promise<BackupHistoryRecord[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      `SELECT h.last_read, h.last_page_read, m.source_id, m.url AS manga_url, c.url AS chapter_url
       FROM history h
       INNER JOIN manga m ON m.id = h.manga_id
       INNER JOIN chapter c ON c.id = h.chapter_id`
    );
    const list: BackupHistoryRecord[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push({
          mangaSourceId: rs.getLong(rs.getColumnIndex('source_id')),
          mangaUrl: rs.getString(rs.getColumnIndex('manga_url')),
          chapterUrl: rs.getString(rs.getColumnIndex('chapter_url')),
          lastRead: rs.getLong(rs.getColumnIndex('last_read')),
          lastPageRead: rs.getLong(rs.getColumnIndex('last_page_read'))
        });
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getMangaCategoryLinksRaw(): Promise<BackupMangaCategoryRecord[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      `SELECT m.source_id, m.url AS manga_url, c.name AS category_name
       FROM manga_library_category mlc
       INNER JOIN manga m ON m.id = mlc.manga_id
       INNER JOIN library_category c ON c.id = mlc.category_id`
    );
    const list: BackupMangaCategoryRecord[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push({
          mangaSourceId: rs.getLong(rs.getColumnIndex('source_id')),
          mangaUrl: rs.getString(rs.getColumnIndex('manga_url')),
          categoryName: rs.getString(rs.getColumnIndex('category_name'))
        });
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getAllSavedSearches(): Promise<SavedSearch[]> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT * FROM saved_search ORDER BY created_at DESC');
    const list: SavedSearch[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(createSavedSearch(
          rs.getLong(rs.getColumnIndex('id')),
          rs.getLong(rs.getColumnIndex('source_id')),
          rs.getString(rs.getColumnIndex('name')),
          rs.getString(rs.getColumnIndex('query')),
          rs.getLong(rs.getColumnIndex('created_at'))
        ));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getChapterDownloadLinksRaw(): Promise<BackupChapterDownloadRecord[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      `SELECT cd.page_count, cd.downloaded_at, m.source_id, m.url AS manga_url, c.url AS chapter_url
       FROM chapter_download cd
       INNER JOIN manga m ON m.id = cd.manga_id
       INNER JOIN chapter c ON c.id = cd.chapter_id`
    );
    const list: BackupChapterDownloadRecord[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push({
          mangaSourceId: rs.getLong(rs.getColumnIndex('source_id')),
          mangaUrl: rs.getString(rs.getColumnIndex('manga_url')),
          chapterUrl: rs.getString(rs.getColumnIndex('chapter_url')),
          pageCount: rs.getLong(rs.getColumnIndex('page_count')),
          downloadedAt: rs.getLong(rs.getColumnIndex('downloaded_at'))
        });
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async clearLibraryData(): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM chapter_download');
    await s.executeSql('DELETE FROM manga_library_category');
    await s.executeSql('DELETE FROM history');
    await s.executeSql('DELETE FROM chapter');
    await s.executeSql('DELETE FROM manga');
    await s.executeSql('DELETE FROM library_category');
    await s.executeSql('DELETE FROM saved_search');
  }

  private async getMangaCount(): Promise<number> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT COUNT(*) AS cnt FROM manga');
    let count = 0;
    if (rs.goToFirstRow()) {
      count = rs.getLong(rs.getColumnIndex('cnt'));
    }
    rs.close();
    return count;
  }

  private async getLastInsertId(): Promise<number> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT last_insert_rowid() AS id');
    let id = 0;
    if (rs.goToFirstRow()) {
      id = rs.getLong(rs.getColumnIndex('id'));
    }
    rs.close();
    return id;
  }

  private requireStore(): relationalStore.RdbStore {
    if (this.store === null) {
      throw new Error('MangaDatabase not initialized');
    }
    return this.store;
  }

  private rowToManga(rs: relationalStore.ResultSet): Manga {
    const manga = createManga(
      rs.getLong(rs.getColumnIndex('id')),
      rs.getString(rs.getColumnIndex('title')),
      rs.getString(rs.getColumnIndex('author')),
      rs.getLong(rs.getColumnIndex('source_id')),
      rs.getString(rs.getColumnIndex('source_name')),
      rs.getLong(rs.getColumnIndex('unread_count')),
      rs.getString(rs.getColumnIndex('last_read_chapter')),
      rs.getString(rs.getColumnIndex('category')),
      rs.getLong(rs.getColumnIndex('last_updated')),
      rs.getString(rs.getColumnIndex('cover_url'))
    );
    manga.url = this.getStringColumn(rs, 'url');
    manga.artist = this.getStringColumn(rs, 'artist');
    manga.description = this.getStringColumn(rs, 'description');
    manga.status = this.getLongColumn(rs, 'status');
    manga.viewer = this.getLongColumn(rs, 'viewer');
    manga.thumbnailUrl = this.getStringColumn(rs, 'thumbnail_url');
    manga.genre = this.getStringColumn(rs, 'genre');
    manga.dateAdded = this.getLongColumn(rs, 'date_added');
    manga.notes = this.getStringColumn(rs, 'notes');
    if (manga.url.length === 0) {
      const legacy = extractRemoteUrl(manga.category);
      if (legacy.length > 0) {
        manga.url = legacy;
      }
    }
    captureMangaOgFields(manga);
    return manga;
  }

  async getMergedReferencesByMergeId(mergeId: number): Promise<MergedMangaReference[]> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT * FROM merged WHERE merge_id = ? ORDER BY chapter_priority ASC', [mergeId]);
    const list: MergedMangaReference[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToMergedReference(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async getMergedChaptersByMergeId(mergeId: number): Promise<Chapter[]> {
    const s = this.requireStore();
    const rs = await s.querySql(
      `SELECT c.* FROM chapter c
       INNER JOIN (
         SELECT manga_id FROM merged WHERE merge_id = ?
       ) m ON c.manga_id = m.manga_id
       ORDER BY c.source_order ASC, c.chapter_number ASC`,
      [mergeId]
    );
    const list: Chapter[] = [];
    if (rs.goToFirstRow()) {
      do {
        list.push(this.rowToChapter(rs));
      } while (rs.goToNextRow());
    }
    rs.close();
    return list;
  }

  async insertMergedReference(ref: MergedMangaReference): Promise<number> {
    const s = this.requireStore();
    await s.executeSql(
      `INSERT INTO merged (info_manga, get_chapter_updates, chapter_sort_mode, chapter_priority,
        download_chapters, merge_id, merge_url, manga_id, manga_url, manga_source)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        ref.isInfoManga ? 1 : 0,
        ref.getChapterUpdates ? 1 : 0,
        ref.chapterSortMode,
        ref.chapterPriority,
        ref.downloadChapters ? 1 : 0,
        ref.mergeId,
        ref.mergeUrl,
        ref.mangaId > 0 ? ref.mangaId : null,
        ref.mangaUrl,
        ref.mangaSourceId
      ]
    );
    return await this.getLastInsertId();
  }

  async insertMergedReferences(refs: MergedMangaReference[]): Promise<void> {
    for (let i = 0; i < refs.length; i++) {
      const id = await this.insertMergedReference(refs[i]);
      refs[i].id = id;
    }
  }

  async updateMergedSettings(update: MergeMangaSettingsUpdate): Promise<void> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT * FROM merged WHERE id = ?', [update.id]);
    if (!rs.goToFirstRow()) {
      rs.close();
      return;
    }
    const current = this.rowToMergedReference(rs);
    rs.close();
    const infoManga = update.isInfoManga !== undefined ? update.isInfoManga : current.isInfoManga;
    const getChapterUpdates = update.getChapterUpdates !== undefined ?
      update.getChapterUpdates : current.getChapterUpdates;
    const chapterPriority = update.chapterPriority !== undefined ?
      update.chapterPriority : current.chapterPriority;
    const downloadChapters = update.downloadChapters !== undefined ?
      update.downloadChapters : current.downloadChapters;
    const chapterSortMode = update.chapterSortMode !== undefined ?
      update.chapterSortMode : current.chapterSortMode;
    await s.executeSql(
      `UPDATE merged SET info_manga = ?, get_chapter_updates = ?, chapter_priority = ?,
        download_chapters = ?, chapter_sort_mode = ? WHERE id = ?`,
      [
        infoManga ? 1 : 0,
        getChapterUpdates ? 1 : 0,
        chapterPriority,
        downloadChapters ? 1 : 0,
        chapterSortMode,
        update.id
      ]
    );
  }

  async updateAllMergedSettings(updates: MergeMangaSettingsUpdate[]): Promise<void> {
    for (let i = 0; i < updates.length; i++) {
      await this.updateMergedSettings(updates[i]);
    }
  }

  async deleteMergedReferenceById(id: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM merged WHERE id = ?', [id]);
  }

  async deleteMergedReferencesByMergeId(mergeId: number): Promise<void> {
    const s = this.requireStore();
    await s.executeSql('DELETE FROM merged WHERE merge_id = ?', [mergeId]);
  }

  async getMangaIdsInAnyMerge(): Promise<number[]> {
    const s = this.requireStore();
    const rs = await s.querySql('SELECT DISTINCT manga_id FROM merged WHERE manga_id IS NOT NULL');
    const ids: number[] = [];
    if (rs.goToFirstRow()) {
      do {
        ids.push(rs.getLong(rs.getColumnIndex('manga_id')));
      } while (rs.goToNextRow());
    }
    rs.close();
    return ids;
  }

  private rowToMergedReference(rs: relationalStore.ResultSet): MergedMangaReference {
    const ref = new MergedMangaReference();
    ref.id = rs.getLong(rs.getColumnIndex('id'));
    ref.isInfoManga = rs.getLong(rs.getColumnIndex('info_manga')) === 1;
    ref.getChapterUpdates = rs.getLong(rs.getColumnIndex('get_chapter_updates')) === 1;
    ref.chapterSortMode = rs.getLong(rs.getColumnIndex('chapter_sort_mode'));
    ref.chapterPriority = rs.getLong(rs.getColumnIndex('chapter_priority'));
    ref.downloadChapters = rs.getLong(rs.getColumnIndex('download_chapters')) === 1;
    ref.mergeId = rs.getLong(rs.getColumnIndex('merge_id'));
    ref.mergeUrl = rs.getString(rs.getColumnIndex('merge_url'));
    ref.mangaId = this.getLongColumn(rs, 'manga_id');
    ref.mangaUrl = rs.getString(rs.getColumnIndex('manga_url'));
    ref.mangaSourceId = rs.getLong(rs.getColumnIndex('manga_source'));
    return ref;
  }

  private rowToChapter(rs: relationalStore.ResultSet): Chapter {
    const chapter = createChapter(
      rs.getLong(rs.getColumnIndex('id')),
      rs.getLong(rs.getColumnIndex('manga_id')),
      rs.getString(rs.getColumnIndex('name')),
      rs.getString(rs.getColumnIndex('scanlator')),
      rs.getLong(rs.getColumnIndex('date_upload')),
      rs.getDouble(rs.getColumnIndex('chapter_number')),
      rs.getLong(rs.getColumnIndex('is_read')) === 1
    );
    chapter.url = this.getStringColumn(rs, 'url');
    chapter.isBookmarked = rs.getLong(rs.getColumnIndex('is_bookmarked')) === 1;
    chapter.sourceOrder = this.getLongColumn(rs, 'source_order');
    chapter.readProgress = rs.getDouble(this.getColumnIndexSafe(rs, 'read_progress'));
    chapter.lastPageRead = this.getLongColumn(rs, 'last_page_read');
    return chapter;
  }

  private rowToChapterDownload(rs: relationalStore.ResultSet): ChapterDownload {
    return createChapterDownload(
      rs.getLong(rs.getColumnIndex('chapter_id')),
      rs.getLong(rs.getColumnIndex('manga_id')),
      rs.getLong(rs.getColumnIndex('page_count')),
      rs.getLong(rs.getColumnIndex('downloaded_at'))
    );
  }

  private rowToLibraryCategory(rs: relationalStore.ResultSet): LibraryCategory {
    return createLibraryCategory(
      rs.getLong(rs.getColumnIndex('id')),
      rs.getString(rs.getColumnIndex('name')),
      rs.getLong(rs.getColumnIndex('sort')),
      rs.getLong(rs.getColumnIndex('flags'))
    );
  }

  private rowToTrack(rs: relationalStore.ResultSet): MangaTrack {
    return {
      id: rs.getLong(rs.getColumnIndex('id')),
      mangaId: rs.getLong(rs.getColumnIndex('manga_id')),
      syncId: rs.getLong(rs.getColumnIndex('sync_id')),
      remoteId: rs.getLong(rs.getColumnIndex('remote_id')),
      libraryId: rs.getLong(rs.getColumnIndex('library_id')),
      title: rs.getString(rs.getColumnIndex('title')),
      lastChapterRead: rs.getDouble(rs.getColumnIndex('last_chapter_read')),
      totalChapters: rs.getLong(rs.getColumnIndex('total_chapters')),
      status: rs.getLong(rs.getColumnIndex('status')),
      score: rs.getDouble(rs.getColumnIndex('score')),
      remoteUrl: rs.getString(rs.getColumnIndex('remote_url')),
      startDate: rs.getLong(rs.getColumnIndex('start_date')),
      finishDate: rs.getLong(rs.getColumnIndex('finish_date')),
      isPrivate: rs.getLong(rs.getColumnIndex('private')) === 1
    };
  }

  private rowToHistory(rs: relationalStore.ResultSet): History {
    return createHistory(
      rs.getLong(rs.getColumnIndex('id')),
      rs.getLong(rs.getColumnIndex('manga_id')),
      rs.getLong(rs.getColumnIndex('chapter_id')),
      rs.getLong(rs.getColumnIndex('last_read')),
      rs.getLong(rs.getColumnIndex('last_page_read'))
    );
  }

  private getStringColumn(rs: relationalStore.ResultSet, name: string): string {
    const idx = this.getColumnIndexSafe(rs, name);
    if (idx < 0) {
      return '';
    }
    return rs.getString(idx);
  }

  private getLongColumn(rs: relationalStore.ResultSet, name: string): number {
    const idx = this.getColumnIndexSafe(rs, name);
    if (idx < 0) {
      return 0;
    }
    return rs.getLong(idx);
  }

  private getColumnIndexSafe(rs: relationalStore.ResultSet, name: string): number {
    try {
      return rs.getColumnIndex(name);
    } catch (_err) {
      return -1;
    }
  }
}
