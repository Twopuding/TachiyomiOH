import { Manga } from './Manga';

/**
 * Merge-group member row. @see TachiyomiSY domain/.../MergedMangaReference.kt
 */
export class MergedMangaReference {
  id: number = 0;
  isInfoManga: boolean = false;
  getChapterUpdates: boolean = true;
  chapterSortMode: number = 0;
  chapterPriority: number = 0;
  downloadChapters: boolean = true;
  mergeId: number = 0;
  mergeUrl: string = '';
  mangaId: number = 0;
  mangaUrl: string = '';
  mangaSourceId: number = 0;

  static readonly CHAPTER_SORT_NONE: number = 0;
  static readonly CHAPTER_SORT_NO_DEDUPE: number = 1;
  static readonly CHAPTER_SORT_PRIORITY: number = 2;
  static readonly CHAPTER_SORT_MOST_CHAPTERS: number = 3;
  static readonly CHAPTER_SORT_HIGHEST_CHAPTER_NUMBER: number = 4;
}

export class MergeMangaSettingsUpdate {
  id: number = 0;
  isInfoManga?: boolean;
  getChapterUpdates?: boolean;
  chapterPriority?: number;
  downloadChapters?: boolean;
  chapterSortMode?: number;
}

export interface MergedMangaData {
  references: MergedMangaReference[];
  mangaById: Map<number, Manga>;
}
