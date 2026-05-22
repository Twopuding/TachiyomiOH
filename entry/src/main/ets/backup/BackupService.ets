import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';
import { fileIo, fileUri } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { MangaDatabase } from '../database/MangaDatabase';
import { Manga, extractRemoteUrl } from '../model/Manga';
import { Chapter, createChapter } from '../model/Chapter';
import {
  BACKUP_FORMAT_ID,
  BACKUP_FORMAT_VERSION,
  BackupPayload,
  BackupCategoryRecord,
  BackupChapterRecord,
  BackupChapterDownloadRecord,
  BackupHistoryRecord,
  BackupMangaCategoryRecord,
  BackupMangaRecord,
  BackupSavedSearchRecord,
  BackupSourcePrefs,
  createEmptyBackupPayload
} from '../model/BackupPayload';
import { LibraryCategory } from '../model/LibraryCategory';
import { SavedSearch } from '../model/SavedSearch';
import { SourcePreferencesRepository } from '../repository/SourcePreferencesRepository';
import { createChapterDownload } from '../model/ChapterDownload';

const DOMAIN = 0x0000;
const TAG = 'BackupService';
const AUTO_BACKUP_FILE = 'backup/latest.tachibk';

export interface BackupFileInfo {
  path: string;
  sizeBytes: number;
  modifiedAt: number;
}

export class BackupService {
  private static instance: BackupService | null = null;
  private readonly database: MangaDatabase = MangaDatabase.getInstance();
  private readonly sourcePrefs: SourcePreferencesRepository = SourcePreferencesRepository.getInstance();

  static getInstance(): BackupService {
    if (BackupService.instance === null) {
      BackupService.instance = new BackupService();
    }
    return BackupService.instance;
  }

  static mangaKey(sourceId: number, url: string): string {
    return `${sourceId}|${url}`;
  }

  async createSnapshot(): Promise<BackupPayload> {
    const payload = createEmptyBackupPayload();
    payload.exportedAt = Date.now();

    const categories = await this.database.getLibraryCategories();
    for (let i = 0; i < categories.length; i++) {
      const c = categories[i];
      payload.categories.push({ name: c.name, sort: c.sort, flags: c.flags });
    }

    const mangas = await this.database.getAllManga(0);
    const categoryNameById: Map<number, string> = new Map();
    for (let i = 0; i < categories.length; i++) {
      categoryNameById.set(categories[i].id, categories[i].name);
    }

    for (let i = 0; i < mangas.length; i++) {
      const m = mangas[i];
      const comicUrl = this.resolveMangaUrl(m);
      const mangaCats = await this.database.getCategoriesForManga(m.id);
      const names: string[] = [];
      for (let j = 0; j < mangaCats.length; j++) {
        names.push(mangaCats[j].name);
      }
      payload.mangas.push({
        title: m.title,
        author: m.author,
        coverUrl: m.coverUrl,
        url: comicUrl,
        description: m.description,
        status: m.status,
        viewer: m.viewer,
        thumbnailUrl: m.thumbnailUrl,
        genre: m.genre,
        dateAdded: m.dateAdded,
        sourceId: m.sourceId,
        sourceName: m.sourceName,
        unreadCount: m.unreadCount,
        lastReadChapter: m.lastReadChapter,
        isFavorite: m.isFavorite,
        lastUpdated: m.lastUpdated,
        categoryNames: names
      });
    }

    const chapters = await this.database.getAllChaptersRaw();
    for (let i = 0; i < chapters.length; i++) {
      const ch = chapters[i];
      const manga = await this.database.getMangaById(ch.mangaId);
      if (manga === null) {
        continue;
      }
      const mangaUrl = this.resolveMangaUrl(manga);
      payload.chapters.push({
        mangaSourceId: manga.sourceId,
        mangaUrl: mangaUrl,
        name: ch.name,
        url: ch.url,
        scanlator: ch.scanlator,
        dateUpload: ch.dateUpload,
        chapterNumber: ch.chapterNumber,
        isRead: ch.isRead,
        isBookmarked: ch.isBookmarked,
        sourceOrder: ch.sourceOrder,
        readProgress: ch.readProgress,
        lastPageRead: ch.lastPageRead
      });
    }

    const historyRows = await this.database.getAllHistoryRaw();
    for (let i = 0; i < historyRows.length; i++) {
      const row = historyRows[i];
      payload.history.push({
        mangaSourceId: row.mangaSourceId,
        mangaUrl: row.mangaUrl,
        chapterUrl: row.chapterUrl,
        lastRead: row.lastRead,
        lastPageRead: row.lastPageRead
      });
    }

    const links = await this.database.getMangaCategoryLinksRaw();
    for (let i = 0; i < links.length; i++) {
      payload.mangaCategories.push(links[i]);
    }

    const searches = await this.database.getAllSavedSearches();
    for (let i = 0; i < searches.length; i++) {
      const s = searches[i];
      payload.savedSearches.push({
        sourceId: s.sourceId,
        name: s.name,
        query: s.query,
        createdAt: s.createdAt
      });
    }

    const downloads = await this.database.getChapterDownloadLinksRaw();
    for (let i = 0; i < downloads.length; i++) {
      payload.chapterDownloads.push(downloads[i]);
    }

    payload.sourcePrefs = await this.sourcePrefs.exportSnapshot();
    return payload;
  }

