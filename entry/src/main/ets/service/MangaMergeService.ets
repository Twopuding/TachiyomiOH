import { MangaRepository } from '../repository/MangaRepository';
import { MangaDatabase } from '../database/MangaDatabase';
import { Manga } from '../model/Manga';
import { MangaCatalogItem } from '../source/MangaCatalogItem';
import {
  MergeMangaSettingsUpdate,
  MergedMangaData,
  MergedMangaReference
} from '../model/MergedMangaReference';
import { SourceIds } from '../source/SourceIds';
import { MergedChapterService } from './MergedChapterService';

/**
 * Merge multiple library entries into one virtual manga.
 * @see TachiyomiSY MangaScreenModel.smartSearchMerge
 */
export class MangaMergeService {
  private static instance: MangaMergeService | null = null;
  private readonly repository: MangaRepository = MangaRepository.getInstance();
  private readonly database: MangaDatabase = MangaDatabase.getInstance();
  private readonly mergedChapters: MergedChapterService = MergedChapterService.getInstance();

  static getInstance(): MangaMergeService {
    if (MangaMergeService.instance === null) {
      MangaMergeService.instance = new MangaMergeService();
    }
    return MangaMergeService.instance;
  }

  isMergedSourceManga(manga: Manga): boolean {
    return manga.sourceId === SourceIds.MERGED;
  }

  async getMergedData(mergeId: number): Promise<MergedMangaData | null> {
    const references = await this.database.getMergedReferencesByMergeId(mergeId);
    if (references.length === 0) {
      return null;
    }
    const mangaById = new Map<number, Manga>();
    for (let i = 0; i < references.length; i++) {
      const ref = references[i];
      if (ref.mangaId <= 0 || ref.mangaSourceId === SourceIds.MERGED) {
        continue;
      }
      if (!mangaById.has(ref.mangaId)) {
        const m = await this.repository.getMangaById(ref.mangaId);
        if (m !== null) {
          mangaById.set(ref.mangaId, m);
        }
      }
    }
    return { references: references, mangaById: mangaById };
  }

  async mergeWithCatalogItem(originalMangaId: number, item: MangaCatalogItem): Promise<Manga> {
    const targetManga = await this.repository.ensureMangaInLibraryFromCatalog(item);
    return await this.mergeWithManga(originalMangaId, targetManga.id);
  }

  async mergeWithManga(originalMangaId: number, otherMangaId: number): Promise<Manga> {
    const originalManga = await this.repository.getMangaById(originalMangaId);
    const manga = await this.repository.getMangaById(otherMangaId);
    if (originalManga === null) {
      throw new Error(`未知条目 #${originalMangaId}`);
    }
    if (manga === null) {
      throw new Error(`未知条目 #${otherMangaId}`);
    }
    if (originalManga.sourceId === SourceIds.MERGED) {
      return await this.addToExistingMerge(originalManga, manga);
    }
    if (manga.id === originalMangaId) {
      throw new Error('不能合并同一条目');
    }
    return await this.createNewMerge(originalManga, manga);
  }

  private async addToExistingMerge(mergeShell: Manga, manga: Manga): Promise<Manga> {
    const children = await this.database.getMergedReferencesByMergeId(mergeShell.id);
    if (children.some((r) => r.mangaSourceId === manga.sourceId && r.mangaUrl === manga.url)) {
      throw new Error('该图源已在合并中');
    }
    const refs: MergedMangaReference[] = [
      this.newMemberRef(mergeShell, manga, true, 0)
    ];
    if (children.length === 0 || children.every((r) => r.mangaSourceId !== SourceIds.MERGED)) {
      refs.push(this.newShellRef(mergeShell, false, -1));
    }
    await this.database.insertMergedReferences(refs);
    return mergeShell;
  }

