import { common } from '@kit.AbilityKit';
import { AppConstants } from '../common/AppConstants';
import { AppPreferences, LibraryTrackFilter, LibraryViewFilter } from '../common/AppPreferences';
import { TrackIds } from '../model/TrackConstants';
import { ReaderPreferences } from '../common/ReaderPreferences';
import { DownloadPreferences } from '../common/DownloadPreferences';
import { LocalArchiveHelper } from '../source/local/LocalArchiveHelper';
import { MangaDatabase } from '../database/MangaDatabase';
import { Manga, extractRemoteUrl } from '../model/Manga';
import { Chapter, createChapter } from '../model/Chapter';
import { History } from '../model/History';
import { SavedSearch } from '../model/SavedSearch';
import { Source, SourceCategory } from '../model/Source';
import { MangaCatalogItem } from '../source/MangaCatalogItem';
import { MangaCatalogPage } from '../source/MangaCatalogItem';
import { SourceChapter } from '../source/SourceChapter';
import { GlobalSearchResult, SourceCatalogService } from './SourceCatalogService';
import { SourcePreferencesRepository } from './SourcePreferencesRepository';
import { SourceRegistry } from '../source/SourceRegistry';
import { LibraryCategory } from '../model/LibraryCategory';
import { LibraryUpdateProgress, LibraryUpdateResult, LibraryUpdateService } from '../service/LibraryUpdateService';
import { ChapterDownloadService } from '../download/ChapterDownloadService';
import { DownloadStorage } from '../download/DownloadStorage';
import { ChapterDownloadEntry } from '../model/ChapterDownload';
import { DownloadProgress } from '../download/ChapterDownloadService';
import { BackupService, BackupFileInfo } from '../backup/BackupService';
import { BackupPayload } from '../model/BackupPayload';
import { LocalSourceRepository } from './LocalSourceRepository';
import { CopyMangaFilterState } from '../source/copymanga/CopyMangaFilters';
import { CopyMangaSource } from '../source/copymanga/CopyMangaSource';
import { LocalMangaScanner } from '../source/local/LocalMangaScanner';
import { LibraryUpdateScheduler } from '../service/LibraryUpdateScheduler';
import { TrackService } from '../track/TrackService';
import { MangaTrack } from '../model/MangaTrack';
import { TrackSearchResult } from '../model/MangaTrack';

export interface HistoryEntry {
  history: History;
  manga: Manga;
  chapter: Chapter;
}

export class MangaRepository {
  private static instance: MangaRepository | null = null;
  private database: MangaDatabase = MangaDatabase.getInstance();
  private catalogService: SourceCatalogService = SourceCatalogService.getInstance();
  private sourcePrefs: SourcePreferencesRepository = SourcePreferencesRepository.getInstance();
  private initPromise: Promise<void> | null = null;

  static getInstance(): MangaRepository {
    if (MangaRepository.instance === null) {
      MangaRepository.instance = new MangaRepository();
    }
    return MangaRepository.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    this.initPromise = this.doInit(context);
    return this.initPromise;
  }

  private async doInit(context: common.Context): Promise<void> {
    await this.database.init(context);
    await this.database.ensureDefaultCategories();
    DownloadStorage.getInstance().init(context);
    await LocalSourceRepository.getInstance().init(context);
    LocalArchiveHelper.getInstance().init(`${context.filesDir}/local_cbz_cache`);
    await ReaderPreferences.getInstance().init(context);
    await DownloadPreferences.getInstance().init(context);
    await AppPreferences.getInstance().init(context);
    await TrackService.getInstance().init(context);
    await this.sourcePrefs.init(context);
    await LibraryUpdateScheduler.getInstance().applySchedule(context);
  }

  async getLibraryManga(categoryId: number = 0): Promise<Manga[]> {
    await this.ensureReady();
    const list = await this.database.getAllManga(categoryId);
    const viewFiltered = this.applyLibraryViewFilter(list);
    return await this.applyLibraryTrackFilter(viewFiltered);
  }