  async restoreSnapshot(payload: BackupPayload): Promise<void> {
    if (payload.format !== BACKUP_FORMAT_ID) {
      throw new Error('不支持的备份格式');
    }
    if (payload.version > BACKUP_FORMAT_VERSION) {
      throw new Error('备份版本过高，请升级应用');
    }

    await this.database.clearLibraryData();
    await this.sourcePrefs.importSnapshot(payload.sourcePrefs);

    const categoryIdByName: Map<string, number> = new Map();
    for (let i = 0; i < payload.categories.length; i++) {
      const c: BackupCategoryRecord = payload.categories[i];
      const cat = new LibraryCategory();
      cat.name = c.name;
      cat.sort = c.sort;
      cat.flags = c.flags;
      const id = await this.database.insertLibraryCategoryRecord(cat);
      categoryIdByName.set(c.name, id);
    }
    if (payload.categories.length === 0) {
      await this.database.ensureDefaultCategories();
    }

    const mangaIdByKey: Map<string, number> = new Map();
    for (let i = 0; i < payload.mangas.length; i++) {
      const rec: BackupMangaRecord = payload.mangas[i];
      const manga = new Manga();
      manga.title = rec.title;
      manga.author = rec.author;
      manga.coverUrl = rec.coverUrl;
      manga.url = rec.url;
      manga.description = rec.description;
      manga.status = rec.status;
      manga.viewer = rec.viewer;
      manga.thumbnailUrl = rec.thumbnailUrl;
      manga.genre = rec.genre;
      manga.dateAdded = rec.dateAdded;
      manga.sourceId = rec.sourceId;
      manga.sourceName = rec.sourceName;
      manga.unreadCount = rec.unreadCount;
      manga.lastReadChapter = rec.lastReadChapter;
      manga.isFavorite = rec.isFavorite;
      manga.lastUpdated = rec.lastUpdated;
      manga.category = '';
      const id = await this.database.insertManga(manga);
      const key = BackupService.mangaKey(rec.sourceId, rec.url);
      mangaIdByKey.set(key, id);
      for (let j = 0; j < rec.categoryNames.length; j++) {
        const catId = categoryIdByName.get(rec.categoryNames[j]);
        if (catId !== undefined) {
          await this.database.linkMangaToCategory(id, catId);
        }
      }
    }

    const chapterIdByKey: Map<string, number> = new Map();
    for (let i = 0; i < payload.chapters.length; i++) {
      const rec: BackupChapterRecord = payload.chapters[i];
      const mangaKey = BackupService.mangaKey(rec.mangaSourceId, rec.mangaUrl);
      const mangaId = mangaIdByKey.get(mangaKey);
      if (mangaId === undefined) {
        continue;
      }
      const chapter = createChapter(
        0,
        mangaId,
        rec.name,
        rec.scanlator,
        rec.dateUpload,
        rec.chapterNumber,
        rec.isRead,
        rec.url,
        rec.sourceOrder
      );
      chapter.isBookmarked = rec.isBookmarked;
      chapter.readProgress = rec.readProgress;
      chapter.lastPageRead = rec.lastPageRead;
      const chapterId = await this.database.insertChapter(chapter);
      const chapterKey = `${mangaKey}|${rec.url}`;
      chapterIdByKey.set(chapterKey, chapterId);
    }

    for (let i = 0; i < payload.history.length; i++) {
      const rec: BackupHistoryRecord = payload.history[i];
      const mangaKey = BackupService.mangaKey(rec.mangaSourceId, rec.mangaUrl);
      const chapterKey = `${mangaKey}|${rec.chapterUrl}`;
      const mangaId = mangaIdByKey.get(mangaKey);
      const chapterId = chapterIdByKey.get(chapterKey);
      if (mangaId !== undefined && chapterId !== undefined) {
        await this.database.upsertHistory(mangaId, chapterId, rec.lastPageRead, rec.lastRead);
      }
    }

    for (let i = 0; i < payload.savedSearches.length; i++) {
      const rec: BackupSavedSearchRecord = payload.savedSearches[i];
      await this.database.insertSavedSearch(rec.sourceId, rec.name, rec.query);
    }

    for (let i = 0; i < payload.chapterDownloads.length; i++) {
      const rec: BackupChapterDownloadRecord = payload.chapterDownloads[i];
      const mangaKey = BackupService.mangaKey(rec.mangaSourceId, rec.mangaUrl);
      const chapterKey = `${mangaKey}|${rec.chapterUrl}`;
      const mangaId = mangaIdByKey.get(mangaKey);
      const chapterId = chapterIdByKey.get(chapterKey);
      if (mangaId !== undefined && chapterId !== undefined) {
        await this.database.upsertChapterDownload(
          createChapterDownload(chapterId, mangaId, rec.pageCount, rec.downloadedAt)
        );
      }
    }
  }

