import { MangaDatabase } from '../database/MangaDatabase';
import { DownloadStorage } from './DownloadStorage';
import { HttpClient } from '../network/HttpClient';
import { MangaRepository } from '../repository/MangaRepository';
import { ChapterDownload, ChapterDownloadEntry, createChapterDownload, createChapterDownloadEntry } from '../model/ChapterDownload';
import { DownloadPreferences } from '../common/DownloadPreferences';
import { NetworkHelper } from '../common/NetworkHelper';

export interface DownloadProgress {
  current: number;
  total: number;
}

export class ChapterDownloadService {
  private static instance: ChapterDownloadService | null = null;
  private readonly database: MangaDatabase = MangaDatabase.getInstance();
  private readonly storage: DownloadStorage = DownloadStorage.getInstance();
  private readonly http: HttpClient = HttpClient.getInstance();
  private readonly repository: MangaRepository = MangaRepository.getInstance();

  static getInstance(): ChapterDownloadService {
    if (ChapterDownloadService.instance === null) {
      ChapterDownloadService.instance = new ChapterDownloadService();
    }
    return ChapterDownloadService.instance;
  }

  async isChapterDownloaded(chapterId: number): Promise<boolean> {
    const record = await this.database.getChapterDownload(chapterId);
    if (record === null) {
      return false;
    }
    const paths = this.storage.listPageFiles(
      this.storage.getChapterDir(record.mangaId, record.chapterId)
    );
    return paths.length > 0;
  }

  async getLocalPageUris(mangaId: number, chapterId: number): Promise<string[]> {
    const record = await this.database.getChapterDownload(chapterId);
    if (record === null) {
      return [];
    }
    const files = this.storage.listPageFiles(this.storage.getChapterDir(mangaId, chapterId));
    return files.map((path: string) => this.storage.toFileUri(path));
  }

  async downloadChapter(
    mangaId: number,
    chapterId: number,
    onProgress?: (progress: DownloadProgress) => void
  ): Promise<void> {
    if (DownloadPreferences.getInstance().wifiOnlyDownloads && !NetworkHelper.isOnWifi()) {
      throw new Error('已开启「仅 Wi‑Fi 下载」，请连接无线网络后重试');
    }
    const manga = await this.repository.getMangaById(mangaId);
    const chapter = await this.repository.getChapterById(chapterId);
    if (manga === null || chapter === null) {
      throw new Error('漫画或章节不存在');
    }
    if (chapter.url.length === 0) {
      throw new Error('章节缺少图源 URL');
    }
    const pageUrls = await this.repository.fetchPageList(manga.sourceId, chapter.url);
    if (pageUrls.length === 0) {
      throw new Error('无法获取章节页面');
    }

    const chapterDir = this.storage.getChapterDir(mangaId, chapterId);
    this.storage.ensureDir(chapterDir);

    for (let i = 0; i < pageUrls.length; i++) {
      if (onProgress !== undefined) {
        onProgress({ current: i + 1, total: pageUrls.length });
      }
      const url = pageUrls[i];
      const ext = this.storage.guessExtension(url);
      const path = this.storage.getPagePath(mangaId, chapterId, i, ext);
      const data = await this.http.downloadArrayBuffer(url);
      this.storage.writeFile(path, data);
    }

    await this.database.upsertChapterDownload(
      createChapterDownload(chapterId, mangaId, pageUrls.length, Date.now())
    );
  }

  async deleteChapterDownload(chapterId: number): Promise<void> {
    const record = await this.database.getChapterDownload(chapterId);
    if (record !== null) {
      this.storage.deleteChapterDir(record.mangaId, record.chapterId);
    }
    await this.database.deleteChapterDownload(chapterId);
  }

  async getDownloadEntries(): Promise<ChapterDownloadEntry[]> {
    const records = await this.database.getAllChapterDownloads();
    const entries: ChapterDownloadEntry[] = [];
    for (let i = 0; i < records.length; i++) {
      const record = records[i];
      const manga = await this.repository.getMangaById(record.mangaId);
      const chapter = await this.repository.getChapterById(record.chapterId);
      if (manga === null || chapter === null) {
        continue;
      }
      entries.push(createChapterDownloadEntry(
        record.chapterId,
        record.mangaId,
        record.pageCount,
        record.downloadedAt,
        manga.title,
        chapter.name,
        this.storage.getChapterSizeBytes(record.mangaId, record.chapterId)
      ));
    }
    return entries;
  }

  async getTotalDownloadSizeBytes(): Promise<number> {
    const entries = await this.getDownloadEntries();
    let total = 0;
    for (let i = 0; i < entries.length; i++) {
      total += entries[i].sizeBytes;
    }
    return total;
  }

  async deleteAllDownloads(): Promise<number> {
    const entries = await this.getDownloadEntries();
    for (let i = 0; i < entries.length; i++) {
      await this.deleteChapterDownload(entries[i].chapterId);
    }
    return entries.length;
  }

  /** @see TachiyomiSY DownloadManager.deleteManga */
  async deleteDownloadsForManga(mangaId: number): Promise<void> {
    const records = await this.database.getAllChapterDownloads();
    for (let i = 0; i < records.length; i++) {
      if (records[i].mangaId === mangaId) {
        await this.deleteChapterDownload(records[i].chapterId);
      }
    }
  }
}
