import { Chapter, isRecognizedChapterNumber } from '../model/Chapter';
import { MergedMangaReference } from '../model/MergedMangaReference';
import { SourceIds } from '../source/SourceIds';
import { MangaDatabase } from '../database/MangaDatabase';

/**
 * Merged chapter list with dedupe. @see TachiyomiSY GetMergedChaptersByMangaId.kt
 */
export class MergedChapterService {
  private static instance: MergedChapterService | null = null;
  private readonly database: MangaDatabase = MangaDatabase.getInstance();

  static getInstance(): MergedChapterService {
    if (MergedChapterService.instance === null) {
      MergedChapterService.instance = new MergedChapterService();
    }
    return MergedChapterService.instance;
  }

  async getMergedChapters(mergeId: number, dedupe: boolean = true): Promise<Chapter[]> {
    const references = await this.database.getMergedReferencesByMergeId(mergeId);
    const chapters = await this.database.getMergedChaptersByMergeId(mergeId);
    if (!dedupe || references.length === 0) {
      return chapters;
    }
    return this.dedupeChapterList(references, chapters);
  }

  private dedupeChapterList(references: MergedMangaReference[], chapterList: Chapter[]): Chapter[] {
    const sortRef = references.find((r) => r.mangaSourceId === SourceIds.MERGED);
    const mode = sortRef?.chapterSortMode ?? MergedMangaReference.CHAPTER_SORT_NONE;
    if (mode === MergedMangaReference.CHAPTER_SORT_NO_DEDUPE ||
      mode === MergedMangaReference.CHAPTER_SORT_NONE) {
      return chapterList;
    }
    if (mode === MergedMangaReference.CHAPTER_SORT_PRIORITY) {
      return this.dedupeByPriority(references, chapterList);
    }
    if (mode === MergedMangaReference.CHAPTER_SORT_MOST_CHAPTERS) {
      const mangaId = this.findSourceWithMostChapters(chapterList);
      return mangaId !== null ? chapterList.filter((c) => c.mangaId === mangaId) : chapterList;
    }
    if (mode === MergedMangaReference.CHAPTER_SORT_HIGHEST_CHAPTER_NUMBER) {
      const mangaId = this.findSourceWithHighestChapterNumber(chapterList);
      return mangaId !== null ? chapterList.filter((c) => c.mangaId === mangaId) : chapterList;
    }
    return chapterList;
  }

  private findSourceWithMostChapters(chapterList: Chapter[]): number | null {
    const counts = new Map<number, number>();
    for (let i = 0; i < chapterList.length; i++) {
      const id = chapterList[i].mangaId;
      counts.set(id, (counts.get(id) ?? 0) + 1);
    }
    let bestId: number | null = null;
    let bestCount = -1;
    counts.forEach((count, id) => {
      if (count > bestCount) {
        bestCount = count;
        bestId = id;
      }
    });
    return bestId;
  }

  private findSourceWithHighestChapterNumber(chapterList: Chapter[]): number | null {
    if (chapterList.length === 0) {
      return null;
    }
    let best = chapterList[0];
    for (let i = 1; i < chapterList.length; i++) {
      if (chapterList[i].chapterNumber > best.chapterNumber) {
        best = chapterList[i];
      }
    }
    return best.mangaId;
  }

  private dedupeByPriority(references: MergedMangaReference[], chapterList: Chapter[]): Chapter[] {
    const byManga = new Map<number, Chapter[]>();
    for (let i = 0; i < chapterList.length; i++) {
      const ch = chapterList[i];
      const list = byManga.get(ch.mangaId) ?? [];
      list.push(ch);
      byManga.set(ch.mangaId, list);
    }
    const mangaIds = Array.from(byManga.keys());
    mangaIds.sort((a, b) => {
      const pa = references.find((r) => r.mangaId === a)?.chapterPriority ?? Number.MAX_SAFE_INTEGER;
      const pb = references.find((r) => r.mangaId === b)?.chapterPriority ?? Number.MAX_SAFE_INTEGER;
      return pa - pb;
    });
    const sortedChapterList: Chapter[] = [];
    for (let m = 0; m < mangaIds.length; m++) {
      const chapters = byManga.get(mangaIds[m]) ?? [];
      let existingChapterIndex = -1;
      for (let c = 0; c < chapters.length; c++) {
        const chapter = chapters[c];
        const oldChapterIndex = existingChapterIndex;
        if (isRecognizedChapterNumber(chapter.chapterNumber)) {
          existingChapterIndex = sortedChapterList.findIndex((it) =>
            isRecognizedChapterNumber(it.chapterNumber) &&
            it.chapterNumber === chapter.chapterNumber &&
            it.mangaId !== chapter.mangaId
          );
          if (existingChapterIndex === -1) {
            sortedChapterList.splice(oldChapterIndex + 1, 0, chapter);
            existingChapterIndex = oldChapterIndex + 1;
          }
        } else {
          sortedChapterList.splice(oldChapterIndex + 1, 0, chapter);
          existingChapterIndex = oldChapterIndex + 1;
        }
      }
    }
    for (let i = 0; i < sortedChapterList.length; i++) {
      sortedChapterList[i].sourceOrder = i;
    }
    return sortedChapterList;
  }
}