  private applyLibraryViewFilter(list: Manga[]): Manga[] {
    const filter = AppPreferences.getInstance().libraryViewFilter;
    if (filter === LibraryViewFilter.ALL) {
      return list;
    }
    const result: Manga[] = [];
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      if (filter === LibraryViewFilter.UNREAD && m.unreadCount > 0) {
        result.push(m);
      } else if (filter === LibraryViewFilter.READING &&
        m.lastReadChapter.length > 0 && m.unreadCount > 0) {
        result.push(m);
      } else if (filter === LibraryViewFilter.COMPLETED &&
        m.lastReadChapter.length > 0 && m.unreadCount === 0) {
        result.push(m);
      }
    }
    return result;
  }

  async setLibraryViewFilter(filter: LibraryViewFilter): Promise<void> {
    await this.ensureReady();
    await AppPreferences.getInstance().setLibraryViewFilter(filter);
  }

  getLibraryViewFilter(): LibraryViewFilter {
    return AppPreferences.getInstance().libraryViewFilter;
  }

  private async applyLibraryTrackFilter(list: Manga[]): Promise<Manga[]> {
    const filter = AppPreferences.getInstance().libraryTrackFilter;
    if (filter === LibraryTrackFilter.ALL) {
      return list;
    }
    let syncId = 0;
    if (filter === LibraryTrackFilter.MAL) {
      syncId = TrackIds.MYANIMELIST;
    } else if (filter === LibraryTrackFilter.ANILIST) {
      syncId = TrackIds.ANILIST;
    }
    const trackedIds = await this.database.getTrackedMangaIds(syncId);
    const tracked: Record<number, boolean> = {};
    for (let i = 0; i < trackedIds.length; i++) {
      tracked[trackedIds[i]] = true;
    }
    const result: Manga[] = [];
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      const isTracked = tracked[m.id] === true;
      if (filter === LibraryTrackFilter.TRACKED && isTracked) {
        result.push(m);
      } else if (filter === LibraryTrackFilter.UNTRACKED && !isTracked) {
        result.push(m);
      } else if ((filter === LibraryTrackFilter.MAL || filter === LibraryTrackFilter.ANILIST) && isTracked) {
        result.push(m);
      }
    }
    return result;
  }

  async setLibraryTrackFilter(filter: LibraryTrackFilter): Promise<void> {
    await this.ensureReady();
    await AppPreferences.getInstance().setLibraryTrackFilter(filter);
  }

  getLibraryTrackFilter(): LibraryTrackFilter {
    return AppPreferences.getInstance().libraryTrackFilter;
  }

  async getContinueReadingEntry(): Promise<HistoryEntry | null> {
    const entries = await this.getHistoryEntries();
    if (entries.length === 0) {
      return null;
    }
    return entries[0];
  }

  async setHideNsfw(hide: boolean): Promise<void> {
    await this.ensureReady();
    await AppPreferences.getInstance().setHideNsfw(hide);
  }

  getHideNsfw(): boolean {
    return AppPreferences.getInstance().hideNsfw;
  }

  async toggleLatestFeedSource(sourceId: number): Promise<void> {
    await this.ensureReady();
    const ids = this.getLatestEligibleSourceIds();
    await AppPreferences.getInstance().toggleLatestSource(sourceId, ids);
  }

  getLatestEligibleSourceIds(): number[] {
    const sources = this.getSources();
    const ids: number[] = [];
    const hideNsfw = AppPreferences.getInstance().hideNsfw;
    for (let i = 0; i < sources.length; i++) {
      const s = sources[i];
      if (!s.isEnabled || !s.supportsLatest) {
        continue;
      }
      if (hideNsfw && s.isNsfw) {
        continue;
      }
      if (this.catalogService.getUnavailableMessage(s.id) !== null) {
        continue;
      }
      ids.push(s.id);
    }
    return ids;
  }

  async getLibraryCategories(): Promise<LibraryCategory[]> {
    await this.ensureReady();
    return await this.database.getLibraryCategories();
  }

  async addLibraryCategory(name: string): Promise<number> {
    await this.ensureReady();
    return await this.database.insertLibraryCategory(name);
  }

  async deleteLibraryCategory(categoryId: number): Promise<void> {
    await this.ensureReady();
    await this.database.deleteLibraryCategory(categoryId);
  }

  async getCategoriesForManga(mangaId: number): Promise<LibraryCategory[]> {
    await this.ensureReady();
    return await this.database.getCategoriesForManga(mangaId);
  }

  async getCategoryIdsForManga(mangaId: number): Promise<number[]> {
    await this.ensureReady();
    return await this.database.getCategoryIdsForManga(mangaId);
  }

  async setMangaCategories(mangaId: number, categoryIds: number[]): Promise<void> {
    await this.ensureReady();
    await this.database.setMangaCategories(mangaId, categoryIds);
  }

  async toggleMangaCategory(mangaId: number, categoryId: number): Promise<boolean> {
    await this.ensureReady();
    return await this.database.toggleMangaCategory(mangaId, categoryId);
  }

  async checkLibraryUpdates(
    onProgress?: (progress: LibraryUpdateProgress) => void
  ): Promise<LibraryUpdateResult> {
    await this.ensureReady();
    return await LibraryUpdateService.getInstance().checkLibraryUpdates(onProgress);
  }

  async getMangaById(id: number): Promise<Manga | null> {
    await this.ensureReady();
    return await this.database.getMangaById(id);
  }

  async findMangaBySourceUrl(sourceId: number, url: string): Promise<Manga | null> {
    await this.ensureReady();
    return await this.database.findMangaBySourceUrl(sourceId, url);
  }

  async getChaptersForManga(mangaId: number): Promise<Chapter[]> {
    await this.ensureReady();
    return await this.database.getChaptersByMangaId(mangaId);
  }

  async getChapterById(id: number): Promise<Chapter | null> {
    await this.ensureReady();
    return await this.database.getChapterById(id);
  }

  async getRecentUpdates(): Promise<Manga[]> {
    await this.ensureReady();
    return await this.database.getMangaWithUnread();
  }

  async getHistoryEntries(): Promise<HistoryEntry[]> {
    await this.ensureReady();
    const records = await this.database.getRecentHistory(AppConstants.HISTORY_LIMIT);
    const entries: HistoryEntry[] = [];
    for (let i = 0; i < records.length; i++) {
      const record = records[i];
      const manga = await this.database.getMangaById(record.mangaId);
      const chapter = await this.database.getChapterById(record.chapterId);
      if (manga !== null && chapter !== null) {
        entries.push({ history: record, manga: manga, chapter: chapter });
      }
    }
    return entries;
  }

  async getContinueChapter(mangaId: number): Promise<Chapter | null> {
    await this.ensureReady();
    const lastHistory = await this.database.getLastHistoryForManga(mangaId);
    if (lastHistory !== null) {
      const chapter = await this.database.getChapterById(lastHistory.chapterId);
      if (chapter !== null) {
        return chapter;
      }
    }
    const chapters = await this.database.getChaptersByMangaId(mangaId);
    for (let i = 0; i < chapters.length; i++) {
      if (!chapters[i].isRead) {
        return chapters[i];
      }
    }
    if (chapters.length > 0) {
      return chapters[chapters.length - 1];
    }
    return null;
  }

  async addToLibrary(manga: Manga): Promise<number> {
    await this.ensureReady();
    manga.isFavorite = true;
    manga.lastUpdated = Date.now();
    if (manga.dateAdded === 0) {
      manga.dateAdded = manga.lastUpdated;
    }
    return await this.database.insertManga(manga);
  }

  async updateManga(manga: Manga): Promise<void> {
    await this.ensureReady();
    await this.database.updateManga(manga);
  }

  async removeFromLibrary(id: number): Promise<void> {
    await this.ensureReady();
    await this.database.deleteManga(id);
  }

  async addCatalogItemToLibrary(item: MangaCatalogItem): Promise<number> {
    const existing = await this.findMangaBySourceUrl(item.sourceId, item.url);
    if (existing !== null) {
      return existing.id;
    }
    const manga = new Manga();
    manga.title = item.title;
    manga.author = item.author;
    manga.coverUrl = item.coverUrl;
    manga.thumbnailUrl = item.coverUrl;
    manga.url = item.url;
    manga.description = item.description;
    manga.sourceId = item.sourceId;
    manga.sourceName = item.sourceName;
    manga.category = '';
    manga.isFavorite = true;
    manga.lastUpdated = Date.now();
    manga.dateAdded = manga.lastUpdated;
    return await this.addToLibrary(manga);
  }

  async ensureMangaInLibraryFromCatalog(item: MangaCatalogItem): Promise<Manga> {
    const existing = await this.findMangaBySourceUrl(item.sourceId, item.url);
    if (existing !== null) {
      return existing;
    }
    const id = await this.addCatalogItemToLibrary(item);
    const manga = await this.getMangaById(id);
    if (manga === null) {
      throw new Error('Failed to add manga to library');
    }
    return manga;
  }

  async refreshMangaDetails(mangaId: number): Promise<Manga> {
    const manga = await this.getMangaById(mangaId);
    if (manga === null) {
      throw new Error('漫画不存在');
    }
    const comicUrl = this.resolveComicUrl(manga);
    if (comicUrl.length === 0) {
      throw new Error('缺少图源 URL，无法刷新');
    }
    const details = await this.catalogService.fetchDetails(manga.sourceId, comicUrl);
    manga.title = details.title;
    manga.author = details.author;
    manga.coverUrl = details.coverUrl;
    manga.thumbnailUrl = details.coverUrl;
    manga.description = details.description;
    manga.url = details.url;
    manga.lastUpdated = Date.now();
    await this.database.updateManga(manga);
    return manga;
  }

  async syncChaptersFromSource(mangaId: number, force: boolean = false): Promise<Chapter[]> {
    const manga = await this.getMangaById(mangaId);
    if (manga === null) {
      throw new Error('漫画不存在');
    }
    const existing = await this.database.getChaptersByMangaId(mangaId);
    if (!force && existing.length > 0) {
      return existing;
    }
    const comicUrl = this.resolveComicUrl(manga);
    if (comicUrl.length === 0) {
      throw new Error('缺少图源 URL，无法拉取章节');
    }
    const sourceChapters = await this.catalogService.fetchChapterList(manga.sourceId, comicUrl);
    const chapters = this.sourceChaptersToLocal(mangaId, sourceChapters);
    await this.database.mergeChaptersFromSource(mangaId, chapters);
    manga.unreadCount = await this.database.countUnreadChapters(mangaId);
    manga.lastUpdated = Date.now();
    await this.database.updateManga(manga);
    return await this.database.getChaptersByMangaId(mangaId);
  }

  async fetchPageList(sourceId: number, chapterUrl: string): Promise<string[]> {
    await this.ensureReady();
    return await this.catalogService.fetchPageList(sourceId, chapterUrl);
  }

  async getReaderPageUrls(mangaId: number, chapterId: number, sourceId: number, chapterUrl: string): Promise<string[]> {
    await this.ensureReady();
    const local = await ChapterDownloadService.getInstance().getLocalPageUris(mangaId, chapterId);
    if (local.length > 0) {
      return local;
    }
    return await this.fetchPageList(sourceId, chapterUrl);
  }

  async isChapterDownloaded(chapterId: number): Promise<boolean> {
    await this.ensureReady();
    return await ChapterDownloadService.getInstance().isChapterDownloaded(chapterId);
  }

  async downloadChapter(
    mangaId: number,
    chapterId: number,
    onProgress?: (progress: DownloadProgress) => void
  ): Promise<void> {
    await this.ensureReady();
    await ChapterDownloadService.getInstance().downloadChapter(mangaId, chapterId, onProgress);
  }

  async deleteChapterDownload(chapterId: number): Promise<void> {
    await this.ensureReady();
    await ChapterDownloadService.getInstance().deleteChapterDownload(chapterId);
  }

  async getDownloadEntries(): Promise<ChapterDownloadEntry[]> {
    await this.ensureReady();
    return await ChapterDownloadService.getInstance().getDownloadEntries();
  }

  async getTotalDownloadSizeBytes(): Promise<number> {
    await this.ensureReady();
    return await ChapterDownloadService.getInstance().getTotalDownloadSizeBytes();
  }

  async deleteAllDownloads(): Promise<number> {
    await this.ensureReady();
    return await ChapterDownloadService.getInstance().deleteAllDownloads();
  }

  getWifiOnlyDownloads(): boolean {
    return DownloadPreferences.getInstance().wifiOnlyDownloads;
  }

  async setWifiOnlyDownloads(value: boolean): Promise<void> {
    await this.ensureReady();
    await DownloadPreferences.getInstance().setWifiOnlyDownloads(value);
  }

  clearCbzExtractCache(): void {
    LocalArchiveHelper.getInstance().clearCache();
  }

  async createBackupSnapshot(): Promise<BackupPayload> {
    await this.ensureReady();
    return await BackupService.getInstance().createSnapshot();
  }

  async restoreBackupSnapshot(payload: BackupPayload): Promise<void> {
    await this.ensureReady();
    await BackupService.getInstance().restoreSnapshot(payload);
  }

  async exportBackupToFile(context: common.UIAbilityContext): Promise<string> {
    await this.ensureReady();
    return await BackupService.getInstance().exportToUserFile(context);
  }

  async importBackupFromFile(context: common.UIAbilityContext): Promise<number> {
    await this.ensureReady();
    return await BackupService.getInstance().importFromUserFile(context);
  }

  async writeAutoBackup(context: common.Context): Promise<void> {
    await this.ensureReady();
    await BackupService.getInstance().writeAutoBackup(context);
  }

  async restoreAutoBackup(context: common.Context): Promise<boolean> {
    await this.ensureReady();
    return await BackupService.getInstance().restoreAutoBackup(context);
  }

  async getAutoBackupInfo(context: common.Context): Promise<BackupFileInfo | null> {
    await this.ensureReady();
    return await BackupService.getInstance().getAutoBackupInfo(context);
  }

  getLocalSourceRepository(): LocalSourceRepository {
    return LocalSourceRepository.getInstance();
  }

  invalidateLocalScan(): void {
    LocalMangaScanner.invalidate();
  }

  async recordReadingProgress(
    mangaId: number,
    chapterId: number,
    lastPageIndex: number,
    totalPages: number,
    markRead: boolean
  ): Promise<void> {
    await this.ensureReady();
    const chapter = await this.database.getChapterById(chapterId);
    const manga = await this.database.getMangaById(mangaId);
    if (chapter === null || manga === null) {
      return;
    }
    chapter.lastPageRead = lastPageIndex;
    if (totalPages > 0) {
      chapter.readProgress = (lastPageIndex + 1) / totalPages;
    }
    if (markRead) {
      chapter.isRead = true;
    }
    await this.database.updateChapter(chapter);
    await this.database.upsertHistory(mangaId, chapterId, lastPageIndex);
    manga.lastReadChapter = chapter.name;
    manga.lastUpdated = Date.now();
    manga.unreadCount = await this.database.countUnreadChapters(mangaId);
    await this.database.updateManga(manga);
    if (markRead && chapter.chapterNumber > 0) {
      await TrackService.getInstance().syncAfterChapterRead(mangaId, chapter.chapterNumber);
    }
  }

  async getTracksForManga(mangaId: number): Promise<MangaTrack[]> {
    await this.ensureReady();
    return await TrackService.getInstance().getTracksForManga(mangaId);
  }

  async searchTrack(syncId: number, query: string): Promise<TrackSearchResult[]> {
    await this.ensureReady();
    return await TrackService.getInstance().search(syncId, query);
  }

  async bindTrack(mangaId: number, mangaTitle: string, result: TrackSearchResult): Promise<void> {
    await this.ensureReady();
    const chapters = await this.database.getChaptersByMangaId(mangaId);
    let hasRead = false;
    for (let i = 0; i < chapters.length; i++) {
      if (chapters[i].isRead) {
        hasRead = true;
        break;
      }
    }
    await TrackService.getInstance().bindManga(mangaId, mangaTitle, result, hasRead);
  }

  async removeTrack(mangaId: number, syncId: number): Promise<void> {
    await this.ensureReady();
    await TrackService.getInstance().removeTrack(mangaId, syncId);
  }

  async setAutoUpdateEnabled(enabled: boolean, context?: common.Context): Promise<void> {
    await this.ensureReady();
    await AppPreferences.getInstance().setAutoUpdateEnabled(enabled);
    if (context !== undefined) {
      await LibraryUpdateScheduler.getInstance().applySchedule(context);
    }
  }

  getAutoUpdateEnabled(): boolean {
    return AppPreferences.getInstance().autoUpdateEnabled;
  }

  async setAutoUpdateIntervalHours(hours: number, context?: common.Context): Promise<void> {
    await this.ensureReady();
    await AppPreferences.getInstance().setAutoUpdateIntervalHours(hours);
    if (context !== undefined) {
      await LibraryUpdateScheduler.getInstance().applySchedule(context);
    }
  }

  getAutoUpdateIntervalHours(): number {
    return AppPreferences.getInstance().autoUpdateIntervalHours;
  }

  getSources(): Source[] {
    return SourceRegistry.getInstance().getAllDescriptors();
  }

  async getSourcesForBrowse(category: SourceCategory | 'all' = 'all'): Promise<Source[]> {
    await this.ensureReady();
    let merged = this.sourcePrefs.applyToSources(this.getSources());
    if (AppPreferences.getInstance().hideNsfw) {
      merged = merged.filter((s: Source) => !s.isNsfw);
    }
    if (category === 'all') {
      return merged;
    }
    return merged.filter((s: Source) => s.browseCategory === category);
  }

  async setSourceEnabled(sourceId: number, enabled: boolean): Promise<void> {
    await this.ensureReady();
    await this.sourcePrefs.setEnabled(sourceId, enabled);
  }

  async setSourcePinned(sourceId: number, pinned: boolean): Promise<void> {
    await this.ensureReady();
    await this.sourcePrefs.setPinned(sourceId, pinned);
  }

  async setAllSourcesEnabled(enabled: boolean): Promise<void> {
    await this.ensureReady();
    const ids = this.getSources().map((s: Source) => s.id);
    await this.sourcePrefs.setAllEnabled(ids, enabled);
  }

  async getEnabledSourceIdsForSearch(): Promise<number[]> {
    await this.ensureReady();
    const sources = await this.getSourcesForBrowse('all');
    return this.sourcePrefs.getEnabledSourceIds(sources);
  }

  getAutoDetectWebtoon(): boolean {
    return AppPreferences.getInstance().autoDetectWebtoon;
  }

  async setAutoDetectWebtoon(value: boolean): Promise<void> {
    await this.ensureReady();
    await AppPreferences.getInstance().setAutoDetectWebtoon(value);
  }

  async globalSearch(query: string, page: number = 1): Promise<GlobalSearchResult[]> {
    await this.ensureReady();
    const ids = await this.getEnabledSourceIdsForSearch();
    return await this.catalogService.globalSearch(ids, query, page);
  }

  async getSavedSearches(sourceId: number): Promise<SavedSearch[]> {
    await this.ensureReady();
    return await this.database.getSavedSearches(sourceId);
  }

  async saveSearch(sourceId: number, name: string, query: string): Promise<number> {
    await this.ensureReady();
    return await this.database.insertSavedSearch(sourceId, name, query);
  }

  async deleteSavedSearch(id: number): Promise<void> {
    await this.ensureReady();
    await this.database.deleteSavedSearch(id);
  }

  getSourceRegistry(): SourceRegistry {
    return SourceRegistry.getInstance();
  }

  async browsePopular(sourceId: number, page: number): Promise<MangaCatalogPage> {
    return await this.catalogService.fetchPopular(sourceId, page);
  }

  async browseLatest(sourceId: number, page: number): Promise<MangaCatalogPage> {
    return await this.catalogService.fetchLatest(sourceId, page);
  }

  async browseSearch(
    sourceId: number,
    query: string,
    page: number,
    copyMangaFilters?: CopyMangaFilterState
  ): Promise<MangaCatalogPage> {
    return await this.catalogService.search(sourceId, query, page, copyMangaFilters);
  }

  supportsCopyMangaFilters(sourceId: number): boolean {
    return this.catalogService.supportsCopyMangaFilters(sourceId);
  }

  getCopyMangaSource(sourceId: number): CopyMangaSource | null {
    return this.catalogService.getCopyMangaSource(sourceId);
  }

  async fetchCatalogDetails(sourceId: number, comicUrl: string): Promise<MangaCatalogItem> {
    return await this.catalogService.fetchDetails(sourceId, comicUrl);
  }

  getSourceUnavailableMessage(sourceId: number): string | null {
    return this.catalogService.getUnavailableMessage(sourceId);
  }

  resolveComicUrl(manga: Manga): string {
    if (manga.url.length > 0) {
      return manga.url;
    }
    return extractRemoteUrl(manga.category);
  }

  private sourceChaptersToLocal(mangaId: number, sourceChapters: SourceChapter[]): Chapter[] {
    const chapters: Chapter[] = [];
    for (let i = 0; i < sourceChapters.length; i++) {
      const sc = sourceChapters[i];
      chapters.push(createChapter(
        0,
        mangaId,
        sc.name,
        sc.scanlator,
        sc.dateUpload,
        sc.chapterNumber,
        false,
        sc.url,
        sc.sourceOrder
      ));
    }
    return chapters;
  }

  private async ensureReady(): Promise<void> {
    if (this.initPromise === null) {
      throw new Error('MangaRepository not initialized — call init() from EntryAbility first');
    }
    await this.initPromise;
  }
}