  serialize(payload: BackupPayload): string {
    return JSON.stringify(payload);
  }

  parse(json: string): BackupPayload {
    const parsed = JSON.parse(json) as BackupPayload;
    if (!parsed.format || !parsed.mangas) {
      throw new Error('无效的备份文件');
    }
    return parsed;
  }

  getAutoBackupPath(context: common.Context): string {
    return `${context.filesDir}/${AUTO_BACKUP_FILE}`;
  }

  async writeAutoBackup(context: common.Context): Promise<void> {
    const payload = await this.createSnapshot();
    const path = this.getAutoBackupPath(context);
    const parent = path.substring(0, path.lastIndexOf('/'));
    try {
      fileIo.mkdirSync(parent, true);
    } catch (_err) {
      // Ignore
    }
    this.writeTextFile(path, this.serialize(payload));
    hilog.info(DOMAIN, TAG, 'Auto backup written');
  }

  async restoreAutoBackup(context: common.Context): Promise<boolean> {
    const path = this.getAutoBackupPath(context);
    try {
      const json = this.readTextFile(path);
      const payload = this.parse(json);
      await this.restoreSnapshot(payload);
      hilog.info(DOMAIN, TAG, 'Auto backup restored');
      return true;
    } catch (_err) {
      return false;
    }
  }

  async getAutoBackupInfo(context: common.Context): Promise<BackupFileInfo | null> {
    const path = this.getAutoBackupPath(context);
    try {
      const stat = fileIo.statSync(path);
      return { path: path, sizeBytes: stat.size, modifiedAt: stat.mtime };
    } catch (_err) {
      return null;
    }
  }

  async exportToUserFile(context: common.UIAbilityContext): Promise<string> {
    const payload = await this.createSnapshot();
    const json = this.serialize(payload);
    const stamp = new Date().toISOString().replace(/[:.]/g, '-').substring(0, 19);
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [`tachiyomi_oh_${stamp}.tachibk`];
    options.fileSuffixChoices = ['TachiyomiOH Backup|.tachibk'];
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.save(options);
    if (uris.length === 0) {
      throw new Error('未选择保存位置');
    }
    const destPath = this.resolveWritablePath(uris[0], options.newFileNames[0]);
    this.writeTextFile(destPath, json);
    return destPath;
  }

  async importFromUserFile(context: common.UIAbilityContext): Promise<number> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.select(options);
    if (uris.length === 0) {
      throw new Error('未选择文件');
    }
    const json = this.readTextFileFromUri(uris[0]);
    const payload = this.parse(json);
    await this.restoreSnapshot(payload);
    return payload.mangas.length;
  }

  private resolveWritablePath(uri: string, fileName: string): string {
    if (uri.endsWith('.tachibk') || uri.endsWith('.json')) {
      return new fileUri.FileUri(uri).path;
    }
    return `${new fileUri.FileUri(uri).path}/${fileName}`;
  }

  private writeTextFile(path: string, content: string): void {
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    fileIo.writeSync(file.fd, content);
    fileIo.closeSync(file);
  }

  private readTextFile(path: string): string {
    const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    const stat = fileIo.statSync(path);
    const buffer = new ArrayBuffer(stat.size);
    fileIo.readSync(file.fd, buffer);
    fileIo.closeSync(file);
    const bytes = new Uint8Array(buffer);
    let text = '';
    for (let i = 0; i < bytes.length; i++) {
      text += String.fromCharCode(bytes[i]);
    }
    return text;
  }

  private readTextFileFromUri(uri: string): string {
    return this.readTextFile(new fileUri.FileUri(uri).path);
  }

  private resolveMangaUrl(manga: Manga): string {
    if (manga.url.length > 0) {
      return manga.url;
    }
    return extractRemoteUrl(manga.category);
  }
}