  private async createNewMerge(originalManga: Manga, manga: Manga): Promise<Manga> {
    let mergedShell = new Manga();
    mergedShell.url = originalManga.url;
    mergedShell.title = originalManga.title;
    mergedShell.author = originalManga.author;
    mergedShell.artist = originalManga.artist;
    mergedShell.coverUrl = originalManga.coverUrl;
    mergedShell.thumbnailUrl = originalManga.thumbnailUrl;
    mergedShell.description = originalManga.description;
    mergedShell.genre = originalManga.genre;
    mergedShell.status = originalManga.status;
    mergedShell.viewer = originalManga.viewer;
    mergedShell.sourceId = SourceIds.MERGED;
    mergedShell.sourceName = SourceIds.MERGED_NAME;
    mergedShell.isFavorite = true;
    mergedShell.lastUpdated = originalManga.lastUpdated;
    mergedShell.dateAdded = Date.now();

    let existing = await this.repository.findMangaBySourceUrl(SourceIds.MERGED, mergedShell.url);
    while (existing !== null) {
      if (existing.isFavorite) {
        throw new Error('合并条目已存在');
      }
      await this.database.deleteMergedReferencesByMergeId(existing.id);
      await this.repository.removeFromLibrary(existing.id);
      existing = await this.repository.findMangaBySourceUrl(SourceIds.MERGED, mergedShell.url);
    }

    const mergedId = await this.repository.addToLibrary(mergedShell);
    const saved = await this.repository.getMangaById(mergedId);
    if (saved === null) {
      throw new Error('创建合并条目失败');
    }
    mergedShell = saved;

    const categoryIds = await this.repository.getCategoryIdsForManga(originalManga.id);
    if (categoryIds.length > 0) {
      await this.repository.setMangaCategories(mergedId, categoryIds);
    }

    const refs: MergedMangaReference[] = [
      this.newMemberRef(mergedShell, originalManga, true, 0, true),
      this.newMemberRef(mergedShell, manga, false, 1),
      this.newShellRef(mergedShell, false, -1)
    ];
    refs[0].isInfoManga = true;
    await this.database.insertMergedReferences(refs);
    return mergedShell;
  }

  private newMemberRef(
    mergeShell: Manga,
    manga: Manga,
    getChapterUpdates: boolean,
    chapterPriority: number,
    isInfoManga: boolean = false
  ): MergedMangaReference {
    const ref = new MergedMangaReference();
    ref.isInfoManga = isInfoManga;
    ref.getChapterUpdates = getChapterUpdates;
    ref.chapterSortMode = 0;
    ref.chapterPriority = chapterPriority;
    ref.downloadChapters = true;
    ref.mergeId = mergeShell.id;
    ref.mergeUrl = mergeShell.url;
    ref.mangaId = manga.id;
    ref.mangaUrl = manga.url;
    ref.mangaSourceId = manga.sourceId;
    return ref;
  }

  private newShellRef(mergeShell: Manga, getChapterUpdates: boolean, chapterPriority: number): MergedMangaReference {
    const ref = new MergedMangaReference();
    ref.isInfoManga = false;
    ref.getChapterUpdates = getChapterUpdates;
    ref.chapterSortMode = 0;
    ref.chapterPriority = chapterPriority;
    ref.downloadChapters = false;
    ref.mergeId = mergeShell.id;
    ref.mergeUrl = mergeShell.url;
    ref.mangaId = mergeShell.id;
    ref.mangaUrl = mergeShell.url;
    ref.mangaSourceId = SourceIds.MERGED;
    return ref;
  }

  async updateMergeSettings(references: MergedMangaReference[]): Promise<void> {
    const updates: MergeMangaSettingsUpdate[] = [];
    for (let i = 0; i < references.length; i++) {
      const r = references[i];
      const u = new MergeMangaSettingsUpdate();
      u.id = r.id;
      u.isInfoManga = r.isInfoManga;
      u.getChapterUpdates = r.getChapterUpdates;
      u.chapterPriority = r.chapterPriority;
      u.downloadChapters = r.downloadChapters;
      u.chapterSortMode = r.chapterSortMode;
      updates.push(u);
    }
    await this.database.updateAllMergedSettings(updates);
  }

  async deleteMergeReference(reference: MergedMangaReference): Promise<void> {
    await this.database.deleteMergedReferenceById(reference.id);
  }

  async syncMergedMangaChapters(mergeId: number, force: boolean = false): Promise<void> {
    const references = await this.database.getMergedReferencesByMergeId(mergeId);
    for (let i = 0; i < references.length; i++) {
      const ref = references[i];
      if (!ref.getChapterUpdates || ref.mangaId <= 0 || ref.mangaSourceId === SourceIds.MERGED) {
        continue;
      }
      await this.repository.syncChaptersFromSource(ref.mangaId, force);
    }
  }

  async getDisplayChapters(mangaId: number, manga: Manga): Promise<import('../model/Chapter').Chapter[]> {
    if (manga.sourceId === SourceIds.MERGED) {
      return await this.mergedChapters.getMergedChapters(mangaId, true);
    }
    const refs = await this.database.getMergedReferencesByMergeId(mangaId);
    if (refs.length > 0) {
      return await this.mergedChapters.getMergedChapters(mangaId, true);
    }
    return await this.repository.getChaptersForMangaRaw(mangaId);
  }
}
